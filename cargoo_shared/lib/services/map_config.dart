import '../models/geo.dart';

/// Map settings, read from build-time values like the Supabase ones:
///
///   flutter run --dart-define=TOMTOM_API_KEY=your_key
///
/// Optional: `--dart-define=MAP_STYLE_URL=https://...` replaces the whole
/// style URL (use it to switch to another TomTom style or provider without
/// changing code).
class MapConfig {
  MapConfig._();

  /// Your TomTom API key. The key needs access to the Map Display and Assets
  /// APIs. Restrict it and set a usage cap in the TomTom dashboard, because
  /// a key inside an app can be extracted.
  static const String tomtomKey = String.fromEnvironment('TOMTOM_API_KEY');

  static const String _styleOverride = String.fromEnvironment('MAP_STYLE_URL');

  /// True when there is enough configuration to draw a map.
  static bool get isConfigured =>
      _styleOverride.isNotEmpty || tomtomKey.isNotEmpty;

  /// The MapLibre style (vector map look) the maps load. Uses TomTom's Orbis
  /// street-light style, which TomTom lists as a public preview; if it ever
  /// changes, set MAP_STYLE_URL instead of editing this.
  static String get styleUrl => _styleOverride.isNotEmpty
      ? _styleOverride
      : 'https://api.tomtom.com/maps/orbis/assets/styles/0.*/style.json'
          '?apiVersion=1&key=$tomtomKey&map=basic_street-light';

  /// Where maps open before the user's position is known: Luanda.
  static const GeoPoint defaultCenter = GeoPoint(-8.8390, 13.2894);

  /// Zoom used with [defaultCenter] (city level).
  static const double defaultZoom = 12;

  /// Zoom used when centring on one specific place or on the user.
  static const double placeZoom = 15;
}