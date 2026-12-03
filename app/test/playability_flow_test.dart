import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:game_match_app/app_theme.dart';
import 'package:game_match_app/models/models.dart';
import 'package:game_match_app/screens/listing_detail_screen.dart';
import 'package:game_match_app/screens/listings_screen.dart';
import 'package:game_match_app/services/api_client.dart';
import 'package:game_match_app/services/session.dart';
import 'package:game_match_app/ui/visuals.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'font_loader.dart';

class _EmptyApi extends ApiClient {
  _EmptyApi() : super(baseUrl: 'http://example.invalid');

  @override
  Future<List<Listing>> listings({String? game}) async {
    await Future<void>.value();
    return const [];
  }
}

class _FailingListingsApi extends ApiClient {
  _FailingListingsApi() : super(baseUrl: 'http://example.invalid');

  @override
  Future<List<Listing>> listings({String? game}) async {
    throw ApiException('一覧の取得に失敗しました', statusCode: 503);
  }
}

class _JoinableApi extends ApiClient {
  _JoinableApi() : super(baseUrl: 'http://example.invalid');

  Listing _listing({required bool joined}) {
    return Listing(
      id: 'listing-1',
      hostId: 'host',
      hostDisplayName: 'Host',
      game: 'Valorant',
      rankNote: '',
      slots: 4,
      description: 'playability',
      voiceOptional: true,
      status: 'open',
      createdAt: '2026-01-01T00:00:00Z',
      memberCount: joined ? 2 : 1,
      members: [
        Member(
          userId: 'host',
          displayName: 'Host',
          email: 'host@example.com',
          joinedAt: '2026-01-01T00:00:00Z',
        ),
        if (joined)
          Member(
            userId: 'me',
            displayName: 'Me',
            email: 'me@example.com',
            joinedAt: '2026-01-01T00:01:00Z',
          ),
      ],
    );
  }

  @override
  Future<Listing> listingDetail(String id) async => _listing(joined: false);

  @override
  Future<Listing> joinListing(String id) async => _listing(joined: true);

  @override
  Future<CallCredentials> callToken(String listingId) async {
    throw ApiException('token not needed in this widget test', statusCode: 503);
  }
}

SessionController _session(ApiClient api, {String id = 'me'}) {
  SharedPreferences.setMockInitialValues({
    'age_confirmed': true,
    'auth_token': 'fake',
  });
  final session = SessionController(api: api);
  session.user = User(
    id: id,
    email: 'me@example.com',
    displayName: 'Me',
    birthDate: '2000-01-01',
    favoriteGames: const ['Valorant'],
    createdAt: '2026-01-01T00:00:00Z',
    ageVerified: true,
  );
  session.bootstrapped = true;
  session.ageConfirmed = true;
  return session;
}

void main() {
  setUpAll(loadAppFonts);

  Future<void> _pumpPhone(WidgetTester tester, Widget home, SessionController session) async {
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
    await tester.pumpAndSettle();
  }

  testWidgets('empty listings shows create CTA', (tester) async {
    await _pumpPhone(tester, const ListingsScreen(), _session(_EmptyApi()));
    expect(find.text('まだ募集がありません'), findsOneWidget);
    expect(find.widgetWithText(FilledButton, '募集を作成'), findsOneWidget);
    expect(find.byType(EmptyStateArt), findsOneWidget);
  });

  testWidgets('listings error shows retry panel', (tester) async {
    await _pumpPhone(
      tester,
      const ListingsScreen(),
      _session(_FailingListingsApi()),
    );
    expect(find.textContaining('一覧の取得に失敗'), findsOneWidget);
    expect(find.text('再試行'), findsOneWidget);
    expect(find.byType(ErrorRetryPanel), findsOneWidget);
  });

  testWidgets('join success shows snackbar with call action', (tester) async {
    await _pumpPhone(
      tester,
      const ListingDetailScreen(listingId: 'listing-1'),
      _session(_JoinableApi()),
    );
    expect(find.text('この募集に参加'), findsOneWidget);
    await tester.tap(find.text('この募集に参加'));
    await tester.pumpAndSettle();
    expect(find.textContaining('参加しました'), findsOneWidget);
    expect(find.text('通話へ'), findsOneWidget);
    expect(find.text('通話ルームに入る'), findsOneWidget);
  });
}
