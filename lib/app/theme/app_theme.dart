import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Selectable visual palette presets (affecting both Dark and Light modes).
enum AppThemePreset {
  obsidian(
    key: 'obsidian',
    nameRu: 'Obsidian',
    nameEn: 'Obsidian',
    previewArgb: 0xFF0A7E75,
    darkBgArgb: 0xFF090A0D,
    darkCardArgb: 0xFF121419,
    darkElevatedArgb: 0xFF1A1D24,
    darkBorderArgb: 0xFF22252C,
    darkPrimaryArgb: 0xFFF4F5F7,
    darkOnPrimaryArgb: 0xFF090A0D,
    lightPrimaryArgb: 0xFF0A7E75,
  ),
  amoled(
    key: 'amoled',
    nameRu: 'AMOLED Чёрный',
    nameEn: 'AMOLED Black',
    previewArgb: 0xFF000000,
    darkBgArgb: 0xFF000000,
    darkCardArgb: 0xFF0A0B0E,
    darkElevatedArgb: 0xFF13151B,
    darkBorderArgb: 0xFF1D2028,
    darkPrimaryArgb: 0xFFFFFFFF,
    darkOnPrimaryArgb: 0xFF000000,
    lightPrimaryArgb: 0xFF111827,
  ),
  midnight(
    key: 'midnight',
    nameRu: 'Индиго',
    nameEn: 'Midnight',
    previewArgb: 0xFF2563EB,
    darkBgArgb: 0xFF070A12,
    darkCardArgb: 0xFF0F1524,
    darkElevatedArgb: 0xFF172033,
    darkBorderArgb: 0xFF22304B,
    darkPrimaryArgb: 0xFF60A5FA,
    darkOnPrimaryArgb: 0xFF061024,
    lightPrimaryArgb: 0xFF1D4ED8,
  ),
  gold(
    key: 'gold',
    nameRu: 'Золото',
    nameEn: 'Carbon Gold',
    previewArgb: 0xFFD4A843,
    darkBgArgb: 0xFF0B0A08,
    darkCardArgb: 0xFF15130F,
    darkElevatedArgb: 0xFF1F1C15,
    darkBorderArgb: 0xFF2D281E,
    darkPrimaryArgb: 0xFFE5BD5B,
    darkOnPrimaryArgb: 0xFF181204,
    lightPrimaryArgb: 0xFFB45309,
  ),
  emerald(
    key: 'emerald',
    nameRu: 'Изумруд',
    nameEn: 'Emerald',
    previewArgb: 0xFF10B981,
    darkBgArgb: 0xFF060D0B,
    darkCardArgb: 0xFF0E1814,
    darkElevatedArgb: 0xFF16241E,
    darkBorderArgb: 0xFF21362D,
    darkPrimaryArgb: 0xFF34D399,
    darkOnPrimaryArgb: 0xFF041A12,
    lightPrimaryArgb: 0xFF047857,
  ),
  violet(
    key: 'violet',
    nameRu: 'Аметист',
    nameEn: 'Royal Violet',
    previewArgb: 0xFF8B5CF6,
    darkBgArgb: 0xFF0A0812,
    darkCardArgb: 0xFF141122,
    darkElevatedArgb: 0xFF1E1932,
    darkBorderArgb: 0xFF2D264A,
    darkPrimaryArgb: 0xFFA78BFA,
    darkOnPrimaryArgb: 0xFF120729,
    lightPrimaryArgb: 0xFF6D28D9,
  );

  const AppThemePreset({
    required this.key,
    required this.nameRu,
    required this.nameEn,
    required this.previewArgb,
    required this.darkBgArgb,
    required this.darkCardArgb,
    required this.darkElevatedArgb,
    required this.darkBorderArgb,
    required this.darkPrimaryArgb,
    required this.darkOnPrimaryArgb,
    required this.lightPrimaryArgb,
  });

  final String key;
  final String nameRu;
  final String nameEn;
  final int previewArgb;
  final int darkBgArgb;
  final int darkCardArgb;
  final int darkElevatedArgb;
  final int darkBorderArgb;
  final int darkPrimaryArgb;
  final int darkOnPrimaryArgb;
  final int lightPrimaryArgb;

  String localizedName({required bool isEn}) => isEn ? nameEn : nameRu;

  static AppThemePreset fromKey(String? key) {
    for (final preset in values) {
      if (preset.key == key) return preset;
    }
    return AppThemePreset.obsidian;
  }
}

abstract final class AppTheme {
  // Editorial Obsidian & Swiss Minimal finance palette
  static const Color seedColor = Color(0xFF0A7E75);
  static const Color obsidianBg = Color(0xFF090A0D);
  static const Color obsidianCard = Color(0xFF121419);
  static const Color obsidianElevated = Color(0xFF1A1D24);
  static const Color obsidianBorder = Color(0xFF22252C);
  static const Color appleBlueLight = Color(0xFF007AFF);
  static const Color appleBlueDark = Color(0xFF0A84FF);
  static const Color incomeLight = Color(0xFF16A34A);
  static const Color incomeDark = Color(0xFF22C55E);
  static const Color expenseLight = Color(0xFFE11D48);
  static const Color expenseDark = Color(0xFFF43F5E);
  static const Color transferLight = Color(0xFF007AFF);
  static const Color transferDark = Color(0xFF94A3B8);
  static const Color warningLight = Color(0xFFD97706);
  static const Color warningDark = Color(0xFFF59E0B);

  static const ScrollPhysics scrollPhysics = BouncingScrollPhysics(
    parent: AlwaysScrollableScrollPhysics(),
  );

  static const List<FontFeature> tabularFigures = [
    FontFeature.tabularFigures(),
  ];

  static bool isDark(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark;

  static Color incomeColor(BuildContext context) =>
      isDark(context) ? incomeDark : incomeLight;

  static Color expenseColor(BuildContext context) =>
      isDark(context) ? expenseDark : expenseLight;

  static Color transferColor(BuildContext context) =>
      isDark(context) ? transferDark : transferLight;

  static Color warningColor(BuildContext context) =>
      isDark(context) ? warningDark : warningLight;

  static Color groupedSurface(BuildContext context) =>
      isDark(context)
          ? Theme.of(context).colorScheme.surface
          : Colors.white;

  static Color secondaryGroupedSurface(BuildContext context) =>
      isDark(context)
          ? Theme.of(context).colorScheme.surfaceContainerHigh
          : const Color(0xFFF2F2F7);

  static Color hairlineColor(BuildContext context) =>
      isDark(context)
          ? Theme.of(context).colorScheme.outlineVariant
          : Colors.black.withValues(alpha: 0.07);

  static ThemeData light([AppThemePreset preset = AppThemePreset.obsidian]) {
    final lightPrimary = Color(preset.lightPrimaryArgb);
    final scheme = ColorScheme.fromSeed(
      seedColor: lightPrimary,
      brightness: Brightness.light,
      primary: lightPrimary,
      secondary: appleBlueLight,
    );
    return _buildTheme(
      scheme: scheme,
      scaffoldBg: const Color(0xFFF2F2F7),
      cardColor: Colors.white,
      hairline: Colors.black.withValues(alpha: 0.06),
      inputFill: const Color(0xFFEFEFF4),
    );
  }

  static ThemeData dark([AppThemePreset preset = AppThemePreset.obsidian]) {
    final bg = Color(preset.darkBgArgb);
    final card = Color(preset.darkCardArgb);
    final elevated = Color(preset.darkElevatedArgb);
    final border = Color(preset.darkBorderArgb);
    final primary = Color(preset.darkPrimaryArgb);
    final onPrimary = Color(preset.darkOnPrimaryArgb);

    final scheme = ColorScheme.fromSeed(
      seedColor: primary,
      brightness: Brightness.dark,
      primary: primary,
      onPrimary: onPrimary,
      secondary: const Color(0xFF94A3B8),
      onSecondary: bg,
      surface: card,
      surfaceContainerHigh: elevated,
      onSurface: const Color(0xFFF4F5F7),
      onSurfaceVariant: const Color(0xFF8A8F98),
      outlineVariant: border,
      error: expenseDark,
    );
    return _buildTheme(
      scheme: scheme,
      scaffoldBg: bg,
      cardColor: card,
      hairline: border,
      inputFill: elevated,
    );
  }

  static ThemeData _buildTheme({
    required ColorScheme scheme,
    required Color scaffoldBg,
    required Color cardColor,
    required Color hairline,
    required Color inputFill,
  }) {
    final buttonShape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(12),
    );
    final isDark = scheme.brightness == Brightness.dark;
    final iosGreen = isDark ? incomeDark : const Color(0xFF34C759);

    return ThemeData(
      useMaterial3: true,
      platform: TargetPlatform.iOS,
      colorScheme: scheme,
      scaffoldBackgroundColor: scaffoldBg,
      dividerColor: hairline,
      splashFactory: NoSplash.splashFactory,
      splashColor: Colors.transparent,
      highlightColor: isDark
          ? Colors.white.withValues(alpha: 0.06)
          : Colors.black.withValues(alpha: 0.04),
      visualDensity: VisualDensity.compact,
      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
      cardTheme: CardThemeData(
        elevation: isDark ? 0 : 1,
        shadowColor: Colors.black.withValues(alpha: isDark ? 0.0 : 0.045),
        margin: EdgeInsets.zero,
        color: cardColor,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(color: hairline, width: isDark ? 1.0 : 0.55),
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: cardColor,
        surfaceTintColor: Colors.transparent,
        dragHandleColor: isDark
            ? Colors.white.withValues(alpha: 0.24)
            : Colors.black.withValues(alpha: 0.18),
        dragHandleSize: const Size(38, 4),
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: cardColor,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      ),
      appBarTheme: AppBarTheme(
        centerTitle: false,
        toolbarHeight: 48,
        titleSpacing: 16,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        backgroundColor: scaffoldBg.withValues(alpha: 0.94),
        systemOverlayStyle: scheme.brightness == Brightness.dark
            ? SystemUiOverlayStyle.light
            : SystemUiOverlayStyle.dark,
      ),
      navigationBarTheme: NavigationBarThemeData(
        height: 56,
        elevation: 0,
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        indicatorColor: scheme.primary.withValues(alpha: isDark ? 0.18 : 0.12),
        indicatorShape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return IconThemeData(
            size: 20,
            color: selected ? scheme.primary : scheme.onSurfaceVariant,
          );
        }),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return TextStyle(
            fontSize: 10.5,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            color: selected ? scheme.primary : scheme.onSurfaceVariant,
          );
        }),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.all(Colors.white),
        trackColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return iosGreen;
          return isDark
              ? Colors.white.withValues(alpha: 0.18)
              : Colors.black.withValues(alpha: 0.14);
        }),
        trackOutlineColor: WidgetStateProperty.all(Colors.transparent),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(0, 38),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          shape: buttonShape,
          visualDensity: VisualDensity.compact,
          textStyle: const TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(0, 36),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          shape: buttonShape,
          side: BorderSide(color: hairline, width: 0.9),
          visualDensity: VisualDensity.compact,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          minimumSize: const Size(0, 32),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          shape: buttonShape,
          visualDensity: VisualDensity.compact,
          textStyle: const TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      chipTheme: ChipThemeData(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 2),
        labelPadding: const EdgeInsets.symmetric(horizontal: 4),
        side: BorderSide(color: hairline, width: 0.6),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
      listTileTheme: const ListTileThemeData(
        dense: true,
        visualDensity: VisualDensity.compact,
        horizontalTitleGap: 11,
        minVerticalPadding: 4,
      ),
      dividerTheme: DividerThemeData(color: hairline, thickness: 0.6, space: 1),
      inputDecorationTheme: InputDecorationTheme(
        isDense: true,
        filled: true,
        fillColor: inputFill,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 12,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: hairline, width: 0.6),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: scheme.primary, width: 1.5),
        ),
      ),
    );
  }
}

abstract final class AppIcons {
  static const Map<String, IconData> _icons = {
    'card': Icons.credit_card_rounded,
    'cash': Icons.payments_rounded,
    'savings': Icons.savings_rounded,
    'investment': Icons.trending_up_rounded,
    'credit': Icons.account_balance_rounded,
    'groceries': Icons.shopping_basket_rounded,
    'dining': Icons.restaurant_rounded,
    'transport': Icons.directions_car_rounded,
    'home': Icons.home_work_rounded,
    'shopping': Icons.shopping_bag_rounded,
    'health': Icons.favorite_rounded,
    'subscriptions': Icons.autorenew_rounded,
    'leisure': Icons.movie_filter_rounded,
    'salary': Icons.account_balance_wallet_rounded,
    'business': Icons.work_rounded,
    'investments': Icons.candlestick_chart_rounded,
    'gift': Icons.card_giftcard_rounded,
    'more': Icons.category_rounded,
  };

  static const List<(String, IconData)> accountIconOptions = [
    ('card', Icons.credit_card_rounded),
    ('cash', Icons.payments_rounded),
    ('savings', Icons.savings_rounded),
    ('investment', Icons.trending_up_rounded),
    ('credit', Icons.account_balance_rounded),
  ];

  static const List<int> paletteColors = [
    0xFF1D4ED8,
    0xFF0A7E75,
    0xFF16A34A,
    0xFFD97706,
    0xFFE11D48,
    0xFF7C3AED,
    0xFF0284C7,
    0xFF334155,
  ];

  static IconData byKey(String key) =>
      _icons[key] ?? Icons.account_balance_wallet_rounded;
}

/// Applies iPhone-like bouncing scroll physics without Android Material overscroll glow
/// across every list, bottom sheet, and picker on all platforms.
class AppScrollBehavior extends MaterialScrollBehavior {
  const AppScrollBehavior();

  @override
  ScrollPhysics getScrollPhysics(BuildContext context) =>
      AppTheme.scrollPhysics;

  @override
  Widget buildOverscrollIndicator(
    BuildContext context,
    Widget child,
    ScrollableDetails details,
  ) =>
      child;
}
