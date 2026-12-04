import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:game_match_app/app_theme.dart';
import 'package:game_match_app/ui/call_chat.dart';

import 'font_loader.dart';

void main() {
  setUpAll(loadAppFonts);

  test('codec round-trips chat and stamp payloads', () {
    final chatBytes = CallChatCodec.encodeChat(
      text: 'こんにちは',
      senderId: 'u1',
      senderName: 'Host',
      atMs: 100,
    );
    final chat = CallChatCodec.decode(chatBytes);
    expect(chat, isNotNull);
    expect(chat!.kind, CallChatKind.chat);
    expect(chat.text, 'こんにちは');
    expect(chat.senderName, 'Host');

    final stampBytes = CallChatCodec.encodeStamp(
      stampId: 'gg',
      senderId: 'u2',
      senderName: 'Guest',
      atMs: 200,
    );
    final stamp = CallChatCodec.decode(stampBytes);
    expect(stamp, isNotNull);
    expect(stamp!.kind, CallChatKind.stamp);
    expect(stamp.stampId, 'gg');
    expect(stamp.displayBody, 'GG');
  });

  test('codec rejects empty or unknown payloads', () {
    expect(CallChatCodec.decode([1, 2, 3]), isNull);
    expect(
      CallChatCodec.decode(
        CallChatCodec.encodeChat(
          text: '   ',
          senderId: 'u1',
          senderName: 'x',
        ),
      ),
      isNull,
    );
  });

  testWidgets('chat panel sends text and stamps', (tester) async {
    final sentChats = <String>[];
    final sentStamps = <String>[];
    final messages = <CallChatMessage>[];

    await tester.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(),
        home: Scaffold(
          body: StatefulBuilder(
            builder: (context, setState) {
              return CallChatPanel(
                messages: List.of(messages),
                onSendChat: (text) {
                  sentChats.add(text);
                  setState(() {
                    messages.add(
                      CallChatMessage(
                        kind: CallChatKind.chat,
                        senderId: 'me',
                        senderName: 'Me',
                        atMs: 1,
                        text: text,
                        isLocal: true,
                      ),
                    );
                  });
                },
                onSendStamp: (id) {
                  sentStamps.add(id);
                  setState(() {
                    messages.add(
                      CallChatMessage(
                        kind: CallChatKind.stamp,
                        senderId: 'me',
                        senderName: 'Me',
                        atMs: 2,
                        stampId: id,
                        isLocal: true,
                      ),
                    );
                  });
                },
              );
            },
          ),
        ),
      ),
    );

    expect(find.textContaining('まだメッセージなし'), findsOneWidget);

    await tester.enterText(find.byKey(const Key('call_chat_input')), 'よろしく');
    await tester.tap(find.byKey(const Key('call_chat_send')));
    await tester.pumpAndSettle();
    expect(sentChats, ['よろしく']);
    expect(find.text('よろしく'), findsOneWidget);

    await tester.tap(find.byKey(const Key('call_stamp_toggle')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('stamp_gg')));
    await tester.pumpAndSettle();
    expect(sentStamps, ['gg']);
    expect(find.text('GG'), findsWidgets);
  });
}
