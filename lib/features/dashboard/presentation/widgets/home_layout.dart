import 'package:flutter/material.dart';

/// Home/Dashboard responsive bands (content-area width).
/// Mobile &lt;768 stays on the existing bleed layout.
enum HomeBand { mobile, tablet, desktop }

abstract final class HomeLayout {
  static const double mobileMax = 768;
  static const double desktopMin = 1200;
  static const double contentMax = 1440;
  static const double sidePadDesktop = 32;
  static const double sidePadTablet = 24;
  static const double gap = 24;
  static const double heroCountDesktop = 80;
  static const double walletCountDesktop = 48;
  static const double walletCardHeight = 120;
  static const double truckDesktop = 220;
  static const double heroBannerHeight = 200;
  static const double routeMax = 360;
  static const double stepperMax = 520;
  static const double baseType = 15.5;
  static const double titleType = 17;
  static const double sectionType = 20;

  static HomeBand bandFor(double width) {
    if (width < mobileMax) return HomeBand.mobile;
    if (width < desktopMin) return HomeBand.tablet;
    return HomeBand.desktop;
  }

  static HomeBand of(BuildContext context) =>
      bandFor(MediaQuery.sizeOf(context).width);

  static bool isMobile(double width) => width < mobileMax;
  static bool isDesktop(double width) => width >= desktopMin;
}
