import 'package:flutter/foundation.dart';
import 'package:e_go/features/routing/data/services/platform_env.dart';

/// Development tile source. Override with --dart-define=EGO_MAP_TILE_URL=...
/// A production host must be selected with an explicit usage agreement/SLA.
class MapTileConfig {
  const MapTileConfig._();

  static const _configuredUrl = String.fromEnvironment('EGO_MAP_TILE_URL');
  static const urlTemplate = _configuredUrl != ''
      ? _configuredUrl
      : kDebugMode
      ? 'https://tile.openstreetmap.org/{z}/{x}/{y}.png'
      : '';
  static const _configuredAttribution =
      String.fromEnvironment('EGO_MAP_ATTRIBUTION');
  static const attribution = _configuredAttribution != ''
      ? _configuredAttribution
      : kDebugMode
      ? '© OpenStreetMap contributors'
      : '';
  static bool get isConfigured =>
      !isFlutterTest() && urlTemplate != '' && attribution != '';

  static bool get showConfigurationError =>
      !isFlutterTest() && (urlTemplate == '' || attribution == '');
}
