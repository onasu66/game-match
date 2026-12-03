import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:game_match_app/config.dart';
import 'package:game_match_app/services/api_client.dart';

/// Hits the real production Worker. Skip with:
/// `flutter test --exclude-tags=integration`
@Tags(['integration'])
void main() {
  final api = ApiClient(baseUrl: kApiBase);
  final stamp = DateTime.now().millisecondsSinceEpoch;
  final rand = Random().nextInt(1 << 20);
  final email = 'play_it_${stamp}_$rand@example.com';
  const password = 'PlayTest1!';
  late String listingId;
  late String hostId;

  test('production API: register → listing → call-token → rate/report', () async {
    expect(
      kApiBase,
      'https://game-match-api.0v09979.workers.dev',
      reason: 'default API base must be production for playability',
    );

    final games = await api.games();
    expect(games, contains('Valorant'));

    final registered = await api.register(
      email: email,
      password: password,
      displayName: 'ItHost',
      birthDate: '1995-04-01',
      favoriteGames: const ['Valorant'],
    );
    api.setToken(registered.token);
    hostId = registered.user.id;

    final me = await api.me();
    expect(me.id, hostId);

    final listing = await api.createListing(
      game: 'Valorant',
      slots: 4,
      rankNote: 'integration',
      description: 'playability integration',
      voiceOptional: true,
    );
    listingId = listing.id;
    expect(listing.members.any((m) => m.userId == hostId), isTrue);

    final creds = await api.callToken(listingId);
    expect(creds.url, startsWith('wss://'));
    expect(creds.token, isNotEmpty);
    expect(creds.url, contains('livekit.cloud'));

    // Second user joins, rates, reports.
    final joinerApi = ApiClient(baseUrl: kApiBase);
    final joiner = await joinerApi.register(
      email: 'play_it_join_${stamp}_$rand@example.com',
      password: password,
      displayName: 'ItJoin',
      birthDate: '1994-08-08',
    );
    joinerApi.setToken(joiner.token);
    final joined = await joinerApi.joinListing(listingId);
    expect(joined.memberCount, greaterThanOrEqualTo(2));

    final joinerCreds = await joinerApi.callToken(listingId);
    expect(joinerCreds.token, isNotEmpty);

    final rating = await joinerApi.rateMember(
      listingId: listingId,
      toUserId: hostId,
      score: 5,
    );
    expect(rating.score, 5);

    final reasons = await joinerApi.reportReasons();
    expect(reasons, isNotEmpty);

    await joinerApi.reportMember(
      listingId: listingId,
      reportedUserId: hostId,
      reason: reasons.first.id,
      comment: 'integration playability',
    );
  });
}
