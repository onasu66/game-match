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
  _FakeApi({this.empty = false}) : super(baseUrl: 'http://example.invalid');

  final bool empty;

  @override
  Future<List<LiveStream>> listLiveStreams() async {
    await Future<void>.value();
    if (empty) return const [];
    return [
      LiveStream(
        id: 's1',
        hostId: 'u1',
        hostDisplayName: 'DemoHost',
        title: 'ランク配信やってます',
        status: 'live',
        createdAt: '2026-01-01T00:00:00Z',
      ),
      LiveStream(
        id: 's2',
        hostId: 'u2',
        hostDisplayName: 'GuestCaster',
        title: '雑談ライブ',
        status: 'live',
        createdAt: '2026-01-01T00:05:00Z',
      ),
    ];
  }
}

SessionController _session({
  required bool withUser,
  bool ageOk = true,
  bool emptyList = false,
}) {
  SharedPreferences.setMockInitialValues({
    if (ageOk) 'live_age_confirmed': true,
    if (withUser) 'live_auth_token': 'fake',
  });
  final session = SessionController(api: _FakeApi(empty: emptyList));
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

Future<void> _pump(WidgetTester tester, Widget home, SessionController session) async {
  await tester.binding.setSurfaceSize(const Size(390, 844));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  await tester.pumpWidget(
    ChangeNotifierProvider.value(
      value: session,
      child: MaterialApp(
        theme: buildAppTheme(),
        home: home,
      ),
    ),
  );
  await tester.pump(const Duration(milliseconds: 700));
  await tester.pumpAndSettle(const Duration(milliseconds: 200));
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadAppFonts);

  testWidgets('demo age gate', (tester) async {
    await _pump(tester, const AgeGateScreen(), _session(withUser: false, ageOk: false));
    expect(find.text('ライブ配信'), findsOneWidget);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/live-age-gate.png'),
    );
  });

  testWidgets('demo auth', (tester) async {
    await _pump(tester, const AuthScreen(), _session(withUser: false));
    expect(find.textContaining('ログイン'), findsWidgets);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/live-auth.png'),
    );
  });

  testWidgets('demo live list', (tester) async {
    await _pump(tester, const LiveListScreen(), _session(withUser: true));
    expect(find.text('ランク配信やってます'), findsOneWidget);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/live-list.png'),
    );
  });

  testWidgets('demo live empty', (tester) async {
    await _pump(tester, const LiveListScreen(), _session(withUser: true, emptyList: true));
    expect(find.textContaining('配信はまだない'), findsOneWidget);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/live-list-empty.png'),
    );
  });
}
