import 'package:flutter/material.dart';

/// Kargolink-inspired light SaaS tokens: gray canvas, teal primary, slate-blue accent.
class AppColors {
  const AppColors._();

  static const Color ink = Color(0xFF0F172A);
  static const Color teal = Color(0xFF0D9488);
  static const Color teal800 = Color(0xFF0F766E);
  static const Color tealMid = Color(0xFF14B8A6);
  static const Color tealDeep = Color(0xFF115E59);
  static const Color tealSoft = Color(0xFFCCFBF1);

  /// Cool slate-blue / indigo secondary (pairs with teal; not pink/amber).
  static const Color coral = Color(0xFF3B82F6);
  static const Color coralDeep = Color(0xFF1D4ED8);
  static const Color coralSoft = Color(0xFFDBEAFE);
  static const Color onAccent = Color(0xFFFFFFFF);

  static const Color surface = Color(0xFFF3F4F6);
  static const Color border = Color(0xFFE5E7EB);
  static const Color hoverBorder = Color(0xFFCBD5E1);
  static const Color rowHover = Color(0xFFF0FDFA);
  static const Color muted = Color(0xFF64748B);
  static const Color white = Color(0xFFFFFFFF);

  /// Easy Van–style dark navy sidebar.
  static const Color sidebar = Color(0xFF0B1C2C);
  static const Color sidebarHover = Color(0xFF132636);
  static const Color onSidebar = Color(0xFFF8FAFC);
  static const Color onSidebarMuted = Color(0xFF94A3B8);
  static const Color sidebarActive = teal;
  static const Color sidebarActiveSoft = Color(0x332DD4BF);

  static const Color success = Color(0xFF15803D);
  static const Color successSoft = Color(0xFFDCFCE7);
  static const Color danger = Color(0xFFDC2626);
  static const Color dangerSoft = Color(0xFFFEE2E2);
  static const Color warning = Color(0xFFD97706);
  static const Color warningSoft = Color(0xFFFEF3C7);
  static const Color info = Color(0xFF0284C7);
  static const Color infoSoft = Color(0xFFE0F2FE);
  static const Color chipBg = Color(0xFFF1F5F9);
  static const Color accentSoft = Color(0x333B82F6);
  static const Color focusRing = Color(0x330D9488);
  static const double radius = 16;

  /// Stadium / pill ends for text fields, dropdowns, and primary buttons.
  static const double controlRadius = 999;

  static const Color navy = sidebar;
  static const Color amber = coral;
  static const Color accentFrom = tealMid;
  static const Color accentTo = teal;
  static const Color navyMuted = onSidebarMuted;

  static const LinearGradient accentGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF2DD4BF), teal],
    stops: [0.05, 0.9],
  );

  static const LinearGradient sidebarGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color(0xFF102536), sidebar],
  );

  /// Auth / splash brand panel (kept teal).
  static const LinearGradient brandPanelGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF14B8A6), teal800, tealDeep],
    stops: [0, 0.55, 1],
  );

  static const LinearGradient primaryGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [tealMid, teal],
  );

  static const LinearGradient accentWashGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFBFDBFE), coralSoft],
  );

  @Deprecated('Use accentWashGradient')
  static const LinearGradient pinkSoftGradient = accentWashGradient;
}
