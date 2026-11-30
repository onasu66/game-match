/// Bundled dopamine screen art and game-tile asset paths.
class ScreenAssets {
  ScreenAssets._();

  static const homeHero = 'assets/dopa-art/dopa-home-hero.png';
  static const listingsEmpty = 'assets/dopa-art/dopa-empty-listings.png';
  static const callAtmosphere = 'assets/dopa-art/dopa-call-atmosphere.png';
  static const profileHeader = 'assets/dopa-art/dopa-profile-header.png';
  static const authWelcome = 'assets/dopa-art/dopa-auth-welcome.png';
  static const mascot = 'assets/dopa-art/dopa-mascot-main.png';

  static const tileFps = 'assets/dopa-art/tiles/tile-game-fps.png';
  static const tileMoba = 'assets/dopa-art/tiles/tile-game-moba.png';
  static const tileParty = 'assets/dopa-art/tiles/tile-game-party.png';

  /// Map existing [kGames] titles onto the three art tiles (no invented games).
  static String tileForGame(String game) {
    switch (game) {
      case 'League of Legends':
        return tileMoba;
      case 'Minecraft':
      case 'ストリートファイター':
        return tileParty;
      case 'Apex Legends':
      case 'Overwatch':
      case 'Valorant':
      default:
        return tileFps;
    }
  }
}
