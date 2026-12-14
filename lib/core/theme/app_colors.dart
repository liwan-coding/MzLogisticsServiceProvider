import 'package:flutter/material.dart';

/// MoveX brand tokens: burgundy + amber on cream (identity PDF).
/// Legacy `teal*` / `coral*` names alias brand colors so call sites pick up identity.
class AppColors {
  const AppColors._();

  // —— Official MoveX ——
  static const Color burgundy = Color(0xFF9D1C20);
  static const Color burgundyDeep = Color(0xFF6E1215);
  static const Color burgundyMid = Color(0xFFB52428);
  static const Color burgundySoft = Color(0xFFF6E4E5);
  static const Color brandAmber = Color(0xFFFAA634);
  static const Color brandAmberDeep = Color(0xFFD98912);
  static const Color brandAmberSoft = Color(0xFFFFF1D6);
  /// Brand paper (identity PDF). Not the app canvas.
  static const Color cream = Color(0xFFFDF8F2);
  static const Color inkGray = Color(0xFF636466);
  static const Color white = Color(0xFFFFFFFF);

  /// Charcoal body text (harmonizes with burgundy).
  static const Color ink = Color(0xFF1A1214);

  // —— Legacy primary aliases → burgundy ——
  static const Color teal = burgundy;
  static const Color teal800 = burgundyDeep;
  static const Color tealMid = burgundyMid;
  static const Color tealDeep = burgundyDeep;
  static const Color tealSoft = burgundySoft;

  // —— Legacy secondary aliases → amber ——
  static const Color coral = brandAmber;
  static const Color coralDeep = brandAmberDeep;
  static const Color coralSoft = brandAmberSoft;

  /// On amber CTAs use charcoal; on burgundy use white.
  static const Color onAccent = ink;
  static const Color onBurgundy = white;

  /// Page / scaffold canvas — cool gray so white cards lift (FleetTrack-style).
  static const Color surface = Color(0xFFF4F5F7);
  /// Alias for slightly lighter gray fills (tables, nested wells).
  static const Color surfaceSubtle = Color(0xFFF8F9FA);
  static const Color border = Color(0xFFE5E7EB);
  static const Color hoverBorder = Color(0xFFCBD5E1);
  static const Color rowHover = Color(0xFFF8FAFC);
  static const Color muted = inkGray;
  static const Color chipBg = Color(0xFFF3F4F6);

  /// Soft single card shadow — separation from gray canvas, not multi-layer glow.
  static const Color cardShadowColor = Color(0x140F172A);
  static const List<BoxShadow> cardShadow = [
    BoxShadow(
      color: cardShadowColor,
      blurRadius: 16,
      offset: Offset(0, 4),
    ),
  ];
  static const List<BoxShadow> cardHoverShadow = [
    BoxShadow(
      color: Color(0x1F0F172A),
      blurRadius: 20,
      offset: Offset(0, 6),
    ),
  ];

  /// White elevated card shell on [surface].
  static BoxDecoration cardDecoration({double radius = 14}) => BoxDecoration(
        color: white,
        borderRadius: BorderRadius.circular(radius),
        boxShadow: cardShadow,
      );

  /// Brand charcoal sidebar (burgundy-tinted, not teal Easy van).
  static const Color sidebar = Color(0xFF1A1214);
  static const Color sidebarHover = Color(0xFF2A1C1F);
  static const Color onSidebar = Color(0xFFFDF8F2);
  static const Color onSidebarMuted = Color(0xFFB0A8A4);
  static const Color sidebarActive = brandAmber;
  static const Color sidebarActiveSoft = Color(0x33FAA634);

  static const Color success = Color(0xFF15803D);
  static const Color successSoft = Color(0xFFDCFCE7);
  static const Color danger = Color(0xFFDC2626);
  static const Color dangerSoft = Color(0xFFFEE2E2);
  static const Color warning = brandAmberDeep;
  static const Color warningSoft = brandAmberSoft;
  static const Color info = Color(0xFF0284C7);
  static const Color infoSoft = Color(0xFFE0F2FE);
  static const Color accentSoft = Color(0x33FAA634);
  static const Color focusRing = Color(0x33FAA634);
  /// Card corner radius (~12–16 FleetTrack range).
  static const double radius = 14;

  /// Stadium / pill ends for text fields, dropdowns, and primary buttons.
  static const double controlRadius = 999;

  static const Color navy = sidebar;
  static const Color amber = brandAmber;
  static const Color accentFrom = brandAmber;
  static const Color accentTo = burgundy;
  static const Color navyMuted = onSidebarMuted;

  static const LinearGradient accentGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [brandAmber, burgundy],
    stops: [0.05, 0.95],
  );

  static const LinearGradient sidebarGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color(0xFF24181A), sidebar],
  );

  /// Auth / splash brand panel.
  static const LinearGradient brandPanelGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [burgundyMid, burgundy, burgundyDeep],
    stops: [0, 0.55, 1],
  );

  static const LinearGradient primaryGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [brandAmber, brandAmberDeep],
  );

  static const LinearGradient accentWashGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [brandAmberSoft, burgundySoft],
  );

  /// Monzo-style warm sunset header chrome — MoveX burgundy → amber (L→R).
  static const LinearGradient headerWarmGradient = LinearGradient(
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
    colors: [
      burgundyDeep,
      burgundy,
      burgundyMid,
      brandAmberDeep,
      brandAmber,
    ],
    stops: [0.0, 0.28, 0.52, 0.78, 1.0],
  );

  @Deprecated('Use accentWashGradient')
  static const LinearGradient pinkSoftGradient = accentWashGradient;
}
