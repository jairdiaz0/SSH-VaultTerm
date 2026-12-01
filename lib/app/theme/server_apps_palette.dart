import 'package:material_ui/material_ui.dart';

/// Meta-inspired palette for the "Servidor / Apps" panel.
///
/// It lives in a [ThemeExtension] so the panel keeps its own visual identity
/// without hardcoding colours, and it follows the app `ThemeMode` (light, dark
/// or system).
@immutable
class ServerAppsPalette extends ThemeExtension<ServerAppsPalette> {
  const ServerAppsPalette({
    required this.background,
    required this.card,
    required this.border,
    required this.textPrimary,
    required this.textSecondary,
    required this.accent,
    required this.active,
    required this.stopped,
    required this.restarting,
    required this.error,
    required this.unknown,
  });

  /// Panel background.
  final Color background;

  /// Cards and sheets.
  final Color card;

  /// Card and divider borders.
  final Color border;

  final Color textPrimary;
  final Color textSecondary;

  /// Primary action and progress accent.
  final Color accent;

  /// Running container / healthy metric.
  final Color active;

  /// Stopped container.
  final Color stopped;

  /// Restarting container / warning metric.
  final Color restarting;

  /// Error container / critical metric.
  final Color error;

  /// Unknown state.
  final Color unknown;

  static const light = ServerAppsPalette(
    background: Color(0xFFF0F2F5),
    card: Color(0xFFFFFFFF),
    border: Color(0xFFDCE1E7),
    textPrimary: Color(0xFF1C1E21),
    textSecondary: Color(0xFF65676B),
    accent: Color(0xFF0866FF),
    // Darkened from the brand green so badge text reaches AA on white.
    active: Color(0xFF14712E),
    stopped: Color(0xFF606770),
    restarting: Color(0xFF9A5B00),
    error: Color(0xFFB3261E),
    unknown: Color(0xFF606770),
  );

  static const dark = ServerAppsPalette(
    background: Color(0xFF18191A),
    card: Color(0xFF242526),
    border: Color(0xFF3A3B3C),
    textPrimary: Color(0xFFE4E6EB),
    textSecondary: Color(0xFFB0B3B8),
    accent: Color(0xFF2D88FF),
    active: Color(0xFF45BD62),
    stopped: Color(0xFF8A8D91),
    restarting: Color(0xFFF7B928),
    error: Color(0xFFFA383E),
    unknown: Color(0xFF8A8D91),
  );

  static ServerAppsPalette forBrightness(Brightness brightness) =>
      brightness == Brightness.dark ? dark : light;

  /// Reads the extension, falling back to the brightness palette when a widget
  /// is rendered outside the app theme (tests, previews).
  static ServerAppsPalette of(BuildContext context) {
    final theme = Theme.of(context);
    return theme.extension<ServerAppsPalette>() ??
        forBrightness(theme.brightness);
  }

  /// Soft background for a semantic badge.
  Color badgeBackground(Color color) => color.withValues(alpha: 0.14);

  @override
  ServerAppsPalette copyWith({
    Color? background,
    Color? card,
    Color? border,
    Color? textPrimary,
    Color? textSecondary,
    Color? accent,
    Color? active,
    Color? stopped,
    Color? restarting,
    Color? error,
    Color? unknown,
  }) => ServerAppsPalette(
    background: background ?? this.background,
    card: card ?? this.card,
    border: border ?? this.border,
    textPrimary: textPrimary ?? this.textPrimary,
    textSecondary: textSecondary ?? this.textSecondary,
    accent: accent ?? this.accent,
    active: active ?? this.active,
    stopped: stopped ?? this.stopped,
    restarting: restarting ?? this.restarting,
    error: error ?? this.error,
    unknown: unknown ?? this.unknown,
  );

  @override
  ServerAppsPalette lerp(ServerAppsPalette? other, double t) {
    if (other == null) return this;
    return ServerAppsPalette(
      background: Color.lerp(background, other.background, t)!,
      card: Color.lerp(card, other.card, t)!,
      border: Color.lerp(border, other.border, t)!,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t)!,
      textSecondary: Color.lerp(textSecondary, other.textSecondary, t)!,
      accent: Color.lerp(accent, other.accent, t)!,
      active: Color.lerp(active, other.active, t)!,
      stopped: Color.lerp(stopped, other.stopped, t)!,
      restarting: Color.lerp(restarting, other.restarting, t)!,
      error: Color.lerp(error, other.error, t)!,
      unknown: Color.lerp(unknown, other.unknown, t)!,
    );
  }
}

/// Ergonomic access for the server/apps widgets.
extension ServerAppsThemeContext on BuildContext {
  ServerAppsPalette get serverApps => ServerAppsPalette.of(this);
}
