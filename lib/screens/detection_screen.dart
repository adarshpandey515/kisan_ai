import 'dart:convert';
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:pytorch_lite/pytorch_lite.dart';

import '../l10n/app_localizations.dart';
import '../widgets/app_background.dart';
import '../widgets/delayed_reveal.dart';
import '../widgets/section_header.dart';

const int kModelInputSize = 224;
const String kLabelsPath = 'assets/data/labels.txt';
const String kModelManifestPath = 'assets/models/model_manifest.json';
const bool kUseFakeAnalysis = false;
const Duration kFakeAnalysisDelay = Duration(milliseconds: 650);
const String kHFModelUrl = 'https://router.huggingface.co/hf-inference/models/wambugu71/crop_leaf_diseases_vit';
const String kTraditionalCropsModelId = 'huggingface_traditional_crops';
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
  ClassificationModel? _activeModel;
  Future<void>? _modelLoadTask;
  List<_ModelOption> _modelOptions = const [];
  _ModelOption? _selectedModel;
  List<String> _labels = [];
  XFile? _image;
  Uint8List? _imageBytes;
  bool _loadingModel = true;
  bool _predicting = false;
  bool _loadingTreatment = false;
  String? _error;
  String? _treatmentAdvice;
  List<_PredictionEntry> _predictions = [];
  List<_FakeInsight> _insights = [];
  bool _usingHFModel = false;

  @override
  void initState() {
    super.initState();
    _modelLoadTask = _loadModels();
  }

  bool get _canAnalyze => kUseFakeAnalysis || kIsWeb || _activeModel != null || _usingHFModel;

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
      final fallbackLabels = labelsRaw
          .split('\n')
          .map((line) => line.trim())
          .where((line) => line.isNotEmpty)
          .toList();
      final manifestRaw = await rootBundle.loadString(kModelManifestPath);
      final manifestList = jsonDecode(manifestRaw) as List<dynamic>;
      final options = manifestList
          .whereType<Map<String, dynamic>>()
          .map(_ModelOption.fromJson)
          .toList();

      if (options.isEmpty) {
        throw Exception('No mobile model options were found in the manifest.');
      }

      // Add Traditional Crops (HF) option
      final hfOption = _ModelOption(
        id: kTraditionalCropsModelId,
        displayName: 'Traditional Crops (AI Powered)',
        assetPath: '',
        labels: const [
          'Corn - Cercospora leaf spot',
          'Corn - Common rust',
          'Corn - Northern leaf blight',
          'Corn - Healthy',
          'Potato - Early blight',
          'Potato - Late blight',
          'Potato - Healthy',
          'Rice - Brown spot',
          'Rice - Leaf blast',
          'Rice - Healthy',
          'Wheat - Powdery mildew',
          'Wheat - Leaf rust',
          'Wheat - Healthy',
        ],
        numClasses: 13,
      );

      final nextSelected = _selectedModel == null
          ? options.first
          : options.firstWhere(
              (option) => option.id == _selectedModel!.id,
              orElse: () => options.first,
            );
      ClassificationModel? loadedModel;

      if (!kUseFakeAnalysis && !kIsWeb && nextSelected.id != kTraditionalCropsModelId) {
        loadedModel = await PytorchLite.loadClassificationModel(
          nextSelected.assetPath,
          kModelInputSize,
          kModelInputSize,
          nextSelected.numClasses,
          ensureMatchingNumberOfClasses: false,
        );
      }

      options.add(hfOption);
      _modelOptions = options;
      _selectedModel = nextSelected;
      _labels = nextSelected.labels.isEmpty
          ? fallbackLabels
          : nextSelected.labels;
      _activeModel = nextSelected.id != kTraditionalCropsModelId ? loadedModel : null;
    } catch (e) {
      _activeModel = null;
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

    if (_activeModel != null) {
      return _activeModel!;
    }

    final activeTask = _modelLoadTask;
    if (activeTask != null) {
      await activeTask;
    }

    if (_activeModel != null) {
      return _activeModel!;
    }

    _modelLoadTask = _loadModels(clearImageError: false);
    await _modelLoadTask;

    final model = _activeModel;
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
      _treatmentAdvice = null;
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
          _treatmentAdvice = null;
        });
        return;
      }

      // Use Hugging Face API if Traditional Crops model is selected
      if (_usingHFModel) {
        await _runHFInference(bytes);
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
        _treatmentAdvice = null;
      });
      await _loadTreatmentAdvice();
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

  bool _isHealthyLabel(String label) {
    return label.toLowerCase().contains('healthy');
  }

  _PredictionEntry? get _bestPrediction =>
      _predictions.isEmpty ? null : _predictions.first;

  _PredictionEntry? get _bestDiseasePrediction {
    for (final prediction in _predictions) {
      if (!_isHealthyLabel(prediction.label)) {
        return prediction;
      }
    }
    return null;
  }

  _DiagnosisSummary? _buildSummary(AppLocalizations l10n) {
    if (_predictions.isEmpty) {
      return null;
    }

    final best = _predictions.first;
    if (_isHealthyLabel(best.label)) {
      return _DiagnosisSummary(
        title: 'Leaf looks healthy',
        message:
            '${best.label} is a healthy class, so the model is currently leaning toward a healthy leaf condition.',
        accentColor: Colors.green,
      );
    }

    final confidence = (best.probability * 100).toStringAsFixed(1);
    return _DiagnosisSummary(
      title: l10n.diseaseDetectedWith(best.label),
      message: l10n.topResultConfidence(confidence),
      accentColor: Colors.deepOrange,
    );
  }

  Future<void> _loadTreatmentAdvice() async {
    final best = _bestPrediction;
    final disease = _bestDiseasePrediction;
    if (best == null || disease == null || _isHealthyLabel(best.label)) {
      return;
    }

    final apiKey = dotenv.env['GROQ_API_KEY']?.trim() ?? '';
    if (apiKey.isEmpty) {
      setState(() {
        _treatmentAdvice = _fallbackTreatmentAdvice(disease.label);
      });
      return;
    }

    setState(() {
      _loadingTreatment = true;
    });

    try {
      // Detect user's selected language
      final locale = Localizations.localeOf(context);
      const languageNames = <String, String>{
        'en': 'English',
        'hi': 'Hindi',
        'gu': 'Gujarati',
        'mr': 'Marathi',
      };
      final language = languageNames[locale.languageCode] ?? 'English';

      final response = await http.post(
        Uri.parse('https://api.groq.com/openai/v1/chat/completions'),
        headers: {
          'Authorization': 'Bearer $apiKey',
          'Content-Type': 'application/json',
        },
        body: jsonEncode({
          'model': 'qwen/qwen3-32b',
          'temperature': 0.3,
          'max_tokens': 280,
          'messages': [
            {
              'role': 'system',
              'content':
                  'You are a crop disease treatment assistant. Provide practical treatment guidance in $language. Return only the final answer. Do not output reasoning, thinking, or <think> tags. Do not use markdown asterisks . Do not give  think part only answer is required within 50 words .',
            },
            {
              'role': 'user',
              'content':
                  'Disease: ${disease.label}. Confidence: ${(disease.probability * 100).toStringAsFixed(1)}%. Give concise treatment guidance, 3-4 suitable chemicals or fungicides/pesticides when appropriate, and one short safety note.',
            },
          ],
        }),
      );

      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw Exception('Groq error ${response.statusCode}');
      }

      final payload = jsonDecode(response.body) as Map<String, dynamic>;
      final choices = payload['choices'] as List<dynamic>?;
      final firstChoice = choices != null && choices.isNotEmpty ? choices.first : null;
      final message = firstChoice is Map<String, dynamic>
          ? firstChoice['message'] as Map<String, dynamic>?
          : null;
      final content = message?['content'] as String?;
      final cleaned = _sanitizeAiText(content);

      if (!mounted) return;
      setState(() {
        _treatmentAdvice =
            cleaned.isEmpty ? _fallbackTreatmentAdvice(disease.label) : cleaned;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _treatmentAdvice = _fallbackTreatmentAdvice(disease.label);
      });
    } finally {
      if (mounted) {
        setState(() {
          _loadingTreatment = false;
        });
      }
    }
  }

  String _fallbackTreatmentAdvice(String disease) {
    return 'Likely disease: $disease.\n'
        'Common treatment options: copper oxychloride, mancozeb, carbendazim, or azoxystrobin depending on crop stage and local guidance.\n'
        'Safety note: confirm crop-specific dosage on the product label and use protective gear while spraying.';
  }

  String _sanitizeAiText(String? text) {
    if (text == null) return '';
    var cleaned = text;
    cleaned = cleaned.replaceAll(
      RegExp(r'<think\b[^>]*>.*?</think>', caseSensitive: false, dotAll: true),
      '',
    );
    cleaned = cleaned.replaceAll(
      RegExp(r'</?think\b[^>]*>', caseSensitive: false),
      '',
    );
    cleaned = cleaned.replaceAll(
      RegExp(r'</?thinking[^>]*>', caseSensitive: false),
      '',
    );
    final filteredLines = cleaned
        .split('\n')
        .where(
          (line) => !RegExp(
            r'^\s*(thinking|reasoning|thought process|internal reasoning)\b',
            caseSensitive: false,
          ).hasMatch(line.trim()),
        )
        .toList();
    cleaned = filteredLines.join('\n');
    cleaned = cleaned.replaceAll('*', '');
    cleaned = cleaned.replaceAll(RegExp(r'\n{3,}'), '\n\n').trim();
    return cleaned;
  }

  Future<void> _runHFInference(Uint8List imageBytes) async {
    try {
      final hfToken = dotenv.env['HF_TOKEN']?.trim() ?? '';
      if (hfToken.isEmpty) {
        throw Exception('Missing HF_TOKEN in .env file for Traditional Crops model.');
      }

      // Call Hugging Face inference API with binary image data
      final response = await http.post(
        Uri.parse(kHFModelUrl),
        headers: {
          'Authorization': 'Bearer $hfToken',
          'Content-Type': 'image/jpeg',
        },
        body: imageBytes,
      );

      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw Exception(
          'HF API error ${response.statusCode}: ${response.body}',
        );
      }

      final payload = jsonDecode(response.body);

      // Parse HF response - it's an array of classification results
      List<Map<String, dynamic>> results = [];
      if (payload is List) {
        results = payload
            .whereType<Map<String, dynamic>>()
            .toList();
      }

      if (results.isEmpty) {
        throw Exception('HF API returned no classification results.');
      }

      // Convert HF response to prediction entries
      final entries = <_PredictionEntry>[];
      for (final result in results) {
        final label = result['label'] as String? ?? 'Unknown';
        final score = result['score'];
        final probability = (score is num) ? score.toDouble() : 0.5;

        // Normalize label format (HF uses ___ for separators)
        final normalizedLabel = label
            .replaceAll('___', ' - ')
            .replaceAll('_', ' ')
            .replaceAll('  ', ' ')
            .trim();

        entries.add(
          _PredictionEntry(
            label: normalizedLabel,
            probability: probability,
          ),
        );
      }

      entries.sort((a, b) => b.probability.compareTo(a.probability));

      if (!mounted) return;
      setState(() {
        _predictions = entries.take(5).toList();
        _insights = [];
        _treatmentAdvice = null;
      });
      await _loadTreatmentAdvice();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = 'Traditional Crops analysis failed: ${e.toString()}';
      });
    }
  }

  Future<void> _selectModel(String? modelId) async {
    if (modelId == null) {
      return;
    }
    final next = _modelOptions.firstWhere(
      (option) => option.id == modelId,
      orElse: () => _selectedModel ?? _modelOptions.first,
    );
    if (_selectedModel?.id == next.id) {
      return;
    }
    setState(() {
      _selectedModel = next;
      _activeModel = null;
      _predictions = [];
      _insights = [];
      _treatmentAdvice = null;
      _usingHFModel = modelId == kTraditionalCropsModelId;
    });
    if (modelId != kTraditionalCropsModelId) {
      _modelLoadTask = _loadModels(clearImageError: false);
      await _modelLoadTask;
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final l10n = AppLocalizations.of(context)!;

    return AppBackground(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 24, 20, 32),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            DelayedReveal(
              child: SectionHeader(
                title: AppLocalizations.of(context)!.cropDetection,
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
                      l10n.imageInput,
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
                    if (_modelOptions.isNotEmpty) ...[
                      SizedBox(
                        width: double.infinity,
                        child: DropdownButtonFormField<String>(
                          key: ValueKey(_selectedModel?.id),
                          initialValue: _selectedModel?.id,
                          decoration: const InputDecoration(
                            labelText: 'Detection model',
                          ),
                          items: _modelOptions
                              .map(
                                (option) => DropdownMenuItem<String>(
                                  value: option.id,
                                  child: Text(option.displayName),
                                ),
                              )
                              .toList(),
                          onChanged: _loadingModel || _predicting
                              ? null
                              : _selectModel,
                        ),
                      ),
                      const SizedBox(height: 16),
                    ],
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
                            _activeModel == null ? 'Reload model' : 'Refresh model',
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
    final l10n = AppLocalizations.of(context)!;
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
            l10n.selectedImage,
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
    final l10n = AppLocalizations.of(context)!;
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
            l10n.topPredictions,
            style: Theme.of(
              context,
            ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 12),
          if (_buildSummary(l10n) != null) ...[
            _SummaryBanner(summary: _buildSummary(l10n)!),
            const SizedBox(height: 14),
          ],
          if (_predictions.isEmpty)
            Text(
              l10n.uploadLeafPhoto,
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
          if (_bestPrediction != null && _isHealthyLabel(_bestPrediction!.label)) ...[
            const SizedBox(height: 14),
            Text(
              l10n.healthyResult,
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              l10n.healthyClassMessage,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: scheme.onSurface.withValues(alpha: 0.75),
              ),
            ),
          ] else if (_bestDiseasePrediction != null) ...[
            const SizedBox(height: 14),
            _TreatmentCard(
              loading: _loadingTreatment,
              text: _treatmentAdvice,
              onRefresh: _loadTreatmentAdvice,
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

class _ModelOption {
  const _ModelOption({
    required this.id,
    required this.displayName,
    required this.assetPath,
    required this.labels,
    required this.numClasses,
  });

  final String id;
  final String displayName;
  final String assetPath;
  final List<String> labels;
  final int numClasses;

  factory _ModelOption.fromJson(Map<String, dynamic> json) {
    return _ModelOption(
      id: (json['id'] ?? '').toString(),
      displayName: (json['display_name'] ?? '').toString(),
      assetPath: (json['asset_path'] ?? '').toString(),
      labels: (json['labels'] as List<dynamic>? ?? const [])
          .map((item) => item.toString())
          .toList(),
      numClasses: (json['num_classes'] as num?)?.toInt() ?? 0,
    );
  }
}

class _TreatmentCard extends StatelessWidget {
  const _TreatmentCard({
    required this.loading,
    required this.text,
    required this.onRefresh,
  });

  final bool loading;
  final String? text;
  final VoidCallback onRefresh;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final l10n = AppLocalizations.of(context)!;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHighest.withValues(alpha: 0.35),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                l10n.treatmentGuidance,
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              IconButton(
                onPressed: loading ? null : onRefresh,
                icon: const Icon(Icons.refresh_rounded),
                iconSize: 20,
                tooltip: 'Refresh treatment advice',
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (loading)
            const Center(child: CircularProgressIndicator())
          else
            Text(
              text ?? l10n.treatmentAdviceNotAvailable,
              style: Theme.of(context).textTheme.bodySmall,
            ),
        ],
      ),
    );
  }
}
