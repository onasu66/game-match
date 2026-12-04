import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:game_match_app/app_theme.dart';
import 'package:game_match_app/ui/call_members.dart';

import 'font_loader.dart';

void main() {
  setUpAll(loadAppFonts);

  testWidgets('member list highlights active speaker', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(),
        home: const Scaffold(
          body: SizedBox(
            height: 400,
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
      ),
    );

    expect(find.text('HostPop'), findsOneWidget);
    expect(find.text('GuestFire'), findsOneWidget);
    expect(find.text('QuietOne'), findsOneWidget);
    expect(find.byKey(const Key('call_speaking_hint')), findsOneWidget);
    expect(find.textContaining('GuestFire'), findsWidgets);
    expect(find.textContaining('発話中'), findsOneWidget);
    expect(find.byKey(const Key('call_member_speaking_icon')), findsOneWidget);
    expect(find.textContaining('ミュート'), findsOneWidget);
  });

  testWidgets('empty speaking hint when nobody talks', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(),
        home: const Scaffold(
          body: SizedBox(
            height: 200,
            child: CallMemberList(
              members: [
                CallMemberInfo(
                  id: 'u1',
                  name: 'Solo',
                  isLocal: true,
                  micOn: false,
                  isSpeaking: false,
                ),
              ],
            ),
          ),
        ),
      ),
    );
    expect(find.text('いま話している人はいません'), findsOneWidget);
  });
}
