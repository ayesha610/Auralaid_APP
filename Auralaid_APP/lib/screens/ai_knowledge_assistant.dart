import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:lucide_icons/lucide_icons.dart';

import '../services/gemini_chat_service.dart';
import '../theme/bionic_theme.dart';
import '../widgets/bionic_scaffold.dart';

class AIKnowledgeAssistant extends StatefulWidget {
  const AIKnowledgeAssistant({super.key});

  @override
  State<AIKnowledgeAssistant> createState() => _AIKnowledgeAssistantState();
}

class _AIKnowledgeAssistantState extends State<AIKnowledgeAssistant> {
  final TextEditingController _controller = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  final List<Map<String, dynamic>> _messages = [
    {
      'role': 'ai',
      'text':
          'System online. Gemini assistant is ready. Ask for facts, guidance, or definitions.',
      'time': 'System',
    },
  ];

  bool _isThinking = false;

  String _nowStamp() =>
      '${DateTime.now().hour}:${DateTime.now().minute.toString().padLeft(2, '0')}';

  Future<void> _sendMessage(String prompt) async {
    if (prompt.trim().isEmpty) {
      return;
    }

    setState(() {
      _messages.add({
        'role': 'user',
        'text': prompt.trim(),
        'time': _nowStamp(),
      });
      _isThinking = true;
    });
    _controller.clear();
    _scrollToBottom();

    try {
      await Future.delayed(const Duration(milliseconds: 600));

      if (!mounted) {
        return;
      }

      final aiResponse = await GeminiChatService.generateReply(
        conversationMessages: _messages,
      );
      setState(() {
        _messages.add({
          'role': 'ai',
          'text': aiResponse,
          'time': _nowStamp(),
        });
      });
    } catch (e) {
      _showError(
        'AI request failed. Check internet and Gemini API key.',
      );
    } finally {
      if (mounted) {
        setState(() {
          _isThinking = false;
        });
        _scrollToBottom();
      }
    }
  }

  void _showError(String errorMsg) {
    setState(() {
      _messages.add({
        'role': 'error',
        'text': errorMsg,
        'time': _nowStamp(),
      });
    });
  }

  void _scrollToBottom() {
    Future.delayed(const Duration(milliseconds: 100), () {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  /// Renders `**bold**` segments for assistant copy.
  static List<InlineSpan> _spansForMessage(
    String text,
    TextStyle base,
    TextStyle bold,
  ) {
    final spans = <InlineSpan>[];
    final reg = RegExp(r'\*\*(.+?)\*\*');
    var start = 0;
    for (final m in reg.allMatches(text)) {
      if (m.start > start) {
        spans.add(TextSpan(text: text.substring(start, m.start), style: base));
      }
      spans.add(TextSpan(text: m.group(1), style: bold));
      start = m.end;
    }
    if (start < text.length) {
      spans.add(TextSpan(text: text.substring(start), style: base));
    }
    if (spans.isEmpty) {
      spans.add(TextSpan(text: text, style: base));
    }
    return spans;
  }

  @override
  void dispose() {
    _controller.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final surface = Theme.of(context).colorScheme.surface;
    final onSurface = Theme.of(context).colorScheme.onSurface;
    final dim = BionicTheme.dimText(context);

    return BionicScaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: BionicTheme.primary.withOpacity(0.2),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                LucideIcons.globe2,
                color: BionicTheme.primary,
                size: 14,
              ),
            ),
            const SizedBox(width: 8),
            const Text(
              'Gemini Assistant',
              style: TextStyle(fontWeight: FontWeight.w900, letterSpacing: 0.5),
            ),
          ],
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: Center(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: BionicTheme.safe.withOpacity(0.18),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: BionicTheme.safe.withOpacity(0.45)),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(LucideIcons.wifi, size: 12, color: BionicTheme.safe),
                    SizedBox(width: 5),
                    Text(
                      'ONLINE',
                      style: TextStyle(
                        color: BionicTheme.safe,
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.8,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
        leading: IconButton(
          icon: const Icon(LucideIcons.arrowLeft),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
            child: Text(
              'Gemini API · requires network + key',
              style: TextStyle(
                color: dim,
                fontSize: 11,
                fontWeight: FontWeight.w600,
                letterSpacing: 0.3,
              ),
              textAlign: TextAlign.center,
            ),
          ),
          Expanded(
            child: ListView.builder(
              controller: _scrollController,
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              itemCount: _messages.length,
              itemBuilder: (context, index) {
                final msg = _messages[index];
                final role = msg['role'] as String? ?? 'ai';
                final isUser = role == 'user';
                final isError = role == 'error';
                final scheme = Theme.of(context).colorScheme;
                final isDark = Theme.of(context).brightness == Brightness.dark;
                final aiBubbleBg = isError
                    ? BionicTheme.danger.withOpacity(isDark ? 0.22 : 0.12)
                    : (isDark
                        ? const Color(0xFF1A1F2E)
                        : scheme.surfaceContainerHighest);
                final aiTextColor = isDark ? Colors.white : scheme.onSurface;
                final timeColor = isDark
                    ? Colors.white.withOpacity(0.3)
                    : dim.withOpacity(0.65);
                final textStr = msg['text'] as String? ?? '';
                final baseStyle = TextStyle(
                  height: 1.45,
                  fontSize: 15,
                  color: isUser
                      ? Colors.white
                      : (isError ? BionicTheme.danger : aiTextColor),
                  fontWeight: isError ? FontWeight.w600 : FontWeight.normal,
                );
                final boldStyle = baseStyle.copyWith(fontWeight: FontWeight.w800);

                return Padding(
                  padding: const EdgeInsets.only(bottom: 24),
                  child: Row(
                    mainAxisAlignment:
                        isUser ? MainAxisAlignment.end : MainAxisAlignment.start,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (!isUser)
                        Container(
                          margin: const EdgeInsets.only(right: 12, top: 4),
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: (isError ? BionicTheme.danger : BionicTheme.safe)
                                .withOpacity(0.1),
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: (isError ? BionicTheme.danger : BionicTheme.safe)
                                  .withOpacity(0.3),
                            ),
                          ),
                          child: Icon(
                            isError ? LucideIcons.alertTriangle : LucideIcons.bot,
                            size: 16,
                            color: isError ? BionicTheme.danger : BionicTheme.safe,
                          ),
                        ),
                      Flexible(
                        child: Column(
                          crossAxisAlignment: isUser
                              ? CrossAxisAlignment.end
                              : CrossAxisAlignment.start,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 20,
                                vertical: 16,
                              ),
                              decoration: BoxDecoration(
                                color: isUser ? BionicTheme.primary : aiBubbleBg,
                                borderRadius: BorderRadius.only(
                                  topLeft: const Radius.circular(24),
                                  topRight: const Radius.circular(24),
                                  bottomLeft: isUser
                                      ? const Radius.circular(24)
                                      : Radius.zero,
                                  bottomRight: isUser
                                      ? Radius.zero
                                      : const Radius.circular(24),
                                ),
                                border: Border.all(
                                  color: onSurface.withOpacity(0.08),
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withOpacity(0.2),
                                    blurRadius: 10,
                                    offset: const Offset(0, 4),
                                  ),
                                ],
                              ),
                              child: isUser || isError
                                  ? Text(textStr, style: baseStyle)
                                  : Text.rich(
                                      TextSpan(
                                        children: _spansForMessage(
                                          textStr,
                                          baseStyle,
                                          boldStyle,
                                        ),
                                      ),
                                    ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              msg['time'] as String? ?? '',
                              style: TextStyle(
                                color: timeColor,
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (isUser)
                        Container(
                          margin: const EdgeInsets.only(left: 12, top: 4),
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: BionicTheme.primary.withOpacity(0.1),
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: BionicTheme.primary.withOpacity(0.3),
                            ),
                          ),
                          child: const Icon(
                            LucideIcons.user,
                            size: 16,
                            color: BionicTheme.primary,
                          ),
                        ),
                    ],
                  ),
                ).animate().fade(duration: 200.ms).slideY(begin: 0.1, end: 0);
              },
            ),
          ),
          if (_isThinking)
            Padding(
              padding: const EdgeInsets.only(bottom: 12, left: 60),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Row(
                  children: [
                    const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: BionicTheme.safe,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Text(
                      'Querying Gemini…',
                      style: TextStyle(
                        color: BionicTheme.safe.withOpacity(0.85),
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: surface.withOpacity(0.92),
              border: Border(
                top: BorderSide(color: onSurface.withOpacity(0.08)),
              ),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Container(
                    decoration: BoxDecoration(
                      color: onSurface.withOpacity(0.06),
                      borderRadius: BorderRadius.circular(30),
                      border: Border.all(color: onSurface.withOpacity(0.1)),
                    ),
                    child: TextField(
                      controller: _controller,
                      style: TextStyle(color: onSurface),
                      onSubmitted: _sendMessage,
                      textInputAction: TextInputAction.send,
                      decoration: InputDecoration(
                        hintText: 'Ask Gemini…',
                        hintStyle: TextStyle(color: dim.withOpacity(0.8)),
                        border: InputBorder.none,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 14,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                GestureDetector(
                  onTap: () => _sendMessage(_controller.text),
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: LinearGradient(
                        colors: [BionicTheme.primary, Color(0xFF00C2FF)],
                      ),
                    ),
                    child: const Icon(
                      LucideIcons.send,
                      color: Colors.white,
                      size: 20,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
