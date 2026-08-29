import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../models/chat_message.dart';
import '../../services/api_client.dart';
import '../../services/auth_store.dart';

class ChatbotScreen extends StatefulWidget {
  const ChatbotScreen({super.key, required this.authStore});

  final AuthStore authStore;

  @override
  State<ChatbotScreen> createState() => _ChatbotScreenState();
}

class _ChatbotScreenState extends State<ChatbotScreen> {
  static const List<String> _quickPrompts = [
    'How do I book an appointment?',
    'Can you explain my upcoming appointment status?',
    'How can I view my treatment records and invoices?',
    'How do I contact my clinic?',
    'Can you explain basic billing and payment steps in the portal?',
  ];

  final TextEditingController _controller = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  List<ChatMessage> _messages = const [
    ChatMessage(
      role: 'assistant',
      content:
          'Hello. I can help with appointments, records, billing, clinic contact details, and general portal guidance.',
    ),
  ];
  String? _error;
  bool _isSending = false;

  @override
  void dispose() {
    _controller.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _send([String? prompt]) async {
    final text = (prompt ?? _controller.text).trim();
    if (text.isEmpty || _isSending) return;

    final token = widget.authStore.token;
    if (token == null || token.isEmpty) {
      setState(() => _error = 'Your session expired. Please log in again.');
      return;
    }

    FocusScope.of(context).unfocus();
    _controller.clear();

    final history = List<ChatMessage>.from(_messages);

    setState(() {
      _isSending = true;
      _error = null;
      _messages = [
        ...history,
        const ChatMessage(role: 'user', content: ''),
      ];
      _messages[_messages.length - 1] =
          ChatMessage(role: 'user', content: text);
    });
    _scrollToBottom();

    try {
      final updatedMessages = await widget.authStore.api.sendChatMessage(
        token: token,
        message: text,
        history: history
            .where((message) => message.content.trim().isNotEmpty)
            .toList(),
      );

      if (!mounted) return;
      setState(() {
        _messages = updatedMessages.isEmpty ? _messages : updatedMessages;
        _isSending = false;
      });
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.message;
        _isSending = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error =
            'The assistant is temporarily unavailable right now. Please try again in a moment.';
        _isSending = false;
      });
    }

    _scrollToBottom();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scrollController.hasClients) return;
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent + 120,
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOut,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final patient = widget.authStore.patient;
    final error = _error;

    return Scaffold(
      appBar: AppBar(title: const Text('Patient Assistant')),
      body: Column(
        children: [
          Container(
            width: double.infinity,
            margin: const EdgeInsets.fromLTRB(16, 16, 16, 12),
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF0A1828), AppTheme.navy, Color(0xFF0A2A28)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  patient == null
                      ? 'Portal Assistant'
                      : 'Hello, ${patient.firstName}',
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                        color: Colors.white,
                      ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Ask about booking, appointments, records, billing, and clinic contact details.',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: AppTheme.fade(Colors.white, 0.76),
                        height: 1.6,
                      ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: _quickPrompts
                    .map(
                      (prompt) => Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ActionChip(
                          label: Text(prompt),
                          backgroundColor: Colors.white,
                          side: const BorderSide(color: AppTheme.border),
                          labelStyle:
                              Theme.of(context).textTheme.bodySmall?.copyWith(
                                    color: AppTheme.textSecondary,
                                    fontWeight: FontWeight.w600,
                                  ),
                          onPressed: _isSending ? null : () => _send(prompt),
                        ),
                      ),
                    )
                    .toList(),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Conversation',
                        style:
                            Theme.of(context).textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.w700,
                                  color: AppTheme.text,
                                ),
                      ),
                      const SizedBox(height: 16),
                      if (error != null)
                        Container(
                          width: double.infinity,
                          margin: const EdgeInsets.only(bottom: 14),
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFEF2F2),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: const Color(0xFFFECACA)),
                          ),
                          child: Text(
                            error,
                            style: Theme.of(context)
                                .textTheme
                                .bodyMedium
                                ?.copyWith(
                                  color: const Color(0xFFC53030),
                                  fontWeight: FontWeight.w600,
                                ),
                          ),
                        ),
                      Expanded(
                        child: ListView.builder(
                          controller: _scrollController,
                          itemCount: _messages.length + (_isSending ? 1 : 0),
                          itemBuilder: (context, index) {
                            if (_isSending && index == _messages.length) {
                              return const _TypingBubble();
                            }

                            final message = _messages[index];
                            return _ChatBubble(message: message);
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: TextField(
                      controller: _controller,
                      minLines: 1,
                      maxLines: 5,
                      textInputAction: TextInputAction.newline,
                      decoration: const InputDecoration(
                        hintText:
                            'Ask about booking, records, bills, or clinic details...',
                      ),
                      onSubmitted: (_) => _send(),
                    ),
                  ),
                  const SizedBox(width: 10),
                  FilledButton(
                    onPressed: _isSending ? null : () => _send(),
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(56, 56),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(18),
                      ),
                    ),
                    child: _isSending
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              valueColor:
                                  AlwaysStoppedAnimation<Color>(Colors.white),
                            ),
                          )
                        : const Icon(Icons.send_rounded),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ChatBubble extends StatelessWidget {
  const _ChatBubble({required this.message});

  final ChatMessage message;

  @override
  Widget build(BuildContext context) {
    final alignEnd = message.isUser;
    final bubbleColor = alignEnd ? AppTheme.teal : const Color(0xFFF8FAFC);
    final textColor = alignEnd ? Colors.white : AppTheme.text;
    final borderColor = alignEnd ? AppTheme.teal : AppTheme.border;

    return Align(
      alignment: alignEnd ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        constraints: const BoxConstraints(maxWidth: 340),
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: bubbleColor,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(18),
            topRight: const Radius.circular(18),
            bottomLeft: Radius.circular(alignEnd ? 18 : 6),
            bottomRight: Radius.circular(alignEnd ? 6 : 18),
          ),
          border: Border.all(color: borderColor),
        ),
        child: Text(
          message.content,
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: textColor,
                height: 1.55,
              ),
        ),
      ),
    );
  }
}

class _TypingBubble extends StatelessWidget {
  const _TypingBubble();

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: const Color(0xFFF8FAFC),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppTheme.border),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: const [
            SizedBox(
              width: 14,
              height: 14,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
            SizedBox(width: 10),
            Text('Assistant is thinking...'),
          ],
        ),
      ),
    );
  }
}
