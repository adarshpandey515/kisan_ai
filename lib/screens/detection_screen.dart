import 'dart:math';
import 'dart:typed_data';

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
const String kLabelsPath = 'assets/data/labels.txt';
const bool kUseFakeAnalysis = true;
const Duration kFakeAnalysisDelay = Duration(milliseconds: 650);
const List<String> kFallbackLabels = [
  'Tomato - Early blight',
  'Tomato - Late blight',
  'Tomato - Leaf mold',
  'Tomato - Septoria leaf spot',
  'Tomato - Bacterial spot',
  'Tomato - Mosaic virus',
  'Potato - Early blight',
  'Potato - Late blight',
  'Pepper - Bacterial spot',
  'Grape - Black rot',
  'Apple - Scab',
  'Corn - Northern leaf blight',
  'Strawberry - Leaf scorch',
  'Soybean - Rust',
  'Wheat - Leaf rust',
  'Healthy leaf',
];

class DetectionScreen extends StatefulWidget {
  const DetectionScreen({super.key});

  @override
  State<DetectionScreen> createState() => _DetectionScreenState();
}

class _DetectionScreenState extends State<DetectionScreen> {
  final ImagePicker _picker = ImagePicker();
  ClassificationModel? _studentModel;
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
    _loadModels();
  }

  Future<void> _loadModels() async {
    setState(() {
      _loadingModel = true;
      _error = null;
    });

    try {
      final labelsRaw = await rootBundle.loadString(kLabelsPath);
      _labels = labelsRaw
          .split('\n')
          .map((line) => line.trim())
          .where((line) => line.isNotEmpty)
          .toList();

      if (!kUseFakeAnalysis && !kIsWeb) {
        _studentModel = await PytorchLite.loadClassificationModel(
          'assets/models/best_15_student_raw.pt',
          kModelInputSize,
          kModelInputSize,
          kNumClasses,
          labelPath: kLabelsPath,
          ensureMatchingNumberOfClasses: false,
        );
      }
    } catch (e) {
      _error = 'Failed to load the model. ${e.toString()}';
    }

    if (mounted) {
      setState(() {
        _loadingModel = false;
      });
    }
  }

  Future<void> _pickImage(ImageSource source) async {
    if (_loadingModel || _predicting) return;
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

      final model = _studentModel;
      if (model == null) {
        throw Exception('Model is not ready yet.');
      }
      final probs = await model.getImagePredictionListProbabilities(bytes);

      if (probs == null || probs.isEmpty) {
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
      return _labels[index];
    }
    return 'Class $index';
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
        .map((label) => label.trim())
        .where(
          (label) =>
              label.isNotEmpty && !label.toLowerCase().startsWith('class '),
        )
        .toList();
    return cleaned.isEmpty ? kFallbackLabels : cleaned;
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
                          ? 'Loading model...'
                          : 'Choose a clear leaf photo for best accuracy.',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: scheme.onSurface.withOpacity(0.7),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Wrap(
                      spacing: 12,
                      runSpacing: 12,
                      children: [
                        ElevatedButton.icon(
                          onPressed: _loadingModel || _predicting
                              ? null
                              : () => _pickImage(ImageSource.camera),
                          icon: const Icon(Icons.camera_alt_rounded),
                          label: const Text('Camera'),
                        ),
                        OutlinedButton.icon(
                          onPressed: _loadingModel || _predicting
                              ? null
                              : () => _pickImage(ImageSource.gallery),
                          icon: const Icon(Icons.photo_library_rounded),
                          label: const Text('Upload'),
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
                                color: scheme.onSurface.withOpacity(0.6),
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
                                    color: scheme.onSurface.withOpacity(0.6),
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
                _predicting ? Icons.hourglass_bottom : Icons.verified_outlined,
                color: _predicting
                    ? scheme.secondary
                    : scheme.primary.withOpacity(0.8),
              ),
              const SizedBox(width: 8),
              Text(
                _predicting ? 'Running inference...' : 'Ready for analysis',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: scheme.onSurface.withOpacity(0.7),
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
          if (_predictions.isEmpty)
            Text(
              'Upload a leaf photo to see probabilities.',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: scheme.onSurface.withOpacity(0.7),
              ),
            )
          else
            Column(
              children: _predictions
                  .map(
                    (entry) => Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: _PredictionRow(entry: entry),
                    ),
                  )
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
  const _PredictionRow({required this.entry});

  final _PredictionEntry entry;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final value = entry.probability.clamp(0, 1).toDouble();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                entry.label,
                style: Theme.of(
                  context,
                ).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
              ),
            ),
            Text(
              '${(value * 100).toStringAsFixed(1)}% probability',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: scheme.onSurface.withOpacity(0.7),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: LinearProgressIndicator(
            minHeight: 8,
            value: value,
            backgroundColor: scheme.onSurface.withOpacity(0.08),
            color: scheme.secondary,
          ),
        ),
      ],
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
        color: scheme.primary.withOpacity(0.08),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: scheme.primary.withOpacity(0.12)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            '${insight.label}: ',
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: scheme.onSurface.withOpacity(0.6),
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
