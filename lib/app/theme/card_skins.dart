/// Catalog of built-in bank card artwork skins available for any wallet/account.
class CardSkin {
  const CardSkin({
    required this.id,
    required this.assetPath,
    required this.nameRu,
    required this.nameEn,
    required this.accentColorArgb,
    this.isLightArtwork = false,
  });

  final String id;
  final String assetPath;
  final String nameRu;
  final String nameEn;
  final int accentColorArgb;
  final bool isLightArtwork;

  String localizedName({required bool isEn}) => isEn ? nameEn : nameRu;
}

abstract final class CardSkinCatalog {
  static const List<CardSkin> all = [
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

  static const String customFilePrefix = 'file:';
  static const String heroSkinKey = '__net_worth_hero__';

  static CardSkin? byId(String? id) {
    if (id == null || id.isEmpty || id.startsWith(customFilePrefix)) {
      return null;
    }
    for (final skin in all) {
      if (skin.id == id) return skin;
    }
    return null;
  }

  static String? customFilePath(String? rawValue) {
    if (rawValue == null || !rawValue.startsWith(customFilePrefix)) {
      return null;
    }
    final path = rawValue.substring(customFilePrefix.length).trim();
    return path.isEmpty ? null : path;
  }

  static String encodeCustomFilePath(String filePath) =>
      '$customFilePrefix$filePath';

  static bool isGifPath(String? path) =>
      path != null && path.toLowerCase().endsWith('.gif');
}
