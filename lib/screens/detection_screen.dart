import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:pytorch_lite/pytorch_lite.dart';

import '../widgets/app_background.dart';
import '../widgets/delayed_reveal.dart';
import '../widgets/section_header.dart';

const int kModelInputSize = 224;
const int kNumClasses = 15;
const String kModelPath = 'assets/models/best_15_student_mobile.ptl';
const String kLabelsPath = 'assets/data/labels.txt';
const bool kUseFakeAnalysis = false;
const Duration kFakeAnalysisDelay = Duration(milliseconds: 650);
const double kDiseaseConfidenceThreshold = 0.27;
const List<String> kFallbackLabels = [
  'Apple - Apple scab',
  'Apple - Black rot',
  'Apple - Cedar apple rust',
  'Apple - Healthy',
  'Blueberry - Healthy',
  'Cherry - Powdery mildew',
  'Cherry - Healthy',
  'Corn - Cercospora leaf spot / Gray leaf spot',
  'Corn - Common rust',
  'Corn - Northern leaf blight',
  'Corn - Healthy',
  'Grape - Black rot',
  'Grape - Esca (Black Measles)',
  'Grape - Leaf blight (Isariopsis leaf spot)',
  'Grape - Healthy',
];

class DetectionScreen extends StatefulWidget {
  const DetectionScreen({super.key});

  @override
  State<DetectionScreen> createState() => _DetectionScreenState();
}

class _DetectionScreenState extends State<DetectionScreen> {
  final ImagePicker _picker = ImagePicker();
  ClassificationModel? _studentModel;
  Future<void>? _modelLoadTask;
  List<String> _labels = [];
  XFile? _image;
  Uint8List? _imageBytes;
  bool _loadingModel = true;
  bool _predicting = false;
  String? _error;
  List<_PredictionEntry> _predictions = [];
  List<_FakeInsight> _insights = [];

  @override
  void initState() {
    super.initState();
    _modelLoadTask = _loadModels();
  }

  bool get _canAnalyze => kUseFakeAnalysis || kIsWeb || _studentModel != null;

  Future<void> _loadModels({bool clearImageError = true}) async {
    if (mounted) {
      setState(() {
        _loadingModel = true;
        if (clearImageError) {
          _error = null;
        }
      });
    }

    try {
      final labelsRaw = await rootBundle.loadString(kLabelsPath);
      final labels = labelsRaw
          .split('\n')
          .map((line) => line.trim())
          .where((line) => line.isNotEmpty)
          .toList();
      ClassificationModel? loadedModel;

      if (!kUseFakeAnalysis && !kIsWeb) {
        loadedModel = await PytorchLite.loadClassificationModel(
          kModelPath,
          kModelInputSize,
          kModelInputSize,
          kNumClasses,
          labelPath: kLabelsPath,
          ensureMatchingNumberOfClasses: false,
        );

        if (loadedModel.labels.isEmpty) {
          throw Exception('The model loaded without label metadata.');
        }
      }

      _labels = labels;
      _studentModel = loadedModel;
    } catch (e) {
      _studentModel = null;
      _error =
          'Failed to initialize the disease model. ${e.toString()}';
    }

    if (mounted) {
      setState(() {
        _loadingModel = false;
      });
    }
  }

  Future<ClassificationModel> _ensureModelReady() async {
    if (kUseFakeAnalysis || kIsWeb) {
      throw Exception('Live model inference is not enabled on this platform.');
    }

    if (_studentModel != null) {
      return _studentModel!;
    }

    final activeTask = _modelLoadTask;
    if (activeTask != null) {
      await activeTask;
    }

    if (_studentModel != null) {
      return _studentModel!;
    }

    _modelLoadTask = _loadModels(clearImageError: false);
    await _modelLoadTask;

    final model = _studentModel;
    if (model == null) {
      throw Exception(
        _error ??
            'The disease model is still unavailable. Try the reload button and test again.',
      );
    }

    return model;
  }

  Future<void> _pickImage(ImageSource source) async {
    if (_predicting) return;
    final image = await _picker.pickImage(source: source, imageQuality: 92);
    if (image == null) return;

    setState(() {
      _image = image;
      _imageBytes = null;
      _predicting = true;
      _predictions = [];
      _insights = [];
      _error = null;
    });

    try {
      final bytes = await image.readAsBytes();
      if (mounted) {
        setState(() {
          _imageBytes = bytes;
        });
      }

      if (kUseFakeAnalysis || kIsWeb) {
        await Future.delayed(kFakeAnalysisDelay);
        final analysis = _generateFakeAnalysis();
        setState(() {
          _predictions = analysis.predictions;
          _insights = analysis.insights;
        });
        return;
      }

      final model = await _ensureModelReady();
      final probs = await model.getImagePredictionListProbabilities(bytes);

      if (probs.isEmpty) {
        throw Exception('Model returned no predictions.');
      }

      final entries = <_PredictionEntry>[];
      for (var i = 0; i < probs.length; i++) {
        entries.add(
          _PredictionEntry(label: _labelFor(i), probability: probs[i]),
        );
      }

      entries.sort((a, b) => b.probability.compareTo(a.probability));

      setState(() {
        _predictions = entries.take(5).toList();
        _insights = [];
      });
    } catch (e) {
      setState(() {
        _error = e.toString();
      });
    } finally {
      if (mounted) {
        setState(() {
          _predicting = false;
        });
      }
    }
  }

  String _labelFor(int index) {
    if (index < _labels.length) {
      return _normalizeLabel(_labels[index]);
    }
    return 'Class $index';
  }

  String _normalizeLabel(String label) {
    return label
        .replaceAll('___', ' - ')
        .replaceAll('_', ' ')
        .replaceAll('  ', ' ')
        .trim();
  }

  _FakeAnalysis _generateFakeAnalysis() {
    final labels = _usableLabels();
    final rng = Random(DateTime.now().microsecondsSinceEpoch);
    final shuffled = List<String>.from(labels)..shuffle(rng);
    final count = shuffled.length < 5 ? shuffled.length : 5;
    final weights = List<double>.generate(
      count,
      (_) => 0.2 + rng.nextDouble(),
    );
    final total = weights.fold<double>(0, (sum, value) => sum + value);

    final entries = <_PredictionEntry>[];
    for (var i = 0; i < count; i++) {
      final probability = (weights[i] / total).clamp(0, 1).toDouble();
      entries.add(
        _PredictionEntry(label: shuffled[i], probability: probability),
      );
    }

    entries.sort((a, b) => b.probability.compareTo(a.probability));

    final riskLevels = ['Low', 'Moderate', 'High'];
    final actions = [
      'Monitor for 48 hours',
      'Isolate affected plants',
      'Apply copper-based spray',
      'Improve airflow and pruning',
      'Adjust irrigation schedule',
    ];
    final insights = [
      _FakeInsight(
        label: 'Severity',
        value: riskLevels[rng.nextInt(riskLevels.length)],
      ),
      _FakeInsight(
        label: 'Leaf wetness',
        value: '${30 + rng.nextInt(55)}%',
      ),
      _FakeInsight(
        label: 'Spread risk',
        value: riskLevels[rng.nextInt(riskLevels.length)],
      ),
      _FakeInsight(
        label: 'Confidence',
        value: '${70 + rng.nextInt(26)}%',
      ),
      _FakeInsight(
        label: 'Suggested action',
        value: actions[rng.nextInt(actions.length)],
      ),
    ];

    return _FakeAnalysis(predictions: entries, insights: insights);
  }

  List<String> _usableLabels() {
    final cleaned = _labels
        .map((label) => _normalizeLabel(label))
        .where(
          (label) =>
              label.isNotEmpty && !label.toLowerCase().startsWith('class '),
        )
        .toList();
    return cleaned.isEmpty ? kFallbackLabels : cleaned;
  }

  _DiagnosisSummary? get _summary {
    if (_predictions.isEmpty) {
      return null;
    }

    final best = _predictions.first;
    final isLowConfidence = _predictions.every(
      (entry) => entry.probability < kDiseaseConfidenceThreshold,
    );

    if (isLowConfidence) {
      return _DiagnosisSummary(
        title: 'Likely no strong disease pattern detected',
        message:
            'All top predictions are below ${(kDiseaseConfidenceThreshold * 100).toStringAsFixed(0)}%, so this leaf may be healthy or outside the trained disease set.',
        accentColor: Colors.green,
      );
    }

    return _DiagnosisSummary(
      title: 'Most likely: ${best.label}',
      message:
          'This prediction has the highest confidence at ${(best.probability * 100).toStringAsFixed(1)}%. Review the top 5 results below before acting.',
      accentColor: Colors.deepOrange,
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return AppBackground(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 24, 20, 32),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            DelayedReveal(
              child: const SectionHeader(
                title: 'Crop Disease Detection',
                subtitle:
                    'Upload or capture a leaf image to analyze diseases.',
              ),
            ),
            const SizedBox(height: 20),
            DelayedReveal(
              delay: const Duration(milliseconds: 120),
              child: Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: scheme.surface,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Image input',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      _loadingModel
                          ? 'Loading disease model...'
                          : (_canAnalyze
                              ? 'Choose a clear leaf photo for best accuracy.'
                              : 'Model unavailable right now. Reload the model to continue.'),
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: scheme.onSurface.withValues(alpha: 0.7),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Wrap(
                      spacing: 12,
                      runSpacing: 12,
                      children: [
                        ElevatedButton.icon(
                          onPressed: _loadingModel || _predicting || !_canAnalyze
                              ? null
                              : () => _pickImage(ImageSource.camera),
                          icon: const Icon(Icons.camera_alt_rounded),
                          label: const Text('Camera'),
                        ),
                        OutlinedButton.icon(
                          onPressed: _loadingModel || _predicting || !_canAnalyze
                              ? null
                              : () => _pickImage(ImageSource.gallery),
                          icon: const Icon(Icons.photo_library_rounded),
                          label: const Text('Upload'),
                        ),
                        OutlinedButton.icon(
                          onPressed: _loadingModel
                              ? null
                              : () {
                                  _modelLoadTask = _loadModels();
                                },
                          icon: const Icon(Icons.refresh_rounded),
                          label: Text(
                            _studentModel == null ? 'Reload model' : 'Refresh model',
                          ),
                        ),
                      ],
                    ),
                    if (_error != null) ...[
                      const SizedBox(height: 12),
                      Text(_error!, style: TextStyle(color: scheme.error)),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),
            DelayedReveal(
              delay: const Duration(milliseconds: 220),
              child: _buildPreviewCard(context),
            ),
            const SizedBox(height: 20),
            DelayedReveal(
              delay: const Duration(milliseconds: 300),
              child: _buildResultsCard(context),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPreviewCard(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Selected image',
            style: Theme.of(
              context,
            ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 160,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: _image == null
                  ? Container(
                      color: Colors.white,
                      child: Center(
                        child: Text(
                          'No image yet',
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(
                                color: scheme.onSurface.withValues(alpha: 0.6),
                              ),
                        ),
                      ),
                    )
                  : (_imageBytes == null
                      ? Container(
                          color: Colors.white,
                          child: Center(
                            child: Text(
                              'Loading image...',
                              style: Theme.of(context).textTheme.bodySmall
                                  ?.copyWith(
                                    color: scheme.onSurface.withValues(alpha: 0.6),
                                  ),
                            ),
                          ),
                        )
                      : Image.memory(_imageBytes!, fit: BoxFit.cover)),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Icon(
                _predicting
                    ? Icons.hourglass_bottom
                    : (_canAnalyze
                        ? Icons.verified_outlined
                        : Icons.warning_amber_rounded),
                color: _predicting
                    ? scheme.secondary
                    : (_canAnalyze
                        ? scheme.primary.withValues(alpha: 0.8)
                        : scheme.error),
              ),
              const SizedBox(width: 8),
              Text(
                _predicting
                    ? 'Running inference...'
                    : (_loadingModel
                        ? 'Preparing disease model...'
                        : (_canAnalyze
                            ? 'Ready for analysis'
                            : 'Model needs to be reloaded')),
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: scheme.onSurface.withValues(alpha: 0.7),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildResultsCard(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Top predictions',
            style: Theme.of(
              context,
            ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 12),
          if (_summary != null) ...[
            _SummaryBanner(summary: _summary!),
            const SizedBox(height: 14),
          ],
          if (_predictions.isEmpty)
            Text(
              'Upload a leaf photo to see probabilities.',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: scheme.onSurface.withValues(alpha: 0.7),
              ),
            )
          else
            Column(
              children: _predictions
                  .asMap()
                  .map(
                    (index, entry) => MapEntry(
                      index,
                      Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: _PredictionRow(
                          entry: entry,
                          rank: index + 1,
                          highlighted: index == 0 &&
                              entry.probability >=
                                  kDiseaseConfidenceThreshold,
                        ),
                      ),
                    ),
                  )
                  .values
                  .toList(),
            ),
          if (_insights.isNotEmpty) ...[
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _insights
                  .map(
                    (insight) => _InsightChip(insight: insight),
                  )
                  .toList(),
            ),
          ],
        ],
      ),
    );
  }
}

class _PredictionRow extends StatelessWidget {
  const _PredictionRow({
    required this.entry,
    required this.rank,
    required this.highlighted,
  });

  final _PredictionEntry entry;
  final int rank;
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final value = entry.probability.clamp(0, 1).toDouble();
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: highlighted
            ? scheme.secondary.withValues(alpha: 0.12)
            : scheme.surfaceContainerHighest.withValues(alpha: 0.35),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: highlighted
              ? scheme.secondary.withValues(alpha: 0.45)
              : scheme.outlineVariant.withValues(alpha: 0.35),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 28,
                height: 28,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: highlighted
                      ? scheme.secondary
                      : scheme.primary.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  '$rank',
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                    color: highlighted ? Colors.white : scheme.primary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  entry.label,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: highlighted ? scheme.secondary : null,
                  ),
                ),
              ),
              Text(
                '${(value * 100).toStringAsFixed(1)}%',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: scheme.onSurface.withValues(alpha: 0.7),
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              minHeight: 8,
              value: value,
              backgroundColor: scheme.onSurface.withValues(alpha: 0.08),
              color: highlighted ? scheme.secondary : scheme.primary,
            ),
          ),
        ],
      ),
    );
  }
}

class _SummaryBanner extends StatelessWidget {
  const _SummaryBanner({required this.summary});

  final _DiagnosisSummary summary;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final accent = summary.accentColor;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: accent.withValues(alpha: 0.30)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            summary.title,
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w700,
              color: accent == Colors.green ? scheme.primary : accent,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            summary.message,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: scheme.onSurface.withValues(alpha: 0.75),
            ),
          ),
        ],
      ),
    );
  }
}

class _InsightChip extends StatelessWidget {
  const _InsightChip({required this.insight});

  final _FakeInsight insight;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: scheme.primary.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: scheme.primary.withValues(alpha: 0.12)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            '${insight.label}: ',
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: scheme.onSurface.withValues(alpha: 0.6),
            ),
          ),
          Text(
            insight.value,
            style: Theme.of(
              context,
            ).textTheme.labelSmall?.copyWith(fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }
}

class _PredictionEntry {
  const _PredictionEntry({required this.label, required this.probability});

  final String label;
  final double probability;
}

class _FakeAnalysis {
  const _FakeAnalysis({required this.predictions, required this.insights});

  final List<_PredictionEntry> predictions;
  final List<_FakeInsight> insights;
}

class _FakeInsight {
  const _FakeInsight({required this.label, required this.value});

  final String label;
  final String value;
}

class _DiagnosisSummary {
  const _DiagnosisSummary({
    required this.title,
    required this.message,
    required this.accentColor,
  });

  final String title;
  final String message;
  final Color accentColor;
}
