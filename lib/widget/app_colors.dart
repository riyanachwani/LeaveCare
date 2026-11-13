import 'package:flutter/material.dart';

/// LeaveCare's palette: a deep evergreen that grows out of the green logo,
/// a warm cream background, and apricot for anything still waiting.
class AppColors {
  AppColors._();

  // Brand greens
  static const evergreen = Color(0xFF1E5B45);
  static const evergreenDark = Color(0xFF133D2F);
  static const leaf = Color(0xFF4DB455);
  static const mint = Color(0xFFE3F2E6);

  // Surfaces and text
  static const cream = Color(0xFFFAF8F3);
  static const surface = Colors.white;
  static const ink = Color(0xFF1D2B24);
  static const muted = Color(0xFF5F6F66);
  static const line = Color(0xFFE3E7E0);

  // Status: apricot for pending, clay for rejected, leaf for accepted
  static const apricot = Color(0xFFF2994A);
  static const apricotSoft = Color(0xFFFDEBD9);
  static const apricotInk = Color(0xFF8A4B12);
  static const clay = Color(0xFFC8553D);
  static const claySoft = Color(0xFFF8E1DC);
  static const leafSoft = Color(0xFFDDF1DF);
  static const leafInk = Color(0xFF1F6B33);

  /// The hero gradient used on headers and the profile card.
  static const heroGradient = LinearGradient(
    colors: [evergreen, Color(0xFF2E7D57)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
}
