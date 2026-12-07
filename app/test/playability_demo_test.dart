import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:game_match_app/app_theme.dart';
import 'package:game_match_app/models/models.dart';
import 'package:game_match_app/screens/age_gate_screen.dart';
import 'package:game_match_app/screens/auth_screen.dart';
import 'package:game_match_app/screens/call_screen.dart';
import 'package:game_match_app/screens/create_listing_screen.dart';
import 'package:game_match_app/screens/listing_detail_screen.dart';
import 'package:game_match_app/screens/listings_screen.dart';
import 'package:game_match_app/services/api_client.dart';
import 'package:game_match_app/services/session.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'font_loader.dart';

class _DemoApi extends ApiClient {
  _DemoApi() : super(baseUrl: 'http://example.invalid');

  @override
  Future<List<Listing>> listings({String? game}) async {
    await Future<void>.value();
    return [
      Listing(
        id: 'l1',
        hostId: 'u1',
        hostDisplayName: 'HostPop',
        game: 'Valorant',
        rankNote: '金',
        slots: 5,
        description: 'デモ募集',
        voiceOptional: true,
        status: 'open',
        createdAt: '2026-01-01T00:00:00Z',
        memberCount: 2,
        members: const [],
      ),
    ];
  }

  @override
  Future<Listing> listingDetail(String id) async {
    return Listing(
      id: id,
      hostId: 'u1',
      hostDisplayName: 'HostPop',
      game: 'Valorant',
      rankNote: '金',
      slots: 5,
      description: 'デモ募集',
      voiceOptional: true,
      status: 'open',
      createdAt: '2026-01-01T00:00:00Z',
      memberCount: 2,
      members: [
        Member(
          userId: 'u1',
          displayName: 'HostPop',
          email: 'h@example.com',
          joinedAt: '2026-01-01T00:00:00Z',
        ),
        Member(
          userId: 'u2',
          displayName: 'Guest',
          email: 'g@example.com',
          joinedAt: '2026-01-01T00:01:00Z',
        ),
      ],
    );
  }

  @override
  Future<CallCredentials> callToken(String listingId) async {
    throw ApiException('デモ: トークン取得後の接続は実機で確認', statusCode: 503);
  }
}

SessionController _loggedIn() {
  SharedPreferences.setMockInitialValues({
    'age_confirmed': true,
    'auth_token': 'demo',
  });
  final session = SessionController(api: _DemoApi());
  session.user = User(
    id: 'u1',
    email: 'h@example.com',
    displayName: 'HostPop',
    birthDate: '2000-01-01',
    favoriteGames: const ['Valorant'],
    createdAt: '2026-01-01T00:00:00Z',
    ageVerified: true,
  );
  session.bootstrapped = true;
  session.ageConfirmed = true;
  return session;
}

SessionController _ageGate() {
  SharedPreferences.setMockInitialValues({});
  final session = SessionController(api: _DemoApi());
  session.bootstrapped = true;
  return session;
}

Future<void> _pump(WidgetTester tester, {required Widget home, required SessionController session}) async {
  await tester.binding.setSurfaceSize(const Size(390, 844));
  await tester.pumpWidget(
    ChangeNotifierProvider.value(
      value: session,
      child: MaterialApp(theme: buildAppTheme(), home: home),
    ),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 300));
}

void main() {
  setUpAll(loadAppFonts);

  testWidgets('playability age gate golden', (tester) async {
    await _pump(tester, session: _ageGate(), home: const AgeGateScreen());
    expect(find.text('Game Duo'), findsWidgets);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/playability_age_gate.png'),
    );
  });

  testWidgets('playability auth golden', (tester) async {
    final s = _ageGate()..ageConfirmed = true;
    await _pump(tester, session: s, home: const AuthScreen());
    expect(find.text('ログイン'), findsWidgets);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/playability_auth.png'),
    );
  });

  testWidgets('playability listings golden', (tester) async {
    await _pump(tester, session: _loggedIn(), home: const ListingsScreen());
    await tester.pumpAndSettle();
    expect(find.text('Valorant'), findsOneWidget);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/playability_listings.png'),
    );
  });

  testWidgets('playability create listing golden', (tester) async {
    await _pump(tester, session: _loggedIn(), home: const CreateListingScreen());
    await tester.pumpAndSettle();
    expect(find.text('作成する'), findsOneWidget);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/playability_create_listing.png'),
    );
  });

  testWidgets('playability listing detail golden', (tester) async {
    await _pump(
      tester,
      session: _loggedIn(),
      home: const ListingDetailScreen(listingId: 'l1'),
    );
    await tester.pumpAndSettle();
    expect(find.text('通話ルームに入る'), findsOneWidget);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/playability_listing_detail.png'),
    );
  });

  testWidgets('playability call room golden', (tester) async {
    await _pump(
      tester,
      session: _loggedIn(),
      home: const CallScreen(listingId: 'l1', gameTitle: 'Valorant'),
    );
    await tester.pumpAndSettle();
    expect(find.text('再接続'), findsOneWidget);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/playability_call.png'),
    );
  });
}
