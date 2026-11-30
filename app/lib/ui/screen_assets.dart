/// Bundled screen art and game-tile asset paths.
class ScreenAssets {
  ScreenAssets._();

  static const homeHero = 'assets/screen-art/screen-home-hero.png';
  static const listingsEmpty = 'assets/screen-art/screen-listings-empty.png';
  static const callAtmosphere = 'assets/screen-art/screen-call-atmosphere.png';
  static const profileHeader = 'assets/screen-art/screen-profile-header.png';
  static const authWelcome = 'assets/screen-art/screen-auth-welcome.png';

  static const tileFps = 'assets/screen-art/tile-game-fps.png';
  static const tileMoba = 'assets/screen-art/tile-game-moba.png';
  static const tileParty = 'assets/screen-art/tile-game-party.png';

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
