import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import '../widgets/app_background.dart';
import '../widgets/delayed_reveal.dart';
import '../widgets/feature_card.dart';
import '../widgets/section_header.dart';

const bool kEnableChatbot = true;
const String kGroqApiKey =
    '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';
const String kGroqModel = 'qwen/qwen3-32b';

class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final _controller = TextEditingController();
  final _service = GroqChatService();
  final List<ChatMessage> _messages = [];
  bool _sending = false;
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _sendMessage() async {
    final text = _controller.text.trim();
    if (text.isEmpty || _sending) return;

    setState(() {
      _messages.add(ChatMessage(role: ChatRole.user, content: text));
      _sending = true;
      _error = null;
      _controller.clear();
    });

    try {
      final response = await _service.send(text, _messages);
      setState(() {
        _messages.add(ChatMessage(role: ChatRole.assistant, content: response));
      });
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

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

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
                        color: scheme.onSurface.withOpacity(0.7),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      children: [
                        Chip(
                          label: const Text('Disease treatment steps'),
                          backgroundColor: scheme.primary.withOpacity(0.12),
                        ),
                        Chip(
                          label: const Text('Fertilizer mix help'),
                          backgroundColor: scheme.secondary.withOpacity(0.2),
                        ),
                        Chip(
                          label: const Text('Safe spray timing'),
                          backgroundColor: scheme.tertiary.withOpacity(0.14),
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
                  child: const SectionHeader(
                    title: 'AI Agronomy Chat',
                    subtitle:
                        'Ask for disease treatment steps and crop advice.',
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
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    constraints: const BoxConstraints(maxWidth: 300),
                    decoration: BoxDecoration(
                      color: isUser
                          ? scheme.primary.withOpacity(0.9)
                          : scheme.surface,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Text(
                      message.content,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: isUser ? Colors.white : scheme.onSurface,
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _controller,
                    minLines: 1,
                    maxLines: 3,
                    textInputAction: TextInputAction.send,
                    onSubmitted: (_) => _sendMessage(),
                    decoration: const InputDecoration(
                      hintText: 'Ask about symptoms, sprays, or nutrient plans',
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

class GroqChatService {
  static final _client = http.Client();

  Future<String> send(String prompt, List<ChatMessage> history) async {
    final url = Uri.parse('https://api.groq.com/openai/v1/chat/completions');

    final messages = <Map<String, String>>[
      {
        'role': 'system',
        'content':
            'You are an agronomy assistant. Give concise, practical farming advice. Ask clarifying questions when needed.',
      },
      ...history.map(
        (message) => {
          'role': message.role == ChatRole.user ? 'user' : 'assistant',
          'content': message.content,
        },
      ),
      {'role': 'user', 'content': prompt},
    ];

    final response = await _client.post(
      url,
      headers: {
        'Authorization': 'Bearer $kGroqApiKey',
        'Content-Type': 'application/json',
      },
      body: jsonEncode({
        'model': kGroqModel,
        'messages': messages,
        'temperature': 0.4,
        'max_tokens': 512,
      }),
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
  final withoutThink =
      text.replaceAll(RegExp(r'<think>.*?</think>', dotAll: true), '');
  return withoutThink.trim();
}

enum ChatRole { user, assistant }

class ChatMessage {
  const ChatMessage({required this.role, required this.content});

  final ChatRole role;
  final String content;
}
