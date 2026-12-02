import 'dart:ui';

/// Deterministic color generation for territory polygons.
class TerritoryColorUtils {
  TerritoryColorUtils._();

  /// Primary green hex for the current user
  static const String currentUserFillHex = '#00E676';
  static const String currentUserStrokeHex = '#00C853';

  /// Primary green Color object
  static const Color currentUserColor = Color(0xFF00E676);

  /// Curated palette of non-green, high-contrast, modern hues for other players.
  /// Avoids hues 90° - 165° (greens) to prevent visual confusion with current user.
  static const List<Map<String, String>> _playerPalette = [
    {'fill': '#3B82F6', 'stroke': '#1D4ED8'}, // Electric Blue
    {'fill': '#8B5CF6', 'stroke': '#6D28D9'}, // Vibrant Purple
    {'fill': '#EC4899', 'stroke': '#BE185D'}, // Hot Pink
    {'fill': '#F97316', 'stroke': '#C2410C'}, // Warm Orange
    {'fill': '#06B6D4', 'stroke': '#0E7490'}, // Cyan
    {'fill': '#EAB308', 'stroke': '#A16207'}, // Amber Gold
    {'fill': '#6366F1', 'stroke': '#4338CA'}, // Indigo
    {'fill': '#D946EF', 'stroke': '#A21CAF'}, // Fuchsia
    {'fill': '#14B8A6', 'stroke': '#0F766E'}, // Deep Teal
    {'fill': '#F43F5E', 'stroke': '#BE123C'}, // Rose Coral
    {'fill': '#A855F7', 'stroke': '#7E22CE'}, // Purple Violet
    {'fill': '#0EA5E9', 'stroke': '#0369A1'}, // Sky Blue
    {'fill': '#FB923C', 'stroke': '#EA580C'}, // Tangerine
    {'fill': '#9333EA', 'stroke': '#6B21A8'}, // Amethyst
    {'fill': '#38BDF8', 'stroke': '#0284C7'}, // Bright Azure
    {'fill': '#E11D48', 'stroke': '#9F1239'}, // Crimson
  ];

  /// Computes a stable hash code from string using djb2 algorithm.
  static int _computeStableHash(String input) {
    var hash = 5381;
    for (int i = 0; i < input.length; i++) {
      hash = (((hash << 5) + hash) + input.codeUnitAt(i)) & 0xFFFFFFFF;
    }
    return hash;
  }

  /// Determines whether a given territory is owned by the current player.
  static bool isCurrentUser({
    required String ownerId,
    required String ownerName,
    String? currentUserId,
    String? currentUserName,
  }) {
    if (currentUserId != null && currentUserId.isNotEmpty && ownerId == currentUserId) {
      return true;
    }
    if (currentUserName != null &&
        currentUserName.isNotEmpty &&
        ownerName.trim().toLowerCase() == currentUserName.trim().toLowerCase()) {
      return true;
    }
    return false;
  }

  /// Returns the deterministic fill color hex string for a given owner.
  static String getFillColorHex({
    required String ownerId,
    required String ownerName,
    String? currentUserId,
    String? currentUserName,
  }) {
    if (isCurrentUser(
      ownerId: ownerId,
      ownerName: ownerName,
      currentUserId: currentUserId,
      currentUserName: currentUserName,
    )) {
      return currentUserFillHex;
    }

    final hash = _computeStableHash(ownerId.isNotEmpty ? ownerId : ownerName).abs();
    final index = hash % _playerPalette.length;
    return _playerPalette[index]['fill']!;
  }

  /// Returns the deterministic stroke/outline color hex string for a given owner.
  static String getStrokeColorHex({
    required String ownerId,
    required String ownerName,
    String? currentUserId,
    String? currentUserName,
  }) {
    if (isCurrentUser(
      ownerId: ownerId,
      ownerName: ownerName,
      currentUserId: currentUserId,
      currentUserName: currentUserName,
    )) {
      return currentUserStrokeHex;
    }

    final hash = _computeStableHash(ownerId.isNotEmpty ? ownerId : ownerName).abs();
    final index = hash % _playerPalette.length;
    return _playerPalette[index]['stroke']!;
  }

  /// Returns a Color object for UI widgets (e.g., legend or cards).
  static Color getColorForOwner({
    required String ownerId,
    required String ownerName,
    String? currentUserId,
    String? currentUserName,
  }) {
    final hex = getFillColorHex(
      ownerId: ownerId,
      ownerName: ownerName,
      currentUserId: currentUserId,
      currentUserName: currentUserName,
    );
    final clean = hex.replaceAll('#', '');
    return Color(int.parse('FF$clean', radix: 16));
  }
}
