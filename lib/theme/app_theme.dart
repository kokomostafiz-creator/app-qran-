import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

/// Shared palette for the Royal Quran interface.
class AppColors {
  AppColors._();

  // Dark surfaces are deliberately neutral so AMOLED mode is truly black.
  static const bgDark = Color(0xFF000000);
  static const cardDark = Color(0xFF17151B);
  static const greenMid = Color(0xFF101014);
  static const gold = Color(0xFFD8B76A);
  static const goldLight = Color(0xFFE8D6A5);
  static const coral = Color(0xFFE94560);
  static const emeraldAccent = Color(0xFF10B981);
  static const violetAccent = Color(0xFF8B5CF6);
  static const cyanAccent = Color(0xFF06B6D4);
  static const amberAccent = Color(0xFFF59E0B);

  static const List<Color> accentPresets = [
    gold,
    coral,
    emeraldAccent,
    violetAccent,
    cyanAccent,
    amberAccent,
  ];

  static const paper = Color(0xFFFDFBF7);
  static const ivory = Color(0xFFF7F1E8);
  static const textLight = Color(0xFFF4F0E7);
  static const textMuted = Color(0xFFB7B1A7);
  static const textDark = Color(0xFF211F1B);
  static const green = cardDark;
  static const greenDeep = bgDark;
  static const cream = ivory;

  static Color surface(BuildContext context) =>
      Theme.of(context).colorScheme.surface;
  static Color background(BuildContext context) =>
      Theme.of(context).scaffoldBackgroundColor;
  static Color foreground(BuildContext context) =>
      Theme.of(context).colorScheme.onSurface;
  static Color muted(BuildContext context) =>
      Theme.of(context).colorScheme.onSurfaceVariant;
}

ThemeData appTheme({
  required bool dark,
  bool amoled = false,
  Color accent = AppColors.gold,
}) {
  final background = dark ? Colors.black : AppColors.ivory;
  final surface = dark
      ? (amoled ? Colors.black : const Color(0xFF17171B))
      : AppColors.paper;
  final foreground = dark ? AppColors.textLight : AppColors.textDark;
  final muted = dark ? const Color(0xFFB7B1A7) : const Color(0xFF756F66);
  final scheme = ColorScheme.fromSeed(
    seedColor: accent,
    brightness: dark ? Brightness.dark : Brightness.light,
    primary: accent,
    onPrimary: dark ? const Color(0xFF17130B) : Colors.white,
    secondary: dark ? const Color(0xFFB8A0D8) : const Color(0xFF71538E),
    onSecondary: dark ? Colors.black : Colors.white,
    surface: surface,
    onSurface: foreground,
    onSurfaceVariant: muted,
    error: const Color(0xFFCF6679),
  );

  final base = ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    brightness: dark ? Brightness.dark : Brightness.light,
    scaffoldBackgroundColor: background,
    canvasColor: background,
    fontFamily: 'IBMPlexArabic',
    pageTransitionsTheme: const PageTransitionsTheme(builders: {
      TargetPlatform.android: FadeUpwardsPageTransitionsBuilder(),
      TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
    }),
  );

  return base.copyWith(
    textTheme:
        base.textTheme.apply(bodyColor: foreground, displayColor: foreground),
    iconTheme: IconThemeData(color: muted, size: 22),
    iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(
            foregroundColor: foreground,
            iconSize: 22,
            padding: const EdgeInsets.all(10),
            minimumSize: const Size(44, 44))),
    primaryIconTheme: IconThemeData(color: accent, size: 23),
    appBarTheme: AppBarTheme(
      backgroundColor: background,
      foregroundColor: foreground,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      centerTitle: true,
      iconTheme: IconThemeData(color: foreground, size: 22),
      actionsIconTheme: IconThemeData(color: foreground, size: 22),
      titleTextStyle: TextStyle(
          fontFamily: 'Amiri',
          fontWeight: FontWeight.bold,
          fontSize: 22,
          color: foreground),
    ),
    cardTheme: CardThemeData(
      color: surface,
      elevation: 0,
      margin: const EdgeInsets.symmetric(vertical: 4),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(
            color: accent.withValues(alpha: dark ? .28 : .38)),
      ),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
      backgroundColor: dark ? surface : AppColors.bgDark,
      foregroundColor: dark ? foreground : AppColors.textLight,
      minimumSize: const Size(48, 44),
      shape: const StadiumBorder(),
    )),
    textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
      foregroundColor: scheme.primary,
      minimumSize: const Size(44, 44),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    )),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: dark ? const Color(0xFF101014) : Colors.white,
      indicatorColor: accent.withValues(alpha: .20),
      height: 72,
      iconTheme: WidgetStateProperty.resolveWith((states) => IconThemeData(
            color:
                states.contains(WidgetState.selected) ? accent : muted,
            size: 23,
          )),
      labelTextStyle:
          WidgetStatePropertyAll(TextStyle(fontSize: 12, color: foreground)),
    ),
    bottomAppBarTheme:
        BottomAppBarThemeData(color: dark ? Colors.black : AppColors.bgDark),
    listTileTheme:
        ListTileThemeData(iconColor: accent, textColor: foreground),
    dividerColor: accent.withValues(alpha: dark ? .18 : .22),
    dialogTheme: DialogThemeData(
        backgroundColor: surface, surfaceTintColor: Colors.transparent),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: surface,
      surfaceTintColor: Colors.transparent,
      modalBackgroundColor: surface,
      showDragHandle: true,
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: dark ? const Color(0xFF242229) : const Color(0xFF30263A),
      contentTextStyle: const TextStyle(color: AppColors.textLight),
      behavior: SnackBarBehavior.floating,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: dark ? const Color(0xFF1B1A20) : Colors.white,
      border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
    ),
    filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
      backgroundColor: AppColors.gold,
      foregroundColor: dark ? const Color(0xFF17130B) : Colors.white,
      shape: const StadiumBorder(),
    )),
    outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
      foregroundColor: scheme.primary,
      side: BorderSide(color: scheme.primary.withValues(alpha: .55)),
      shape: const StadiumBorder(),
    )),
    sliderTheme: SliderThemeData(
        activeTrackColor: AppColors.gold,
        thumbColor: AppColors.gold,
        inactiveTrackColor: muted.withValues(alpha: .25)),
    switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith(
            (s) => s.contains(WidgetState.selected) ? AppColors.gold : muted),
        trackColor: WidgetStateProperty.resolveWith((s) =>
            s.contains(WidgetState.selected)
                ? AppColors.gold.withValues(alpha: .35)
                : muted.withValues(alpha: .18))),
  );
}
