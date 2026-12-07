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
import 'package:game_match_app/screens/profile_screen.dart';
import 'package:game_match_app/services/api_client.dart';
import 'package:game_match_app/services/session.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'font_loader.dart';

class _FakeApi extends ApiClient {
  _FakeApi() : super(baseUrl: 'http://example.invalid');

  @override
  Future<List<Listing>> listings({String? game}) async {
    await Future<void>.value();
    return const [];
  }

  @override
  Future<Listing> listingDetail(String id) async {
    return Listing(
      id: id,
      hostId: 'u1',
      hostDisplayName: 'DemoHost',
      game: 'Valorant',
      rankNote: 'Gold',
      slots: 5,
      description: 'ポップUIデモ用の募集',
      voiceOptional: true,
      status: 'open',
      createdAt: '2026-01-01T00:00:00Z',
      memberCount: 2,
      members: [
        Member(
          userId: 'u1',
          displayName: 'DemoHost',
          email: 'demo@example.com',
          joinedAt: '2026-01-01T00:00:00Z',
        ),
        Member(
          userId: 'u2',
          displayName: 'GuestPlayer',
          email: 'guest@example.com',
          joinedAt: '2026-01-01T00:01:00Z',
        ),
      ],
    );
  }

  @override
  Future<CallCredentials> callToken(String listingId) async {
    throw ApiException('デモ用の擬似エラー', statusCode: 503);
  }

  @override
  Future<BillingStatus> billingStatus() async {
    await Future<void>.value();
    return BillingStatus(
      isPremium: false,
      plan: 'free',
      maxOpenListings: 1,
      freeMaxOpenListings: 1,
      premiumMaxOpenListings: 5,
      premiumDurationDays: 30,
      premiumPriceJpy: 480,
      productName: 'プレミアム',
      stripeEnabled: false,
      mockPurchaseAvailable: true,
      pointsBalance: 120,
      packs: const [],
      extraListingCost: 50,
      callCost: 20,
      freeCallsPerDay: 1,
      freeCallsRemainingToday: 1,
      rulesJa: const [],
      history: const [],
    );
  }

  @override
  Future<RatingSummary> myRatingSummary() async {
    await Future<void>.value();
    return RatingSummary(averageScore: 4.5, count: 2);
  }
}

SessionController _session({bool withUser = false, bool ageOk = true}) {
  SharedPreferences.setMockInitialValues({
    if (ageOk) 'age_confirmed': true,
    if (withUser) 'auth_token': 'fake',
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
      favoriteGames: const ['Valorant'],
      createdAt: '2026-01-01T00:00:00Z',
      ageVerified: true,
      pointsBalance: 120,
    );
  }
  return session;
}

Future<void> _pump(
  WidgetTester tester, {
  required Widget home,
  required SessionController session,
}) async {
  await tester.binding.setSurfaceSize(const Size(390, 844));
  await tester.pumpWidget(
    ChangeNotifierProvider.value(
      value: session,
      child: MaterialApp(
        theme: buildAppTheme(),
        home: home,
      ),
    ),
  );
  // Avoid pumpAndSettle (TabController can keep ticking). Fixed pumps are enough
  // for layout/text assertions; large PNG raster may still be blank on some CI.
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 300));
}

void main() {
  setUpAll(loadAppFonts);

  testWidgets('dopa age gate golden', (tester) async {
    await _pump(
      tester,
      session: _session(ageOk: false),
      home: const AgeGateScreen(),
    );
    expect(find.text('Game Duo'), findsWidgets);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/dopa_age_gate.png'),
    );
  });

  testWidgets('dopa auth welcome golden', (tester) async {
    await _pump(
      tester,
      session: _session(),
      home: const AuthScreen(),
    );
    expect(find.text('Game Duo'), findsWidgets);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/dopa_auth.png'),
    );
  });

  testWidgets('dopa listings empty golden', (tester) async {
    await _pump(
      tester,
      session: _session(withUser: true),
      home: const ListingsScreen(),
    );
    await tester.pumpAndSettle();
    expect(find.text('Game Duo'), findsWidgets);
    expect(find.text('まだ募集がありません'), findsOneWidget);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/dopa_listings_empty.png'),
    );
  });

  testWidgets('dopa listing detail golden', (tester) async {
    await _pump(
      tester,
      session: _session(withUser: true),
      home: const ListingDetailScreen(listingId: 'l1'),
    );
    await tester.pumpAndSettle();
    expect(find.text('Valorant'), findsOneWidget);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/dopa_listing_detail.png'),
    );
  });

  testWidgets('dopa create listing golden', (tester) async {
    await _pump(
      tester,
      session: _session(withUser: true),
      home: const CreateListingScreen(),
    );
    await tester.pumpAndSettle();
    expect(find.text('作成する'), findsOneWidget);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/dopa_create_listing.png'),
    );
  });

  testWidgets('dopa call error golden', (tester) async {
    await _pump(
      tester,
      session: _session(withUser: true),
      home: const CallScreen(listingId: 'l1', gameTitle: 'Valorant'),
    );
    await tester.pumpAndSettle();
    expect(find.text('Game Duo'), findsWidgets);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/dopa_call.png'),
    );
  });

  testWidgets('dopa profile golden', (tester) async {
    await _pump(
      tester,
      session: _session(withUser: true),
      home: const ProfileScreen(),
    );
    await tester.pumpAndSettle();
    expect(find.text('DemoHost'), findsWidgets);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/dopa_profile.png'),
    );
  });
}
