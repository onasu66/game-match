
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:game_match_app/app_theme.dart';
import 'package:game_match_app/models/models.dart';
import 'package:game_match_app/ui/call_chat.dart';
import 'package:game_match_app/ui/call_controls.dart';
import 'package:game_match_app/ui/call_members.dart';
import 'package:game_match_app/ui/game_context.dart';

import 'font_loader.dart';

void main() {
  setUpAll(loadAppFonts);

  testWidgets('call-feature-controls demo', (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    await tester.pumpWidget(MaterialApp(
      theme: buildAppTheme(),
      home: Scaffold(
        backgroundColor: AppColors.surfaceAlt,
        body: Padding(
          padding: const EdgeInsets.all(16),
          child: CallControlsBar(
            micEnabled: false,
            speakerOn: true,
            onToggleMic: () {},
            onToggleSpeaker: () {},
            onLeave: () {},
          ),
        ),
      ),
    ));
    await tester.pump();
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/call-feature-controls.png'),
    );
  });

  testWidgets('call-feature-game-context demo', (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    await tester.pumpWidget(MaterialApp(
      theme: buildAppTheme(),
      home: Scaffold(
        backgroundColor: AppColors.surfaceAlt,
        body: Padding(
          padding: const EdgeInsets.all(16),
          child: HostStatusActions(
            listing: Listing(
              id: 'demo',
              hostId: 'u1',
              hostDisplayName: 'HostPop',
              game: 'Valorant',
              rankNote: 'Gold',
              slots: 5,
              description: '',
              voiceOptional: true,
              status: 'in_game',
              createdAt: '2026-01-01T00:00:00Z',
              memberCount: 3,
              members: const [],
            ),
            onSetStatus: (_) {},
          ),
        ),
      ),
    ));
    await tester.pump();
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/call-feature-game-context.png'),
    );
  });

  testWidgets('call-feature-chat demo', (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    await tester.pumpWidget(MaterialApp(
      theme: buildAppTheme(),
      home: Scaffold(
        backgroundColor: AppColors.surfaceAlt,
        body: Padding(
          padding: const EdgeInsets.all(16),
          child: CallChatPanel(
            messages: [
              CallChatMessage(
                kind: CallChatKind.chat,
                senderId: 'u2',
                senderName: 'GuestFire',
                atMs: 1,
                text: 'いまから行く！',
              ),
              CallChatMessage(
                kind: CallChatKind.stamp,
                senderId: 'u1',
                senderName: 'HostPop',
                atMs: 2,
                stampId: 'gg',
                isLocal: true,
              ),
              CallChatMessage(
                kind: CallChatKind.chat,
                senderId: 'u1',
                senderName: 'HostPop',
                atMs: 3,
                text: 'レモン隊形で',
                isLocal: true,
              ),
            ],
            onSendChat: (_) {},
            onSendStamp: (_) {},
          ),
        ),
      ),
    ));
    await tester.pump();
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/call-feature-chat.png'),
    );
  });

  testWidgets('call-feature-members demo', (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    await tester.pumpWidget(MaterialApp(
      theme: buildAppTheme(),
      home: const Scaffold(
        backgroundColor: AppColors.surfaceAlt,
        body: Padding(
          padding: EdgeInsets.all(16),
          child: CallMemberList(
            members: [
              CallMemberInfo(
                id: 'u1',
                name: 'HostPop',
                isLocal: true,
                micOn: true,
                isSpeaking: false,
                isHost: true,
              ),
              CallMemberInfo(
                id: 'u2',
                name: 'GuestFire',
                isLocal: false,
                micOn: true,
                isSpeaking: true,
              ),
              CallMemberInfo(
                id: 'u3',
                name: 'QuietOne',
                isLocal: false,
                micOn: false,
                isSpeaking: false,
              ),
            ],
          ),
        ),
      ),
    ));
    await tester.pump();
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/call-feature-members.png'),
    );
  });
}
