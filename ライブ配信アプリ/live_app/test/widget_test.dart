import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:live_streaming_app/app_theme.dart';
import 'package:live_streaming_app/models/models.dart';
import 'package:live_streaming_app/screens/age_gate_screen.dart';
import 'package:live_streaming_app/screens/auth_screen.dart';
import 'package:live_streaming_app/screens/live_list_screen.dart';
import 'package:live_streaming_app/services/api_client.dart';
import 'package:live_streaming_app/services/session.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'font_loader.dart';

class _FakeApi extends ApiClient {
  _FakeApi() : super(baseUrl: 'http://example.invalid');

  @override
  Future<List<LiveStream>> listLiveStreams() async {
    await Future<void>.value();
    return [
      LiveStream(
        id: 's1',
        hostId: 'u1',
        hostDisplayName: 'DemoHost',
        title: 'テスト配信',
        status: 'live',
        createdAt: '2026-01-01T00:00:00Z',
      ),
    ];
  }
}

SessionController _session({required bool withUser, bool ageOk = true}) {
  SharedPreferences.setMockInitialValues({
    if (ageOk) 'live_age_confirmed': true,
    if (withUser) 'live_auth_token': 'fake',
  });
  final session = SessionController(api: _FakeApi());
  session.bootstrapped = true;
  session.ageConfirmed = ageOk;
  if (withUser) {
    session.user = User(
      id: 'u1',
      email: 'demo@example.com',
      displayName: 'DemoHost',
      birthDate: '2000-01-01',
      favoriteGames: const [],
      createdAt: '2026-01-01T00:00:00Z',
      ageVerified: true,
    );
  }
  return session;
}

Future<void> _pump(WidgetTester tester, Widget child, SessionController session) async {
  await tester.binding.setSurfaceSize(const Size(390, 844));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  await tester.pumpWidget(
    ChangeNotifierProvider.value(
      value: session,
      child: MaterialApp(
        theme: buildAppTheme(),
        home: child,
      ),
    ),
  );
  await tester.pump(const Duration(milliseconds: 500));
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadAppFonts);

  testWidgets('age gate shows brand and 18+ CTA', (tester) async {
    await _pump(tester, const AgeGateScreen(), _session(withUser: false, ageOk: false));
    expect(find.text('ライブ配信'), findsOneWidget);
    expect(find.text('18歳以上です'), findsOneWidget);
  });

  testWidgets('auth screen shows login tab', (tester) async {
    await _pump(tester, const AuthScreen(), _session(withUser: false));
    expect(find.text('ログイン'), findsWidgets);
    expect(find.text('新規登録'), findsOneWidget);
  });

  testWidgets('live list shows stream card', (tester) async {
    await _pump(tester, const LiveListScreen(), _session(withUser: true));
    await tester.pumpAndSettle();
    expect(find.text('テスト配信'), findsOneWidget);
    expect(find.text('配信する'), findsOneWidget);
  });
}
