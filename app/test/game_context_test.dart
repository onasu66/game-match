import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:game_match_app/app_theme.dart';
import 'package:game_match_app/models/models.dart';
import 'package:game_match_app/screens/listing_detail_screen.dart';
import 'package:game_match_app/services/api_client.dart';
import 'package:game_match_app/services/session.dart';
import 'package:game_match_app/ui/game_context.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'font_loader.dart';

class _FakeApi extends ApiClient {
  _FakeApi() : super(baseUrl: 'http://example.invalid');

  String status = 'open';

  @override
  Future<Listing> listingDetail(String id) async {
    return Listing(
      id: id,
      hostId: 'u1',
      hostDisplayName: 'DemoHost',
      game: 'Valorant',
      rankNote: 'Gold',
      slots: 5,
      description: 'Game context demo',
      voiceOptional: true,
      status: status,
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
  Future<Listing> updateListingStatus({
    required String listingId,
    required String status,
  }) async {
    this.status = status;
    return listingDetail(listingId);
  }
}

void main() {
  setUpAll(loadAppFonts);

  testWidgets('game context banner shows title and status', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(),
        home: const Scaffold(
          body: CallGameContextBanner(
            gameTitle: 'Valorant',
            rankNote: 'Gold',
            status: 'in_game',
            roomName: 'listing-demo',
          ),
        ),
      ),
    );
    expect(find.text('Valorant'), findsOneWidget);
    expect(find.text('ランク: Gold'), findsOneWidget);
    expect(find.text('ゲーム中'), findsOneWidget);
    expect(find.textContaining('listing-demo'), findsOneWidget);
  });

  testWidgets('listing detail shows status chip and host actions', (tester) async {
    SharedPreferences.setMockInitialValues({
      'age_confirmed': true,
      'auth_token': 'fake',
    });
    final api = _FakeApi();
    final session = SessionController(api: api);
    session.user = User(
      id: 'u1',
      email: 'demo@example.com',
      displayName: 'DemoHost',
      birthDate: '2000-01-01',
      favoriteGames: const ['Valorant'],
      createdAt: '2026-01-01T00:00:00Z',
      ageVerified: true,
    );
    session.bootstrapped = true;
    session.ageConfirmed = true;

    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: session,
        child: MaterialApp(
          theme: buildAppTheme(),
          home: const ListingDetailScreen(listingId: 'listing-demo'),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('募集中'), findsWidgets);
    expect(find.text('ホスト操作'), findsOneWidget);
    expect(find.text('ゲーム中'), findsOneWidget);

    await tester.tap(find.widgetWithText(FilterChip, 'ゲーム中'));
    await tester.pumpAndSettle();
    expect(api.status, 'in_game');
    expect(find.textContaining('ゲーム中'), findsWidgets);
  });

  test('listing status labels', () {
    expect(listingStatusLabelJa('open'), '募集中');
    expect(listingStatusLabelJa('in_game'), 'ゲーム中');
    expect(listingStatusLabelJa('closed'), '終了');
  });
}
