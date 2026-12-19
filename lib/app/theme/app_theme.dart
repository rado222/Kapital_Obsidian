import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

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
      isDark(context) ? obsidianCard : Colors.white;

  static Color secondaryGroupedSurface(BuildContext context) =>
      isDark(context) ? obsidianElevated : const Color(0xFFF2F2F7);

  static Color hairlineColor(BuildContext context) =>
      isDark(context) ? obsidianBorder : Colors.black.withValues(alpha: 0.07);

  static ThemeData light() {
    final scheme = ColorScheme.fromSeed(
      seedColor: seedColor,
      brightness: Brightness.light,
      primary: const Color(0xFF0A7E75),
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

  static ThemeData dark() {
    // Editorial Obsidian: disciplined monochrome chrome so card skins are the hero.
    final scheme = ColorScheme.fromSeed(
      seedColor: const Color(0xFF64748B),
      brightness: Brightness.dark,
      primary: const Color(0xFFF4F5F7),
      onPrimary: const Color(0xFF090A0D),
      secondary: const Color(0xFF94A3B8),
      onSecondary: const Color(0xFF090A0D),
      surface: obsidianCard,
      onSurface: const Color(0xFFF4F5F7),
      onSurfaceVariant: const Color(0xFF8A8F98),
      outlineVariant: obsidianBorder,
      error: expenseDark,
    );
    return _buildTheme(
      scheme: scheme,
      scaffoldBg: obsidianBg,
      cardColor: obsidianCard,
      hairline: obsidianBorder,
      inputFill: obsidianElevated,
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
