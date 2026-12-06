import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../app_theme.dart';

const String kCallChatTopic = 'game-match.chat';

/// Built-in pop stamp pack (emoji / text — no new image assets required).
const List<CallStamp> kCallStamps = [
  CallStamp(id: 'fire', glyph: '🔥', label: 'アツい'),
  CallStamp(id: 'gg', glyph: 'GG', label: 'GG'),
  CallStamp(id: 'clap', glyph: '👏', label: 'ナイス'),
  CallStamp(id: 'heart', glyph: '💗', label: '好き'),
  CallStamp(id: 'lemon', glyph: '🍋', label: 'レモン'),
  CallStamp(id: 'party', glyph: '🎉', label: 'やった'),
];

class CallStamp {
  const CallStamp({
    required this.id,
    required this.glyph,
    required this.label,
  });

  final String id;
  final String glyph;
  final String label;
}

CallStamp? stampById(String id) {
  for (final s in kCallStamps) {
    if (s.id == id) return s;
  }
  return null;
}

enum CallChatKind { chat, stamp }

class CallChatMessage {
  CallChatMessage({
    required this.kind,
    required this.senderId,
    required this.senderName,
    required this.atMs,
    this.text,
    this.stampId,
    this.isLocal = false,
  });

  final CallChatKind kind;
  final String senderId;
  final String senderName;
  final int atMs;
  final String? text;
  final String? stampId;
  final bool isLocal;

  String get displayBody {
    if (kind == CallChatKind.stamp) {
      final stamp = stampById(stampId ?? '');
      return stamp?.glyph ?? stampId ?? '?';
    }
    return text ?? '';
  }
}

/// Encode / decode LiveKit data payloads for in-call chat & stamps.
class CallChatCodec {
  static List<int> encodeChat({
    required String text,
    required String senderId,
    required String senderName,
    int? atMs,
  }) {
    return utf8.encode(
      jsonEncode({
        'v': 1,
        'type': 'chat',
        'text': text,
        'senderId': senderId,
        'senderName': senderName,
        'at': atMs ?? DateTime.now().millisecondsSinceEpoch,
      }),
    );
  }

  static List<int> encodeStamp({
    required String stampId,
    required String senderId,
    required String senderName,
    int? atMs,
  }) {
    return utf8.encode(
      jsonEncode({
        'v': 1,
        'type': 'stamp',
        'stampId': stampId,
        'senderId': senderId,
        'senderName': senderName,
        'at': atMs ?? DateTime.now().millisecondsSinceEpoch,
      }),
    );
  }

  static CallChatMessage? decode(
    List<int> data, {
    String? fallbackSenderId,
    String? fallbackSenderName,
    bool isLocal = false,
  }) {
    try {
      final raw = jsonDecode(utf8.decode(data));
      if (raw is! Map) return null;
      final map = Map<String, dynamic>.from(raw);
      final type = map['type'] as String? ?? '';
      final senderId =
          map['senderId'] as String? ?? fallbackSenderId ?? '';
      final senderName =
          map['senderName'] as String? ?? fallbackSenderName ?? senderId;
      final at = (map['at'] as num?)?.toInt() ??
          DateTime.now().millisecondsSinceEpoch;
      if (type == 'chat') {
        final text = (map['text'] as String? ?? '').trim();
        if (text.isEmpty) return null;
        return CallChatMessage(
          kind: CallChatKind.chat,
          senderId: senderId,
          senderName: senderName,
          atMs: at,
          text: text,
          isLocal: isLocal,
        );
      }
      if (type == 'stamp') {
        final stampId = map['stampId'] as String? ?? '';
        if (stampId.isEmpty) return null;
        return CallChatMessage(
          kind: CallChatKind.stamp,
          senderId: senderId,
          senderName: senderName,
          atMs: at,
          stampId: stampId,
          isLocal: isLocal,
        );
      }
      return null;
    } catch (_) {
      return null;
    }
  }
}

/// In-call chat transcript + composer + stamp tray (no new page).
class CallChatPanel extends StatefulWidget {
  const CallChatPanel({
    super.key,
    required this.messages,
    required this.onSendChat,
    required this.onSendStamp,
    this.compact = false,
  });

  final List<CallChatMessage> messages;
  final ValueChanged<String> onSendChat;
  final ValueChanged<String> onSendStamp;
  final bool compact;

  @override
  State<CallChatPanel> createState() => _CallChatPanelState();
}

class _CallChatPanelState extends State<CallChatPanel> {
  final _controller = TextEditingController();
  final _scroll = ScrollController();
  bool _showStamps = false;

  @override
  void dispose() {
    _controller.dispose();
    _scroll.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(covariant CallChatPanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.messages.length > oldWidget.messages.length) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!_scroll.hasClients) return;
        _scroll.animateTo(
          _scroll.position.maxScrollExtent,
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutBack,
        );
      });
    }
  }

  void _submit() {
    final text = _controller.text.trim();
    if (text.isEmpty) return;
    widget.onSendChat(text);
    _controller.clear();
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.white.withValues(alpha: 0.94),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.outline, width: 2.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 4),
            child: Row(
              children: [
                Text(
                  'チャット',
                  style: textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const Spacer(),
                TextButton.icon(
                  key: const Key('call_stamp_toggle'),
                  onPressed: () => setState(() => _showStamps = !_showStamps),
                  icon: const Icon(Icons.emoji_emotions_outlined, size: 18),
                  label: Text(_showStamps ? '閉じる' : 'スタンプ'),
                ),
              ],
            ),
          ),
          Expanded(
            child: widget.messages.isEmpty
                ? Center(
                    child: Text(
                      'まだメッセージなし — GG スタンプを送ってみよう',
                      textAlign: TextAlign.center,
                      style: textTheme.bodySmall?.copyWith(
                        color: AppColors.magentaDeep,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  )
                : ListView.builder(
                    controller: _scroll,
                    padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
                    itemCount: widget.messages.length,
                    itemBuilder: (context, i) {
                      final m = widget.messages[i];
                      final mine = m.isLocal;
                      return Align(
                        alignment: mine
                            ? Alignment.centerRight
                            : Alignment.centerLeft,
                        child: Container(
                          margin: const EdgeInsets.only(bottom: 6),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          constraints: BoxConstraints(
                            maxWidth: MediaQuery.sizeOf(context).width * 0.7,
                          ),
                          decoration: BoxDecoration(
                            color: mine ? AppColors.bubble : AppColors.surfaceAlt,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: AppColors.outline,
                              width: 1.5,
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                mine ? 'あなた' : m.senderName,
                                style: textTheme.labelSmall?.copyWith(
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.cyanDeep,
                                ),
                              ),
                              Text(
                                m.displayBody,
                                style: m.kind == CallChatKind.stamp
                                    ? textTheme.headlineSmall
                                    : textTheme.bodyMedium?.copyWith(
                                        fontWeight: FontWeight.w600,
                                      ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),
          if (_showStamps)
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
              child: Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final stamp in kCallStamps)
                    ActionChip(
                      key: Key('stamp_${stamp.id}'),
                      label: Text('${stamp.glyph} ${stamp.label}'),
                      onPressed: () {
                        HapticFeedback.selectionClick();
                        widget.onSendStamp(stamp.id);
                        setState(() => _showStamps = false);
                      },
                      side: const BorderSide(
                        color: AppColors.outline,
                        width: 2,
                      ),
                      backgroundColor: AppColors.lemon,
                    ),
                ],
              ),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    key: const Key('call_chat_input'),
                    controller: _controller,
                    minLines: 1,
                    maxLines: 2,
                    maxLength: 200,
                    decoration: const InputDecoration(
                      hintText: 'メッセージ…',
                      counterText: '',
                      isDense: true,
                    ),
                    textInputAction: TextInputAction.send,
                    onSubmitted: (_) => _submit(),
                  ),
                ),
                const SizedBox(width: 6),
                IconButton.filled(
                  key: const Key('call_chat_send'),
                  onPressed: _submit,
                  icon: const Icon(Icons.send),
                  style: IconButton.styleFrom(
                    backgroundColor: AppColors.magenta,
                    foregroundColor: AppColors.white,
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
