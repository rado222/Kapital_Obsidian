import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:kapital/app/di/providers.dart';
import 'package:kapital/app/theme/app_theme.dart';
import 'package:kapital/app/theme/card_skins.dart';
import 'package:kapital/core/money/currency.dart';
import 'package:kapital/domain/models/analytics_summary.dart';
import 'package:kapital/l10n/l10n_helpers.dart';
import 'package:kapital/ui/features/dashboard/widgets/dashboard_cards.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// Opens a live-preview bottom sheet for choosing a skin (15 built-in designs
/// or a custom PNG/JPG/animated GIF from the gallery) for the Total Capital card.
Future<void> showHeroSkinPickerSheet(
  BuildContext context, {
  required Currency baseCurrency,
  required AnalyticsSummary summary,
  required bool privacyHidden,
  String? currentSkinId,
}) {
  return showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (_) => _HeroSkinPickerSheet(
      baseCurrency: baseCurrency,
      summary: summary,
      privacyHidden: privacyHidden,
      currentSkinId: currentSkinId,
    ),
  );
}

class _HeroSkinPickerSheet extends ConsumerStatefulWidget {
  const _HeroSkinPickerSheet({
    required this.baseCurrency,
    required this.summary,
    required this.privacyHidden,
    this.currentSkinId,
  });

  final Currency baseCurrency;
  final AnalyticsSummary summary;
  final bool privacyHidden;
  final String? currentSkinId;

  @override
  ConsumerState<_HeroSkinPickerSheet> createState() =>
      _HeroSkinPickerSheetState();
}

class _HeroSkinPickerSheetState extends ConsumerState<_HeroSkinPickerSheet> {
  String? _selectedSkinId;
  String? _errorText;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _selectedSkinId = widget.currentSkinId;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = AppTheme.isDark(context);
    final activeSkin = CardSkinCatalog.byId(_selectedSkinId);
    final customPath = CardSkinCatalog.customFilePath(_selectedSkinId);
    final selectedName = activeSkin?.localizedName(isEn: context.isEn) ??
        (customPath != null
            ? (CardSkinCatalog.isGifPath(customPath)
                ? context.tr('Свой GIF', 'Custom GIF')
                : context.tr('Своё фото', 'Custom Photo'))
            : context.tr('Стандартный', 'Default'));

    return DraggableScrollableSheet(
      initialChildSize: 0.84,
      minChildSize: 0.55,
      maxChildSize: 0.94,
      expand: false,
      builder: (context, scrollController) {
        return Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 0, 18, 10),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          context.tr(
                            'Скин общего капитала',
                            'Total Capital Skin',
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Text(
                          selectedName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: theme.colorScheme.primary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  FilledButton.icon(
                    onPressed: _saving ? null : _applySkin,
                    icon: const Icon(Icons.check_rounded, size: 17),
                    label: Text(context.tr('Применить', 'Apply')),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                controller: scrollController,
                physics: AppTheme.scrollPhysics,
                padding: const EdgeInsets.fromLTRB(18, 2, 18, 28),
                children: [
                  IgnorePointer(
                    child: NetWorthHeroCard(
                      baseCurrency: widget.baseCurrency,
                      summary: widget.summary,
                      privacyHidden: widget.privacyHidden,
                      skin: activeSkin,
                      customSkinPath: customPath,
                      onTogglePrivacy: () {},
                    ),
                  ),
                  if (_errorText != null) ...[
                    const SizedBox(height: 8),
                    Text(
                      _errorText!,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.error,
                      ),
                    ),
                  ],
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: _HeroActionTile(
                          icon: Icons.layers_clear_rounded,
                          title: context.tr('Стандартный', 'Default'),
                          subtitle: isDark
                              ? context.tr('Матовый карбон', 'Matte obsidian')
                              : context.tr('Классический', 'Classic'),
                          selected: _selectedSkinId == null,
                          onTap: () {
                            HapticFeedback.selectionClick();
                            setState(() {
                              _selectedSkinId = null;
                              _errorText = null;
                            });
                          },
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _HeroActionTile(
                          icon: Icons.add_photo_alternate_rounded,
                          title: context.tr('Из галереи', 'Gallery'),
                          subtitle: 'PNG / JPG / GIF',
                          selected: customPath != null,
                          onTap: _pickCustomFromGallery,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Text(
                    context.tr(
                      'Популярные базовые стили (${CardSkinCatalog.basicStyles.length})',
                      'Popular Banking & Metal (${CardSkinCatalog.basicStyles.length})',
                    ),
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 8),
                  GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: CardSkinCatalog.basicStyles.length,
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 3,
                      crossAxisSpacing: 8,
                      mainAxisSpacing: 8,
                      childAspectRatio: 1.25,
                    ),
                    itemBuilder: (context, index) {
                      final skin = CardSkinCatalog.basicStyles[index];
                      final isSelected = _selectedSkinId == skin.id;
                      return _HeroSkinGridTile(
                        skin: skin,
                        selected: isSelected,
                        onTap: () {
                          HapticFeedback.selectionClick();
                          setState(() {
                            _selectedSkinId = skin.id;
                            _errorText = null;
                          });
                        },
                      );
                    },
                  ),
                  const SizedBox(height: 16),
                  Text(
                    context.tr(
                      'Арт-коллекция (${CardSkinCatalog.artSkins.length})',
                      'Art Collection (${CardSkinCatalog.artSkins.length})',
                    ),
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 8),
                  GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: CardSkinCatalog.artSkins.length,
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 3,
                      crossAxisSpacing: 8,
                      mainAxisSpacing: 8,
                      childAspectRatio: 1.25,
                    ),
                    itemBuilder: (context, index) {
                      final skin = CardSkinCatalog.artSkins[index];
                      final isSelected = _selectedSkinId == skin.id;
                      return _HeroSkinGridTile(
                        skin: skin,
                        selected: isSelected,
                        onTap: () {
                          HapticFeedback.selectionClick();
                          setState(() {
                            _selectedSkinId = skin.id;
                            _errorText = null;
                          });
                        },
                      );
                    },
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  Future<void> _pickCustomFromGallery() async {
    try {
      final picker = ImagePicker();
      final picked = await picker.pickImage(source: ImageSource.gallery);
      if (picked == null) return;

      final docsDir = await getApplicationDocumentsDirectory();
      CardSkinCatalog.setDocumentsDirPath(docsDir.path);
      final skinsDir = Directory(
        p.join(docsDir.path, CardSkinCatalog.customSkinsFolder),
      );
      if (!skinsDir.existsSync()) {
        await skinsDir.create(recursive: true);
      }
      final ext = p.extension(picked.path).toLowerCase();
      final safeExt = ext.isEmpty ? '.jpg' : ext;
      final destPath = p.join(
        skinsDir.path,
        'hero_${DateTime.now().millisecondsSinceEpoch}$safeExt',
      );
      await File(picked.path).copy(destPath);

      if (!mounted) return;
      unawaited(HapticFeedback.lightImpact());
      setState(() {
        _selectedSkinId = CardSkinCatalog.encodeCustomFilePath(destPath);
        _errorText = null;
      });
    } catch (_) {
      if (!mounted) return;
      setState(
        () => _errorText = context.tr(
          'Не удалось загрузить картинку из галереи.',
          'Could not load image from gallery.',
        ),
      );
    }
  }

  Future<void> _applySkin() async {
    setState(() => _saving = true);
    try {
      await ref
          .read(ledgerRepositoryProvider)
          .setAccountSkin(CardSkinCatalog.heroSkinKey, _selectedSkinId);
      unawaited(HapticFeedback.mediumImpact());
      if (mounted) Navigator.of(context).pop();
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }
}

class _HeroActionTile extends StatelessWidget {
  const _HeroActionTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Material(
      color: selected
          ? theme.colorScheme.primary.withValues(alpha: 0.12)
          : AppTheme.secondaryGroupedSurface(context),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(
          color: selected
              ? theme.colorScheme.primary
              : AppTheme.hairlineColor(context),
          width: selected ? 1.5 : 0.7,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
          child: Row(
            children: [
              Icon(
                icon,
                size: 19,
                color: selected
                    ? theme.colorScheme.primary
                    : theme.colorScheme.onSurfaceVariant,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.labelMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.labelSmall?.copyWith(
                        fontSize: 10,
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _HeroSkinGridTile extends StatelessWidget {
  const _HeroSkinGridTile({
    required this.skin,
    required this.selected,
    required this.onTap,
  });

  final CardSkin skin;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected
                ? theme.colorScheme.primary
                : AppTheme.hairlineColor(context),
            width: selected ? 2.2 : 0.8,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (skin.isBasicStyle)
              DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: skin.gradientColorsArgb!.map(Color.new).toList(),
                  ),
                ),
                child: skin.glowColorArgb != null
                    ? Align(
                        alignment: Alignment.topRight,
                        child: Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: RadialGradient(
                              colors: [
                                Color(skin.glowColorArgb!)
                                    .withValues(alpha: 0.42),
                                Colors.transparent,
                              ],
                            ),
                          ),
                        ),
                      )
                    : null,
              )
            else
              Image.asset(
                skin.assetPath!,
                fit: BoxFit.cover,
                alignment: Alignment.centerRight,
                filterQuality: FilterQuality.medium,
              ),
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  stops: [0.35, 1.0],
                  colors: [Colors.transparent, Color(0xCC000000)],
                ),
              ),
            ),
            Positioned(
              left: 6,
              right: 6,
              bottom: 5,
              child: Text(
                skin.localizedName(isEn: context.isEn),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            if (selected)
              Positioned(
                top: 5,
                right: 5,
                child: Container(
                  width: 18,
                  height: 18,
                  decoration: BoxDecoration(
                    color: theme.colorScheme.primary,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.check_rounded,
                    size: 12,
                    color: theme.colorScheme.onPrimary,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
