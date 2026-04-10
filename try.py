from __future__ import annotations

import json
from dataclasses import dataclass
from pathlib import Path

import torch
from torch import Tensor, nn
from torch.utils.mobile_optimizer import optimize_for_mobile


IMAGE_SIZE = 224
MODELS_DIR = Path("assets/models")
MANIFEST_PATH = MODELS_DIR / "model_manifest.json"
COMMON_LABELS = [
    "Apple___Apple_scab",
    "Apple___Black_rot",
    "Apple___Cedar_apple_rust",
    "Apple___healthy",
    "Blueberry___healthy",
    "Cherry___Powdery_mildew",
    "Cherry___healthy",
    "Corn___Cercospora_leaf_spot Gray_leaf_spot",
    "Corn___Common_rust",
    "Corn___Northern_Leaf_Blight",
    "Corn___healthy",
    "Grape___Black_rot",
    "Grape___Esca_(Black_Measles)",
    "Grape___Leaf_blight_(Isariopsis_Leaf_Spot)",
    "Grape___healthy",
]


@dataclass(frozen=True)
class ModelSpec:
    source: Path
    output: Path
    display_name: str
    kind: str


MODEL_SPECS = [
    ModelSpec(
        source=MODELS_DIR / "best_15_student_raw.pt",
        output=MODELS_DIR / "best_15_student_mobile.ptl",
        display_name="Student Raw",
        kind="ultralytics",
    ),
    ModelSpec(
        source=MODELS_DIR / "best_15_teacher.pt",
        output=MODELS_DIR / "best_15_teacher_mobile.ptl",
        display_name="Teacher",
        kind="ultralytics",
    ),
    ModelSpec(
        source=MODELS_DIR / "best_fc_teacher_reduced.pt",
        output=MODELS_DIR / "best_fc_teacher_reduced_mobile.ptl",
        display_name="Teacher Reduced",
        kind="ultralytics",
    ),
    ModelSpec(
        source=MODELS_DIR / "student_distillated.pth",
        output=MODELS_DIR / "student_distillated_mobile.ptl",
        display_name="Student Distillated",
        kind="distilled",
    ),
]


class ClassificationTensorWrapper(nn.Module):
    def __init__(self, model: nn.Module) -> None:
        super().__init__()
        self.model = model

    def forward(self, x: Tensor) -> Tensor:
        output = self.model(x)
        if isinstance(output, (tuple, list)):
            return output[0]
        if isinstance(output, dict):
            if "logits" in output:
                return output["logits"]
            return next(iter(output.values()))
        return output


class ConvBNAct(nn.Module):
    def __init__(self, c1: int, c2: int, k: int = 1, s: int = 1) -> None:
        super().__init__()
        self.conv = nn.Conv2d(c1, c2, k, s, k // 2, bias=False)
        self.bn = nn.BatchNorm2d(c2)
        self.act = nn.SiLU(inplace=True)

    def forward(self, x: Tensor) -> Tensor:
        return self.act(self.bn(self.conv(x)))


class Bottleneck(nn.Module):
    def __init__(self, c: int) -> None:
        super().__init__()
        self.cv1 = ConvBNAct(c, c, 3, 1)
        self.cv2 = ConvBNAct(c, c, 3, 1)

    def forward(self, x: Tensor) -> Tensor:
        return x + self.cv2(self.cv1(x))


class C2f(nn.Module):
    def __init__(self, c1: int, c2: int, n: int) -> None:
        super().__init__()
        hidden = c2 // 2
        self.cv1 = ConvBNAct(c1, hidden * 2, 1, 1)
        self.cv2 = ConvBNAct(hidden * (2 + n), c2, 1, 1)
        self.m = nn.ModuleList(Bottleneck(hidden) for _ in range(n))

    def forward(self, x: Tensor) -> Tensor:
        chunks = list(self.cv1(x).chunk(2, dim=1))
        for block in self.m:
            chunks.append(block(chunks[-1]))
        return self.cv2(torch.cat(chunks, dim=1))


class SPPF(nn.Module):
    def __init__(self, c1: int, c2: int, k: int = 5) -> None:
        super().__init__()
        hidden = c1 // 2
        self.cv1 = ConvBNAct(c1, hidden, 1, 1)
        self.cv2 = ConvBNAct(hidden * 4, c2, 1, 1)
        self.pool = nn.MaxPool2d(kernel_size=k, stride=1, padding=k // 2)

    def forward(self, x: Tensor) -> Tensor:
        x = self.cv1(x)
        y1 = self.pool(x)
        y2 = self.pool(y1)
        y3 = self.pool(y2)
        return self.cv2(torch.cat([x, y1, y2, y3], dim=1))


class DistilledStudentModel(nn.Module):
    def __init__(self, num_classes: int = 15) -> None:
        super().__init__()
        self.stem = ConvBNAct(3, 16, 3, 2)
        self.stage1_conv = ConvBNAct(16, 32, 3, 2)
        self.stage1_c2f = C2f(32, 32, 1)
        self.stage2_conv = ConvBNAct(32, 64, 3, 2)
        self.stage2_c2f = C2f(64, 64, 2)
        self.stage3_conv = ConvBNAct(64, 128, 3, 2)
        self.stage3_c2f = C2f(128, 128, 2)
        self.stage4_conv = ConvBNAct(128, 256, 3, 2)
        self.stage4_c2f = C2f(256, 256, 1)
        self.sppf = SPPF(256, 256)
        self.head = nn.Sequential(
            nn.AdaptiveAvgPool2d((1, 1)),
            nn.Flatten(),
            nn.Dropout(p=0.0),
            nn.Linear(256, num_classes),
        )

    def forward(self, x: Tensor) -> Tensor:
        x = self.stem(x)
        x = self.stage1_conv(x)
        x = self.stage1_c2f(x)
        x = self.stage2_conv(x)
        x = self.stage2_c2f(x)
        x = self.stage3_conv(x)
        x = self.stage3_c2f(x)
        x = self.stage4_conv(x)
        x = self.stage4_c2f(x)
        x = self.sppf(x)
        return self.head(x)


def normalize_label(label: str) -> str:
    return label.replace("___", " - ").replace("_", " ").replace("  ", " ").strip()


def load_ultralytics_model(path: Path) -> tuple[nn.Module, list[str]]:
    checkpoint = torch.load(path, map_location="cpu", weights_only=False)
    if not isinstance(checkpoint, dict):
        raise TypeError(f"Expected checkpoint dict for {path.name}")

    model = checkpoint.get("ema") or checkpoint.get("model")
    if model is None:
        raise KeyError(f"No model found inside {path.name}")

    names = getattr(model, "names", None) or {}
    labels = [
        normalize_label(names[index])
        for index in sorted(names)
    ] if names else [normalize_label(label) for label in COMMON_LABELS]
    return ClassificationTensorWrapper(model.float().eval()).eval(), labels


def load_distilled_model(path: Path) -> tuple[nn.Module, list[str]]:
    checkpoint = torch.load(path, map_location="cpu", weights_only=False)
    state_dict = checkpoint["model_state_dict"]
    model = DistilledStudentModel(num_classes=len(COMMON_LABELS))
    model.load_state_dict(state_dict)
    return model.eval(), [normalize_label(label) for label in COMMON_LABELS]


def export_mobile_model(model: nn.Module, output: Path) -> None:
    example = torch.randn(1, 3, IMAGE_SIZE, IMAGE_SIZE)
    with torch.inference_mode():
        traced = torch.jit.trace(model, example, strict=False)
        frozen = torch.jit.freeze(traced)
        optimized = optimize_for_mobile(frozen)
    output.parent.mkdir(parents=True, exist_ok=True)
    optimized._save_for_lite_interpreter(str(output))


def build_manifest_entry(spec: ModelSpec, labels: list[str]) -> dict[str, object]:
    return {
        "id": spec.output.stem,
        "display_name": spec.display_name,
        "asset_path": spec.output.as_posix(),
        "labels": labels,
        "num_classes": len(labels),
    }


def convert_all_models() -> list[dict[str, object]]:
    manifest: list[dict[str, object]] = []

    for spec in MODEL_SPECS:
        if spec.kind == "ultralytics":
          model, labels = load_ultralytics_model(spec.source)
        else:
          model, labels = load_distilled_model(spec.source)
        export_mobile_model(model, spec.output)
        manifest.append(build_manifest_entry(spec, labels))
        print(f"Exported {spec.source.name} -> {spec.output.name}")

    MANIFEST_PATH.write_text(json.dumps(manifest, indent=2), encoding="utf-8")
    print(f"Wrote manifest to {MANIFEST_PATH}")
    return manifest


if __name__ == "__main__":
    convert_all_models()
