/// Catalog of built-in bank card styles (18 popular banking/metal presets and
/// 15 illustrated artwork skins) available for any wallet and Total Capital.
class CardSkin {
  const CardSkin({
    required this.id,
    required this.nameRu,
    required this.nameEn,
    required this.accentColorArgb,
    this.assetPath,
    this.gradientColorsArgb,
    this.glowColorArgb,
    this.badgeText,
    this.isLightArtwork = false,
  });

  final String id;
  final String? assetPath;
  final List<int>? gradientColorsArgb;
  final int? glowColorArgb;
  final String? badgeText;
  final String nameRu;
  final String nameEn;
  final int accentColorArgb;
  final bool isLightArtwork;

  /// True for pure vector/gradient banking & metal templates without an image asset.
  bool get isBasicStyle => assetPath == null && gradientColorsArgb != null;

  String localizedName({required bool isEn}) => isEn ? nameEn : nameRu;
}

abstract final class CardSkinCatalog {
  /// 18 popular banking, titanium, metal, and minimal gradient card styles.
  static const List<CardSkin> basicStyles = [
    CardSkin(
      id: 'preset_tbank_black',
      nameRu: 'Т-Банк Black',
      nameEn: 'T-Bank Black',
      accentColorArgb: 0xFFFFDD2D,
      gradientColorsArgb: [0xFF18191D, 0xFF0B0C0F],
      glowColorArgb: 0xFFFFDD2D,
      badgeText: 'BLACK',
    ),
    CardSkin(
      id: 'preset_sber_prime',
      nameRu: 'Сбер Прайм',
      nameEn: 'Sber Prime',
      accentColorArgb: 0xFF21A038,
      gradientColorsArgb: [0xFF0E6B32, 0xFF073B28, 0xFF0B2536],
      glowColorArgb: 0xFF4ADE80,
      badgeText: 'PRIME',
    ),
    CardSkin(
      id: 'preset_alfa_red',
      nameRu: 'Альфа Красный',
      nameEn: 'Alfa Crimson',
      accentColorArgb: 0xFFEF3124,
      gradientColorsArgb: [0xFFD9241B, 0xFF7F1114, 0xFF1F0B0D],
      glowColorArgb: 0xFFFF6B57,
      badgeText: 'ALFA',
    ),
    CardSkin(
      id: 'preset_vtb_blue',
      nameRu: 'ВТБ Синий',
      nameEn: 'VTB Cobalt',
      accentColorArgb: 0xFF009FDF,
      gradientColorsArgb: [0xFF0B3FA8, 0xFF0A2472, 0xFF071642],
      glowColorArgb: 0xFF38BDF8,
      badgeText: 'VTB',
    ),
    CardSkin(
      id: 'preset_ozon_bank',
      nameRu: 'Ozon Банк',
      nameEn: 'Ozon Bank',
      accentColorArgb: 0xFF005BFF,
      gradientColorsArgb: [0xFF005BFF, 0xFF4C1D95, 0xFFDB2777],
      glowColorArgb: 0xFF60A5FA,
      badgeText: 'OZON',
    ),
    CardSkin(
      id: 'preset_yandex_pay',
      nameRu: 'Яндекс Пэй',
      nameEn: 'Yandex Pay',
      accentColorArgb: 0xFFFC3F1D,
      gradientColorsArgb: [0xFF1C1826, 0xFF3B1D5E, 0xFFB45309],
      glowColorArgb: 0xFFF59E0B,
      badgeText: 'PAY',
    ),
    CardSkin(
      id: 'preset_raiffeisen_gold',
      nameRu: 'Райффайзен',
      nameEn: 'Raiffeisen Gold',
      accentColorArgb: 0xFFFEE600,
      gradientColorsArgb: [0xFF2B2818, 0xFF1A1914, 0xFF0E0E0C],
      glowColorArgb: 0xFFFEE600,
      badgeText: 'GOLD',
    ),
    CardSkin(
      id: 'preset_apple_titanium',
      nameRu: 'Apple Titanium',
      nameEn: 'Apple Titanium',
      accentColorArgb: 0xFF64748B,
      gradientColorsArgb: [0xFF6E747E, 0xFF474C54, 0xFF2B2F36],
      glowColorArgb: 0xFFE2E8F0,
      badgeText: 'TITANIUM',
    ),
    CardSkin(
      id: 'preset_centurion_carbon',
      nameRu: 'Centurion Carbon',
      nameEn: 'Centurion Carbon',
      accentColorArgb: 0xFF94A3B8,
      gradientColorsArgb: [0xFF14161A, 0xFF08090B, 0xFF1D2028],
      glowColorArgb: 0xFFCBD5E1,
      badgeText: 'METAL',
    ),
    CardSkin(
      id: 'preset_gold_bullion',
      nameRu: 'Золотой слиток',
      nameEn: 'Gold Bullion',
      accentColorArgb: 0xFFD4A843,
      gradientColorsArgb: [0xFFB88928, 0xFF7D5A14, 0xFF3F2B08],
      glowColorArgb: 0xFFFDE047,
      badgeText: '24K',
    ),
    CardSkin(
      id: 'preset_rose_gold',
      nameRu: 'Розовое золото',
      nameEn: 'Rose Gold',
      accentColorArgb: 0xFFCE7B7B,
      gradientColorsArgb: [0xFF9E5858, 0xFF6B363C, 0xFF2E161B],
      glowColorArgb: 0xFFFCA5A5,
      badgeText: 'ROSE',
    ),
    CardSkin(
      id: 'preset_platinum_silver',
      nameRu: 'Платина',
      nameEn: 'Platinum Silver',
      accentColorArgb: 0xFF94A3B8,
      gradientColorsArgb: [0xFF525D6E, 0xFF343D4B, 0xFF1E242E],
      glowColorArgb: 0xFFF1F5F9,
      badgeText: 'PLATINUM',
    ),
    CardSkin(
      id: 'preset_emerald_private',
      nameRu: 'Изумруд Private',
      nameEn: 'Emerald Private',
      accentColorArgb: 0xFF10B981,
      gradientColorsArgb: [0xFF065F46, 0xFF064E3B, 0xFF022C22],
      glowColorArgb: 0xFF34D399,
      badgeText: 'PRIVATE',
    ),
    CardSkin(
      id: 'preset_royal_velvet',
      nameRu: 'Королевский фиолет',
      nameEn: 'Royal Velvet',
      accentColorArgb: 0xFF8B5CF6,
      gradientColorsArgb: [0xFF4C1D95, 0xFF2E1065, 0xFF160B36],
      glowColorArgb: 0xFFA78BFA,
      badgeText: 'ROYAL',
    ),
    CardSkin(
      id: 'preset_deep_ocean',
      nameRu: 'Глубокий океан',
      nameEn: 'Deep Ocean',
      accentColorArgb: 0xFF0EA5E9,
      gradientColorsArgb: [0xFF0369A1, 0xFF0C4A6E, 0xFF082032],
      glowColorArgb: 0xFF38BDF8,
    ),
    CardSkin(
      id: 'preset_sunset_coral',
      nameRu: 'Закат',
      nameEn: 'Sunset Coral',
      accentColorArgb: 0xFFF97316,
      gradientColorsArgb: [0xFF9A3412, 0xFF7C2D12, 0xFF3B1325],
      glowColorArgb: 0xFFFB923C,
    ),
    CardSkin(
      id: 'preset_graphite_slate',
      nameRu: 'Графит Minimal',
      nameEn: 'Minimal Slate',
      accentColorArgb: 0xFF64748B,
      gradientColorsArgb: [0xFF272B33, 0xFF191C22, 0xFF101216],
      glowColorArgb: 0xFF94A3B8,
    ),
    CardSkin(
      id: 'preset_cash_emerald',
      nameRu: 'Наличные / Купюра',
      nameEn: 'Cash Reserve',
      accentColorArgb: 0xFF15803D,
      gradientColorsArgb: [0xFF1E4620, 0xFF143318, 0xFF0A1D0E],
      glowColorArgb: 0xFF86EFAC,
      badgeText: 'CASH',
    ),
  ];

  /// 15 illustrated artwork skins (anime & cats).
  static const List<CardSkin> artSkins = [
    CardSkin(
      id: 'naruto_kurama',
      assetPath: 'assets/card_skins/skin_naruto_kurama.jpg',
      nameRu: 'Наруто Курама',
      nameEn: 'Naruto Kurama',
      accentColorArgb: 0xFFF59E0B,
    ),
    CardSkin(
      id: 'pain_dark',
      assetPath: 'assets/card_skins/skin_pain_dark.jpg',
      nameRu: 'Пейн',
      nameEn: 'Pain Dark',
      accentColorArgb: 0xFF7C3AED,
    ),
    CardSkin(
      id: 'pain_rain',
      assetPath: 'assets/card_skins/skin_pain_rain.jpg',
      nameRu: 'Пейн • Дождь',
      nameEn: 'Pain Rain',
      accentColorArgb: 0xFF334155,
    ),
    CardSkin(
      id: 'pain_six',
      assetPath: 'assets/card_skins/skin_pain_six.jpg',
      nameRu: 'Шесть Путей',
      nameEn: 'Six Paths',
      accentColorArgb: 0xFFB91C1C,
    ),
    CardSkin(
      id: 'pain_shinra',
      assetPath: 'assets/card_skins/skin_pain_shinra.jpg',
      nameRu: 'Шинра Тенсей',
      nameEn: 'Shinra Tensei',
      accentColorArgb: 0xFF9333EA,
    ),
    CardSkin(
      id: 'pain_manga',
      assetPath: 'assets/card_skins/skin_pain_manga.jpg',
      nameRu: 'Пейн • Манга',
      nameEn: 'Pain Manga',
      accentColorArgb: 0xFF475569,
      isLightArtwork: true,
    ),
    CardSkin(
      id: 'akatsuki_clouds',
      assetPath: 'assets/card_skins/skin_akatsuki_clouds.jpg',
      nameRu: 'Акацуки',
      nameEn: 'Akatsuki',
      accentColorArgb: 0xFFDC2626,
    ),
    CardSkin(
      id: 'madara_500',
      assetPath: 'assets/card_skins/skin_madara_500.jpg',
      nameRu: 'Мадара 500 €',
      nameEn: 'Madara 500 €',
      accentColorArgb: 0xFF7E22CE,
      isLightArtwork: true,
    ),
    CardSkin(
      id: 'jiraiya',
      assetPath: 'assets/card_skins/skin_jiraiya.jpg',
      nameRu: 'Джирайя',
      nameEn: 'Jiraiya',
      accentColorArgb: 0xFF15803D,
    ),
    CardSkin(
      id: 'gaara',
      assetPath: 'assets/card_skins/skin_gaara.jpg',
      nameRu: 'Гаара',
      nameEn: 'Gaara',
      accentColorArgb: 0xFFD97706,
    ),
    CardSkin(
      id: 'noface_gold',
      assetPath: 'assets/card_skins/skin_noface_gold.jpg',
      nameRu: 'Безликий',
      nameEn: 'No-Face Gold',
      accentColorArgb: 0xFFB45309,
    ),
    CardSkin(
      id: 'cat_peeking',
      assetPath: 'assets/card_skins/skin_cat_peeking.jpg',
      nameRu: 'Чёрный кот',
      nameEn: 'Peeking Cat',
      accentColorArgb: 0xFF1E293B,
    ),
    CardSkin(
      id: 'cat_monster',
      assetPath: 'assets/card_skins/skin_cat_monster.jpg',
      nameRu: 'Кот Monster',
      nameEn: 'Monster Cat',
      accentColorArgb: 0xFFDC2626,
    ),
    CardSkin(
      id: 'cat_polite',
      assetPath: 'assets/card_skins/skin_cat_polite.jpg',
      nameRu: 'Вежливый кот',
      nameEn: 'Polite Cat',
      accentColorArgb: 0xFF78716C,
      isLightArtwork: true,
    ),
    CardSkin(
      id: 'cat_empty_wallet',
      assetPath: 'assets/card_skins/skin_cat_empty_wallet.jpg',
      nameRu: 'Пустой кошелёк',
      nameEn: 'Empty Wallet',
      accentColorArgb: 0xFF64748B,
      isLightArtwork: true,
    ),
  ];

  /// Combined catalog of all built-in styles (basic + artwork).
  static const List<CardSkin> all = [
    ...basicStyles,
    ...artSkins,
  ];

  static const String customFilePrefix = 'file:';
  static const String customSkinsFolder = 'card_skins';
  static const String heroSkinKey = '__net_worth_hero__';

  static String? _documentsDirPath;

  /// Configures the app's current documents directory so portable relative skin
  /// paths (`file:card_skins/...`) and legacy absolute paths resolve reliably
  /// across iOS reinstalls and backups.
  static void setDocumentsDirPath(String? path) {
    final trimmed = path?.trim();
    _documentsDirPath = (trimmed == null || trimmed.isEmpty)
        ? null
        : _stripTrailingSlashes(trimmed);
  }

  static CardSkin? byId(String? id) {
    if (id == null || id.isEmpty || id.startsWith(customFilePrefix)) {
      return null;
    }
    for (final skin in all) {
      if (skin.id == id) return skin;
    }
    return null;
  }

  /// Resolves a persisted custom skin value into a usable local file path.
  static String? customFilePath(
    String? rawValue, {
    String? documentsDirPath,
  }) {
    if (rawValue == null || !rawValue.startsWith(customFilePrefix)) {
      return null;
    }
    final stored = rawValue.substring(customFilePrefix.length).trim();
    if (stored.isEmpty) return null;

    final docsDir = _normalizeBaseDir(documentsDirPath ?? _documentsDirPath);
    final relativeInsideSkins = _extractRelativeSkinPath(stored);
    if (relativeInsideSkins != null && docsDir != null) {
      return '$docsDir/$relativeInsideSkins';
    }
    if (!_isAbsolutePath(stored) && docsDir != null) {
      return '$docsDir/$stored';
    }
    return stored;
  }

  /// Encodes a custom skin file path for storage in settings and JSON backups.
  static String encodeCustomFilePath(String filePath) {
    final trimmed = filePath.trim();
    final relativeInsideSkins = _extractRelativeSkinPath(trimmed);
    if (relativeInsideSkins != null) {
      return '$customFilePrefix$relativeInsideSkins';
    }
    return '$customFilePrefix$trimmed';
  }

  static bool isGifPath(String? path) =>
      path != null && path.toLowerCase().endsWith('.gif');

  static String? _normalizeBaseDir(String? path) {
    final trimmed = path?.trim();
    if (trimmed == null || trimmed.isEmpty) return null;
    return _stripTrailingSlashes(trimmed);
  }

  static String _stripTrailingSlashes(String value) {
    var end = value.length;
    while (end > 1 && (value[end - 1] == '/' || value[end - 1] == r'\')) {
      end--;
    }
    return value.substring(0, end);
  }

  static bool _isAbsolutePath(String path) {
    if (path.startsWith('/') || path.startsWith(r'\')) return true;
    return path.length >= 3 &&
        path[1] == ':' &&
        (path[2] == '/' || path[2] == r'\');
  }

  static String? _extractRelativeSkinPath(String rawPath) {
    final normalized = rawPath.replaceAll(r'\', '/');
    const prefix = '$customSkinsFolder/';
    if (normalized.startsWith(prefix)) {
      final tail = normalized.substring(prefix.length);
      if (tail.isNotEmpty && !tail.contains('..')) {
        return '$customSkinsFolder/$tail';
      }
      return null;
    }
    const marker = '/$customSkinsFolder/';
    final idx = normalized.lastIndexOf(marker);
    if (idx != -1) {
      final tail = normalized.substring(idx + marker.length);
      if (tail.isNotEmpty && !tail.contains('..')) {
        return '$customSkinsFolder/$tail';
      }
    }
    return null;
  }
}
