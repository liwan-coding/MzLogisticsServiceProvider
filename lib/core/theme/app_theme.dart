import 'package:flutter/material.dart';

import '../router/page_transitions.dart';
import 'app_colors.dart';

class AppTheme {
  const AppTheme._();

  static const fontFamily = 'IBM Plex Sans Arabic';

  static const _fallbacks = <String>[
    'Segoe UI',
    'Tahoma',
    'Arial',
    'sans-serif',
  ];

  static final ThemeData light = _build();

  static ThemeData _build() {
    final scheme = const ColorScheme.light(
      primary: AppColors.brandAmber,
      onPrimary: AppColors.ink,
      secondary: AppColors.burgundy,
      onSecondary: AppColors.onBurgundy,
      surface: AppColors.white,
      onSurface: AppColors.ink,
      error: AppColors.danger,
      onError: AppColors.white,
      outline: AppColors.border,
    );

    final base = ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: AppColors.surface,
      fontFamily: fontFamily,
    );

    TextStyle? withMetrics(
      TextStyle? style, {
      FontWeight? weight,
      double height = 1.45,
    }) {
      return style?.copyWith(
        fontFamily: fontFamily,
        fontFamilyFallback: _fallbacks,
        fontWeight: weight ?? style.fontWeight,
        height: height,
        letterSpacing: 0,
      );
    }

    final seeded = base.textTheme;
    final textTheme = seeded
        .apply(
          bodyColor: AppColors.ink,
          displayColor: AppColors.ink,
          fontFamily: fontFamily,
          fontFamilyFallback: _fallbacks,
        )
        .copyWith(
          headlineSmall: withMetrics(
            seeded.headlineSmall,
            weight: FontWeight.w600,
            height: 1.35,
          ),
          titleLarge: withMetrics(
            seeded.titleLarge,
            weight: FontWeight.w600,
            height: 1.35,
          ),
          titleMedium: withMetrics(
            seeded.titleMedium,
            weight: FontWeight.w600,
            height: 1.4,
          ),
          titleSmall: withMetrics(
            seeded.titleSmall,
            weight: FontWeight.w600,
            height: 1.4,
          ),
          bodyLarge: withMetrics(seeded.bodyLarge),
          bodyMedium: withMetrics(seeded.bodyMedium),
          bodySmall: withMetrics(seeded.bodySmall),
          labelLarge: withMetrics(seeded.labelLarge, height: 1.3),
          labelMedium: withMetrics(seeded.labelMedium, height: 1.3),
        );

    final radius = BorderRadius.circular(AppColors.radius);
    final controlRadius = BorderRadius.circular(AppColors.controlRadius);
    const controlShape = StadiumBorder();
    OutlineInputBorder inputBorder(Color color, {double width = 1}) =>
        OutlineInputBorder(
          borderRadius: controlRadius,
          borderSide: BorderSide(color: color, width: width),
        );

    return base.copyWith(
      textTheme: textTheme,
      pageTransitionsTheme: PageTransitionsTheme(
        builders: {
          for (final platform in TargetPlatform.values)
            platform: const SubtleFadePageTransitionsBuilder(),
        },
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: AppColors.white,
        foregroundColor: AppColors.ink,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: textTheme.titleMedium,
      ),
      cardTheme: CardThemeData(
        color: AppColors.white,
        elevation: 2,
        shadowColor: AppColors.cardShadowColor,
        surfaceTintColor: Colors.transparent,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: radius,
        ),
      ),
      dividerTheme: const DividerThemeData(color: AppColors.border, space: 1),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.white,
        hintStyle: textTheme.bodyMedium?.copyWith(color: AppColors.muted),
        labelStyle: textTheme.bodyMedium?.copyWith(color: AppColors.muted),
        floatingLabelBehavior: FloatingLabelBehavior.never,
        alignLabelWithHint: true,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 18,
          vertical: 16,
        ),
        border: inputBorder(AppColors.border),
        enabledBorder: inputBorder(AppColors.border),
        focusedBorder: inputBorder(AppColors.burgundy, width: 1.4),
        errorBorder: inputBorder(AppColors.danger),
        focusedErrorBorder: inputBorder(AppColors.danger, width: 1.4),
        disabledBorder: inputBorder(AppColors.border),
      ),
      dropdownMenuTheme: DropdownMenuThemeData(
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: AppColors.white,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 18,
            vertical: 16,
          ),
          border: inputBorder(AppColors.border),
          enabledBorder: inputBorder(AppColors.border),
          focusedBorder: inputBorder(AppColors.burgundy, width: 1.4),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.brandAmber,
          foregroundColor: AppColors.ink,
          minimumSize: const Size(48, 44),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          shape: controlShape,
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.brandAmber,
          foregroundColor: AppColors.ink,
          minimumSize: const Size(48, 44),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          shape: controlShape,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.burgundyDeep,
          side: const BorderSide(color: AppColors.border),
          minimumSize: const Size(48, 44),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
          shape: controlShape,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(foregroundColor: AppColors.burgundyDeep),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: AppColors.chipBg,
        side: const BorderSide(color: AppColors.border),
        labelStyle: textTheme.labelMedium,
        shape: const StadiumBorder(),
      ),
      dataTableTheme: DataTableThemeData(
        headingRowColor: const WidgetStatePropertyAll(AppColors.surfaceSubtle),
        dividerThickness: 1,
        headingTextStyle: textTheme.labelMedium?.copyWith(
          color: AppColors.muted,
          fontWeight: FontWeight.w600,
          letterSpacing: 0,
          fontSize: 13,
        ),
        dataTextStyle: textTheme.bodyMedium,
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: AppColors.ink,
        contentTextStyle: textTheme.bodyMedium?.copyWith(
          color: AppColors.white,
        ),
        behavior: SnackBarBehavior.floating,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: AppColors.white,
        shape: RoundedRectangleBorder(borderRadius: radius),
      ),
      tabBarTheme: const TabBarThemeData(
        labelColor: AppColors.burgundyDeep,
        unselectedLabelColor: AppColors.muted,
        indicatorColor: AppColors.brandAmber,
        dividerColor: AppColors.border,
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: AppColors.white,
        indicatorColor: AppColors.brandAmberSoft,
        surfaceTintColor: Colors.transparent,
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return IconThemeData(
            size: 22,
            color: selected ? AppColors.burgundyDeep : AppColors.muted,
          );
        }),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return TextStyle(
            fontFamily: fontFamily,
            fontFamilyFallback: _fallbacks,
            fontSize: 12,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            color: selected ? AppColors.burgundyDeep : AppColors.muted,
          );
        }),
      ),
    );
  }
}
