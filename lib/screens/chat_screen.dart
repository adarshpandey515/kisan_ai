import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:http/http.dart' as http;
import 'package:provider/provider.dart';
import 'package:speech_to_text/speech_recognition_error.dart';
import 'package:speech_to_text/speech_recognition_result.dart';
import 'package:speech_to_text/speech_to_text.dart';

import '../l10n/app_localizations.dart';
import '../services/language_provider.dart';
import '../widgets/app_background.dart';
import '../widgets/delayed_reveal.dart';
import '../widgets/feature_card.dart';
import '../widgets/section_header.dart';

const bool kEnableChatbot = true;
const String kGroqModel = 'groq/compound-mini';

class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final _controller = TextEditingController();
  late GroqChatService _service;
  final _speechToText = SpeechToText();
  final _tts = FlutterTts();
  final Set<String> _availableSpeechLocaleIds = <String>{};
  final List<ChatMessage> _messages = [];
  bool _sending = false;
  bool _voiceReady = false;
  bool _isListening = false;
  bool _isSpeaking = false;
  String? _error;
  String _selectedSpeechLocaleId = 'hi-IN';
  String? _speakingText;

  @override
  void initState() {
    super.initState();
    final languageProvider = Provider.of<LanguageProvider>(context, listen: false);
    _service = GroqChatService(languageCode: languageProvider.languageCode);
    _initializeVoice();
  }

  @override
  void dispose() {
    _speechToText.stop();
    _tts.stop();
    _controller.dispose();
    super.dispose();
  }

  Future<void> _initializeVoice() async {
    try {
      final languageProvider = Provider.of<LanguageProvider>(context, listen: false);
      final available = await _speechToText.initialize(
        onStatus: _handleSpeechStatus,
        onError: _handleSpeechError,
      );
      final locales = await _speechToText.locales();
      _availableSpeechLocaleIds
        ..clear()
        ..addAll(locales.map((locale) => locale.localeId));
      
      _selectedSpeechLocaleId = languageProvider.getSTTLocaleId(languageProvider.languageCode);
      
      if (!_availableSpeechLocaleIds.contains(_selectedSpeechLocaleId)) {
        _selectedSpeechLocaleId = _preferredSpeechLocaleId();
      }

      await _tts.awaitSpeakCompletion(true);
      await _tts.setLanguage(languageProvider.getTTSLocaleId(languageProvider.languageCode));
      await _tts.setSpeechRate(0.42);
      await _tts.setPitch(1.0);
      _tts.setCompletionHandler(() {
        if (!mounted) return;
        setState(() {
          _isSpeaking = false;
          _speakingText = null;
        });
      });
      _tts.setCancelHandler(() {
        if (!mounted) return;
        setState(() {
          _isSpeaking = false;
          _speakingText = null;
        });
      });
      _tts.setErrorHandler((message) {
        if (!mounted) return;
        setState(() {
          _isSpeaking = false;
          _speakingText = null;
          _error = AppLocalizations.of(context)!.error;
        });
      });

      if (!mounted) return;
      setState(() {
        _voiceReady = available;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _voiceReady = false;
        _error = 'Voice features could not be initialized. ${e.toString()}';
      });
    }
  }

  String _preferredSpeechLocaleId() {
    final languageProvider = Provider.of<LanguageProvider>(context, listen: false);
    final localeId = languageProvider.getSTTLocaleId(languageProvider.languageCode);
    if (_availableSpeechLocaleIds.contains(localeId)) {
      return localeId;
    }
    return 'en-IN';
  }

  String _ttsLocaleIdForText(String text) {
    final languageProvider = Provider.of<LanguageProvider>(context, listen: false);
    return languageProvider.getTTSLocaleId(languageProvider.languageCode);
  }

  void _handleSpeechStatus(String status) {
    if (!mounted) return;
    setState(() {
      _isListening = status == 'listening';
    });
  }

  void _handleSpeechError(SpeechRecognitionError error) {
    if (!mounted) return;
    setState(() {
      _isListening = false;
      _error = '${AppLocalizations.of(context)!.error}: ${error.errorMsg}';
    });
  }

  void _handleSpeechResult(SpeechRecognitionResult result) {
    final spokenText = result.recognizedWords.trim();
    if (spokenText.isEmpty) return;

    _controller.value = TextEditingValue(
      text: spokenText,
      selection: TextSelection.collapsed(offset: spokenText.length),
    );

    if (!mounted) return;
    setState(() {
      _error = null;
    });
  }

  Future<void> _toggleListening() async {
    if (_isListening) {
      await _speechToText.stop();
      if (!mounted) return;
      setState(() {
        _isListening = false;
      });
      return;
    }

    var available = _voiceReady;
    if (!available) {
      available = await _speechToText.initialize(
        onStatus: _handleSpeechStatus,
        onError: _handleSpeechError,
      );
      if (!mounted) return;
      setState(() {
        _voiceReady = available;
      });
    }

    if (!available) {
      setState(() {
        _error = 'Microphone access is unavailable on this device.';
      });
      return;
    }

    setState(() {
      _error = null;
    });

    await _speechToText.listen(
      onResult: _handleSpeechResult,
      listenFor: const Duration(seconds: 45),
      pauseFor: const Duration(seconds: 4),
      localeId: _selectedSpeechLocaleId,
      listenOptions: SpeechListenOptions(
        partialResults: true,
        cancelOnError: true,
        listenMode: ListenMode.dictation,
      ),
    );

    if (!mounted) return;
    setState(() {
      _isListening = true;
    });
  }

  Future<void> _speakText(String text) async {
    final trimmed = _plainTextForSpeech(text);
    if (trimmed.isEmpty) return;

    try {
      setState(() {
        _error = null;
        _isSpeaking = true;
        _speakingText = trimmed;
      });
      await _tts.stop();
      await _tts.setLanguage(_ttsLocaleIdForText(trimmed));
      await _tts.speak(trimmed);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isSpeaking = false;
        _speakingText = null;
        _error = 'Text-to-speech failed. ${e.toString()}';
      });
    }
  }

  Future<void> _stopSpeaking() async {
    await _tts.stop();
    if (!mounted) return;
    setState(() {
      _isSpeaking = false;
      _speakingText = null;
    });
  }

  String? get _latestAssistantMessage {
    for (final message in _messages.reversed) {
      if (message.role == ChatRole.assistant) {
        return message.content;
      }
    }
    return null;
  }

  Future<void> _sendMessage() async {
    final text = _controller.text.trim();
    if (text.isEmpty || _sending) return;

    if (_isListening) {
      await _speechToText.stop();
    }

    setState(() {
      _messages.add(ChatMessage(role: ChatRole.user, content: text));
      _sending = true;
      _error = null;
      _controller.clear();
    });

    try {
      final languageProvider = Provider.of<LanguageProvider>(context, listen: false);
      _service.languageCode = languageProvider.languageCode;
      
      final response = await _service.send(text, _messages);
      setState(() {
        _messages.add(ChatMessage(role: ChatRole.assistant, content: response));
      });
      await _speakText(response);
    } catch (e) {
      setState(() {
        _error = e.toString();
      });
    } finally {
      setState(() {
        _sending = false;
      });
    }
  }

  String _getVoiceLocaleLabel(String localeId) {
    return {
      'en-IN': 'English',
      'hi-IN': 'हिंदी',
      'mr-IN': 'मराठी',
      'gu-IN': 'ગુજરાતી',
    }[localeId] ?? localeId;
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final l10n = AppLocalizations.of(context)!;
    final languageProvider = Provider.of<LanguageProvider>(context);

    if (!kEnableChatbot) {
      return AppBackground(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SectionHeader(
                title: 'AI Agronomy Chat',
                subtitle: 'Personalized crop advice is in preview mode.',
              ),
              const SizedBox(height: 20),
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: scheme.surface,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Coming soon',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Chat with an agronomy assistant for treatment, fertilizer plans, and safety notes.',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: scheme.onSurface.withValues(alpha: 0.7),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      children: [
                        Chip(
                          label: const Text('Disease treatment steps'),
                          backgroundColor: scheme.primary.withValues(alpha: 0.12),
                        ),
                        Chip(
                          label: const Text('Fertilizer mix help'),
                          backgroundColor: scheme.secondary.withValues(alpha: 0.2),
                        ),
                        Chip(
                          label: const Text('Safe spray timing'),
                          backgroundColor: scheme.tertiary.withValues(alpha: 0.14),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              const DelayedReveal(
                delay: Duration(milliseconds: 140),
                child: FeatureCard(
                  icon: Icons.book_outlined,
                  title: 'Knowledge base',
                  subtitle: 'Localized crop care references will appear here.',
                ),
              ),
              const SizedBox(height: 12),
              const DelayedReveal(
                delay: Duration(milliseconds: 220),
                child: FeatureCard(
                  icon: Icons.timeline_rounded,
                  title: 'Season plans',
                  subtitle:
                      'Auto-generated growth schedules will be available.',
                ),
              ),
            ],
          ),
        ),
      );
    }

    return AppBackground(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
            child: Row(
              children: [
                Expanded(
                  child: SectionHeader(
                    title: l10n.chatWithAI,
                    subtitle: l10n.askAnything,
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.outlined(
                  onPressed: _isSpeaking
                      ? _stopSpeaking
                      : (_latestAssistantMessage == null || _sending
                      ? null
                      : () => _speakText(_latestAssistantMessage!)),
                  tooltip: _isSpeaking ? l10n.stopSpeaking : 'Speak latest reply',
                  icon: Icon(
                    _isSpeaking
                        ? Icons.stop_circle_outlined
                        : Icons.record_voice_over_rounded,
                  ),
                ),
                if (_sending)
                  SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.5,
                      color: scheme.secondary,
                    ),
                  ),
              ],
            ),
          ),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
              child: Text(_error!, style: TextStyle(color: scheme.error)),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 4),
            child: Column(
              children: [
                Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    l10n.selectLanguage,
                    style: Theme.of(context).textTheme.labelSmall,
                  ),
                ),
                const SizedBox(height: 8),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      for (final locale in languageProvider.supportedLocales)
                        Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: ChoiceChip(
                            label: Text(languageProvider.getLanguageName(locale.languageCode)),
                            selected: languageProvider.languageCode == locale.languageCode,
                            onSelected: (selected) {
                              if (selected) {
                                languageProvider.setLanguage(locale.languageCode);
                                setState(() {
                                  _selectedSpeechLocaleId = languageProvider.getSTTLocaleId(locale.languageCode);
                                  _service.languageCode = locale.languageCode;
                                });
                              }
                            },
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 4),
            child: Align(
              alignment: Alignment.centerLeft,
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    for (final localeId in ['en-IN', 'hi-IN', 'mr-IN', 'gu-IN'])
                      if (_availableSpeechLocaleIds.contains(localeId))
                        Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: FilterChip(
                            label: Text(_getVoiceLocaleLabel(localeId)),
                            selected: _selectedSpeechLocaleId == localeId,
                            onSelected: (selected) {
                              if (selected) {
                                setState(() {
                                  _selectedSpeechLocaleId = localeId;
                                });
                              }
                            },
                            avatar: const Icon(Icons.record_voice_over_rounded),
                          ),
                        ),
                  ],
                ),
              ),
            ),
          ),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
              itemCount: _messages.length,
              itemBuilder: (context, index) {
                final message = _messages[index];
                final isUser = message.role == ChatRole.user;
                return Align(
                  alignment: isUser
                      ? Alignment.centerRight
                      : Alignment.centerLeft,
                  child: Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: EdgeInsets.fromLTRB(
                      14,
                      10,
                      isUser ? 14 : 8,
                      10,
                    ),
                    constraints: const BoxConstraints(maxWidth: 300),
                    decoration: BoxDecoration(
                      color: isUser
                          ? scheme.primary.withValues(alpha: 0.9)
                          : scheme.surface,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Flexible(
                          child: RichText(
                            text: TextSpan(
                              style: Theme.of(
                                context,
                              ).textTheme.bodyMedium?.copyWith(
                                color: isUser ? Colors.white : scheme.onSurface,
                              ),
                              children: _messageSpans(
                                context,
                                message.content,
                                isUser: isUser,
                              ),
                            ),
                          ),
                        ),
                        if (!isUser) ...[
                          const SizedBox(width: 6),
                          IconButton(
                            onPressed: () {
                              final plainText = _plainTextForSpeech(
                                message.content,
                              );
                              if (_isSpeaking && _speakingText == plainText) {
                                _stopSpeaking();
                                return;
                              }
                              _speakText(message.content);
                            },
                            iconSize: 18,
                            splashRadius: 18,
                            visualDensity: VisualDensity.compact,
                            tooltip: _isSpeaking &&
                                    _speakingText ==
                                        _plainTextForSpeech(message.content)
                                ? l10n.stopSpeaking
                                : 'Speak message',
                            icon: Icon(
                              _isSpeaking &&
                                      _speakingText ==
                                          _plainTextForSpeech(message.content)
                                  ? Icons.stop_circle_outlined
                                  : Icons.volume_up_rounded,
                              color: scheme.secondary,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
          if (_isListening)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  l10n.listening,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: scheme.secondary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          if (_isSpeaking)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
              child: Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  onPressed: _stopSpeaking,
                  icon: const Icon(Icons.stop_circle_outlined),
                  label: Text(l10n.stopSpeaking),
                ),
              ),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
            child: Row(
              children: [
                IconButton.filledTonal(
                  onPressed: _sending ? null : _toggleListening,
                  tooltip: _isListening ? 'Stop listening' : l10n.voiceInput,
                  icon: Icon(
                    _isListening ? Icons.mic_off_rounded : Icons.mic_rounded,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextField(
                    controller: _controller,
                    minLines: 1,
                    maxLines: 3,
                    textInputAction: TextInputAction.send,
                    onSubmitted: (_) => _sendMessage(),
                    decoration: InputDecoration(
                      hintText: l10n.typeMessage,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                IconButton.filled(
                  onPressed: _sendMessage,
                  icon: const Icon(Icons.send_rounded),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

String _plainTextForSpeech(String text) {
  return text
      .replaceAllMapped(
        RegExp(r'\*\*(.+?)\*\*', dotAll: true),
        (match) => match.group(1) ?? '',
      )
      .replaceAll('*', '')
      .trim();
}

List<InlineSpan> _messageSpans(
  BuildContext context,
  String text, {
  required bool isUser,
}) {
  final baseStyle = Theme.of(context).textTheme.bodyMedium?.copyWith(
        color: isUser ? Colors.white : Theme.of(context).colorScheme.onSurface,
      );
  final boldStyle = baseStyle?.copyWith(fontWeight: FontWeight.w700);
  final pattern = RegExp(r'\*\*(.+?)\*\*', dotAll: true);
  final spans = <InlineSpan>[];
  var currentIndex = 0;

  for (final match in pattern.allMatches(text)) {
    if (match.start > currentIndex) {
      spans.add(
        TextSpan(
          text: text.substring(currentIndex, match.start).replaceAll('*', ''),
          style: baseStyle,
        ),
      );
    }

    spans.add(
      TextSpan(
        text: match.group(1) ?? '',
        style: boldStyle,
      ),
    );
    currentIndex = match.end;
  }

  if (currentIndex < text.length) {
    spans.add(
      TextSpan(
        text: text.substring(currentIndex).replaceAll('*', ''),
        style: baseStyle,
      ),
    );
  }

  if (spans.isEmpty) {
    spans.add(TextSpan(text: text.replaceAll('*', ''), style: baseStyle));
  }

  return spans;
}

class GroqChatService {
  static final _client = http.Client();
  String languageCode = 'en';

  GroqChatService({this.languageCode = 'en'});

  Future<String> send(String prompt, List<ChatMessage> history) async {
    final apiKey = dotenv.env['GROQ_API_KEY']?.trim() ?? '';
    if (apiKey.isEmpty) {
      throw Exception('Missing GROQ_API_KEY in .env file.');
    }

    final url = Uri.parse('https://api.groq.com/openai/v1/chat/completions');

    final languageNames = {
      'en': 'English',
      'hi': 'Hindi',
      'mr': 'Marathi',
      'gu': 'Gujarati',
    };

    final messages = <Map<String, String>>[
      {
        'role': 'system',
        'content':
            'You are an agronomy assistant for Indian farmers. Language: ${languageNames[languageCode] ?? 'English'}. '
            'Always respond in ${languageNames[languageCode] ?? 'English'} language. '
            'For real-time information (market prices, weather, disease outbreaks, fertilizer costs, government schemes), use web search tools. '
            'Give concise, practical farming advice. Do not use tables or diagrams - reply in normal text only. '
            'Do not answer questions unrelated to farming or crops. '
            'If unsure, say you do not know and can only help with farming and crop-related topics.',
      },
      ...history.map(
        (message) => {
          'role': message.role == ChatRole.user ? 'user' : 'assistant',
          'content': message.content,
        },
      ),
      {'role': 'user', 'content': prompt},
    ];

    final requestBody = {
      'model': 'groq/compound',
      'messages': messages,
      'temperature': 0.7,
      'max_completion_tokens': 1024,
      'top_p': 1,
      'stream': false,
      'compound_custom': {
        'tools': {
          'enabled_tools': ['web_search', 'visit_website']
        }
      }
    };

    final response = await _client.post(
      url,
      headers: {
        'Authorization': 'Bearer $apiKey',
        'Content-Type': 'application/json',
      },
      body: jsonEncode(requestBody),
    );

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception('Groq error ${response.statusCode}: ${response.body}');
    }

    final payload = jsonDecode(response.body) as Map<String, dynamic>;
    final choices = payload['choices'] as List<dynamic>?;
    if (choices == null || choices.isEmpty) {
      throw Exception('Groq response missing choices.');
    }

    final message = choices.first['message'] as Map<String, dynamic>?;
    final content = message?['content'] as String?;
    if (content == null) {
      throw Exception('Groq response missing content.');
    }

    return _stripThinkTags(content).trim();
  }
}

String _stripThinkTags(String text) {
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
    RegExp(r'^\s*thinking[:\s-]*', caseSensitive: false),
    '',
  );

  return cleaned.trim();
}

enum ChatRole { user, assistant }

class ChatMessage {
  const ChatMessage({required this.role, required this.content});

  final ChatRole role;
  final String content;
}
