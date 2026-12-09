import 'package:flutter/material.dart';

class AppColors {
  const AppColors._();

  // Navlo-inspired control-tower palette (MoveX branding kept in copy).
  static const Color ink = Color(0xFF14110F);
  static const Color surface = Color(0xFFF3EFE0);
  static const Color white = Color(0xFFFFFDF8);
  static const Color border = Color(0xFFDDD6C4);
  static const Color hoverBorder = Color(0xFFC9C0AB);
  static const Color rowHover = Color(0xFFEAE4D4);
  static const Color muted = Color(0xFF6B6558);
  static const Color chipBg = Color(0xFFE8E2D2);

  // Primary accent — vermillion orange
  static const Color coral = Color(0xFFD94F33);
  static const Color coralDeep = Color(0xFFB83D26);
  static const Color coralSoft = Color(0xFFF8E4DE);
  static const Color onAccent = Color(0xFFFFFDF8);
  static const Color accentSoft = Color(0x33D94F33);
  static const Color focusRing = Color(0x33D94F33);

  // Dark / charcoal (replaces former teal primary for chrome)
  static const Color teal = Color(0xFF1A1A1A);
  static const Color teal800 = Color(0xFF121212);
  static const Color tealMid = Color(0xFF2A2A2A);
  static const Color tealDeep = Color(0xFF0E0E0E);
  static const Color tealSoft = Color(0xFFEAE6DA);

  static const Color sidebar = Color(0xFF121212);
  static const Color sidebarHover = Color(0xFF1E1E1E);
  static const Color onSidebar = Color(0xFFF5F2EA);
  static const Color onSidebarMuted = Color(0xFF9A958A);

  static const Color success = Color(0xFF2F6B4F);
  static const Color successSoft = Color(0xFFE5F2EA);
  static const Color danger = Color(0xFFB42318);
  static const Color dangerSoft = Color(0xFFFEECEC);
  static const Color warning = Color(0xFFB7791F);
  static const Color warningSoft = Color(0xFFF7EFD9);
  static const Color info = Color(0xFF3D5A6C);
  static const Color infoSoft = Color(0xFFE6EEF1);

  static const double radius = 8;

  static const Color navy = teal;
  static const Color amber = coral;
  static const Color accentFrom = coralDeep;
  static const Color accentTo = coral;
  static const Color navyMuted = onSidebarMuted;

  static const LinearGradient accentGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFE86A4F), coral],
    stops: [0.05, 0.9],
  );

  static const LinearGradient sidebarGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color(0xFF181818), Color(0xFF121212), Color(0xFF0C0C0C)],
    stops: [0, 0.5, 1],
  );

  static const LinearGradient primaryGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [coralDeep, coral],
  );
}
