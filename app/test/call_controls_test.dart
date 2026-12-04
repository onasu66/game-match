import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:game_match_app/app_theme.dart';
import 'package:game_match_app/ui/call_controls.dart';

import 'font_loader.dart';

void main() {
  setUpAll(loadAppFonts);

  testWidgets('call controls expose mute speaker leave', (tester) async {
    var mic = false;
    var speaker = true;
    var left = false;

    await tester.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(),
        home: Scaffold(
          body: StatefulBuilder(
            builder: (context, setState) {
              return CallControlsBar(
                micEnabled: mic,
                speakerOn: speaker,
                onToggleMic: () => setState(() => mic = !mic),
                onToggleSpeaker: () => setState(() => speaker = !speaker),
                onLeave: () => left = true,
              );
            },
          ),
        ),
      ),
    );

    expect(find.byKey(const Key('call_mute_btn')), findsOneWidget);
    expect(find.byKey(const Key('call_speaker_btn')), findsOneWidget);
    expect(find.byKey(const Key('call_leave_btn')), findsOneWidget);
    expect(find.text('解除'), findsOneWidget);
    expect(find.text('スピーカー'), findsOneWidget);
    expect(find.text('退出'), findsOneWidget);

    await tester.tap(find.byKey(const Key('call_mute_btn')));
    await tester.pump();
    expect(find.text('ミュート'), findsOneWidget);

    await tester.tap(find.byKey(const Key('call_speaker_btn')));
    await tester.pump();
    expect(find.text('イヤホン'), findsOneWidget);

    await tester.tap(find.byKey(const Key('call_leave_btn')));
    await tester.pump();
    expect(left, isTrue);
  });

  testWidgets('leave confirm dialog returns choice', (tester) async {
    bool? confirmed;

    await tester.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(),
        home: Builder(
          builder: (context) {
            return Scaffold(
              body: FilledButton(
                onPressed: () async {
                  confirmed = await confirmLeaveCall(context);
                },
                child: const Text('open'),
              ),
            );
          },
        ),
      ),
    );

    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(find.text('通話から退出しますか？'), findsOneWidget);

    await tester.tap(find.text('キャンセル'));
    await tester.pumpAndSettle();
    expect(confirmed, isFalse);

    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('退出する'));
    await tester.pumpAndSettle();
    expect(confirmed, isTrue);
  });
}
