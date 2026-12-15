import 'package:flutter/material.dart';

import '../app_theme.dart';

class CallMemberInfo {
  const CallMemberInfo({
    required this.id,
    required this.name,
    required this.isLocal,
    required this.micOn,
    required this.isSpeaking,
    this.isHost = false,
  });

  final String id;
  final String name;
  final bool isLocal;
  final bool micOn;
  final bool isSpeaking;
  final bool isHost;
}

/// In-call member roster with speaking highlight (no new page).
class CallMemberList extends StatelessWidget {
  const CallMemberList({
    super.key,
    required this.members,
    this.speakingHint = true,
    this.onBlock,
  });

  final List<CallMemberInfo> members;
  final bool speakingHint;
  final ValueChanged<CallMemberInfo>? onBlock;

  @override
  Widget build(BuildContext context) {
    if (members.isEmpty) {
      return Center(
        child: Text(
          'メンバーがいません',
          style: Theme.of(context).textTheme.bodyMedium,
        ),
      );
    }

    final speakers = members.where((m) => m.isSpeaking).map((m) => m.name);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (speakingHint)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(
              speakers.isEmpty
                  ? 'いま話している人はいません'
                  : '話しています: ${speakers.join(' · ')}',
              key: const Key('call_speaking_hint'),
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: speakers.isEmpty
                        ? AppColors.cyanDeep
                        : AppColors.magentaDeep,
                  ),
            ),
          ),
        Expanded(
          child: ListView.separated(
            itemCount: members.length,
            separatorBuilder: (context, index) => const SizedBox(height: 6),
            itemBuilder: (context, i) => CallMemberTile(
              member: members[i],
              onBlock: onBlock == null || members[i].isLocal
                  ? null
                  : () => onBlock!(members[i]),
            ),
          ),
        ),
      ],
    );
  }
}

class CallMemberTile extends StatelessWidget {
  const CallMemberTile({super.key, required this.member, this.onBlock});

  final CallMemberInfo member;
  final VoidCallback? onBlock;

  @override
  Widget build(BuildContext context) {
    final speaking = member.isSpeaking;
    final borderColor =
        speaking ? AppColors.magenta : AppColors.outline;
    final bg = speaking
        ? AppColors.lemon
        : (member.micOn ? AppColors.mint : AppColors.bubble);

    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      curve: Curves.easeOut,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.white.withValues(alpha: 0.92),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: borderColor, width: speaking ? 3 : 2),
      ),
      child: Row(
        children: [
          CircleAvatar(
            backgroundColor: bg,
            foregroundColor: AppColors.ink,
            child: Icon(
              speaking
                  ? Icons.graphic_eq
                  : (member.micOn ? Icons.mic : Icons.mic_off),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  member.name,
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w900,
                      ),
                ),
                Text(
                  [
                    if (member.isLocal) 'あなた',
                    if (member.isHost) 'ホスト',
                    if (!member.isLocal && !member.isHost) 'メンバー',
                    if (speaking) '発話中',
                    if (!speaking && member.micOn) 'マイクON',
                    if (!speaking && !member.micOn) 'ミュート',
                  ].join(' · '),
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: speaking
                            ? AppColors.magentaDeep
                            : AppColors.cyanDeep,
                      ),
                ),
              ],
            ),
          ),
          if (speaking)
            const Icon(
              Icons.record_voice_over,
              color: AppColors.magenta,
              key: Key('call_member_speaking_icon'),
            ),
          if (onBlock != null)
            PopupMenuButton<String>(
              onSelected: (v) {
                if (v == 'block') onBlock!();
              },
              itemBuilder: (_) => const [
                PopupMenuItem(
                  value: 'block',
                  child: Text('ブロック'),
                ),
              ],
            ),
        ],
      ),
    );
  }
}
