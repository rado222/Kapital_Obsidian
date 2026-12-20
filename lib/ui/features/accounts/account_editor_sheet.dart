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
import 'package:kapital/core/money/money.dart';
import 'package:kapital/domain/models/account.dart';
import 'package:kapital/l10n/l10n_helpers.dart';
import 'package:kapital/ui/core/apple_surfaces.dart';
import 'package:kapital/ui/core/tactile.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

Future<void> showAccountEditorSheet(
  BuildContext context, {
  Account? existing,
  AccountPurpose initialPurpose = AccountPurpose.personal,
}) {
  return showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (_) => AccountEditorSheet(
      existing: existing,
      initialPurpose: initialPurpose,
    ),
  );
}

class AccountEditorSheet extends ConsumerStatefulWidget {
  const AccountEditorSheet({
    this.existing,
    this.initialPurpose = AccountPurpose.personal,
    super.key,
  });

  final Account? existing;
  final AccountPurpose initialPurpose;

  @override
  ConsumerState<AccountEditorSheet> createState() => _AccountEditorSheetState();
}

class _AccountEditorSheetState extends ConsumerState<AccountEditorSheet> {
  static const _quickPresets = <(String, AccountType, int)>[
    ('Т-Банк', AccountType.card, 0xFF1E293B),
    ('Сбер', AccountType.card, 0xFF15803D),
    ('Альфа-Банк', AccountType.card, 0xFFB91C1C),
    ('ВТБ', AccountType.card, 0xFF1D4ED8),
    ('Наличные', AccountType.cash, 0xFF0F766E),
    ('Крипто / Сейф', AccountType.savings, 0xFF6D28D9),
  ];

  late final TextEditingController _nameCtrl;
  late final TextEditingController _balanceCtrl;
  late Currency _currency;
  late AccountType _type;
  late AccountPurpose _purpose;
  bool _purposeTouched = false;
  late int _colorArgb;
  late bool _includeInTotal;
  String? _selectedSkinId;
  String? _errorText;

  bool get _isEdit => widget.existing != null;

  @override
  void initState() {
    super.initState();
    final acc = widget.existing;
    _nameCtrl = TextEditingController(text: acc?.name ?? '');
    _balanceCtrl = TextEditingController(
      text: acc != null ? acc.balance.toPlainInputString() : '',
    );
    _currency = acc?.currency ??
        (ref.read(baseCurrencyProvider).value ?? CurrencyCatalog.rub);
    _type = acc?.type ?? AccountType.card;
    final purposes =
        ref.read(accountPurposesProvider).value ?? const <String, AccountPurpose>{};
    _purpose = acc == null
        ? widget.initialPurpose
        : (purposes[acc.id] ?? AccountPurpose.personal);
    if (acc != null && !purposes.containsKey(acc.id)) {
      unawaited(
        ref.read(accountPurposesProvider.future).then(
          (loadedPurposes) {
            if (!mounted || _purposeTouched) return;
            setState(() {
              _purpose =
                  loadedPurposes[acc.id] ?? AccountPurpose.personal;
            });
          },
          onError: (Object _) {},
        ),
      );
    }
    _colorArgb = acc?.colorArgb ?? AppIcons.paletteColors.first;
    _includeInTotal = acc?.includeInTotal ?? true;
    final skins = ref.read(accountSkinsProvider).value ?? const <String, String>{};
    _selectedSkinId = acc != null ? skins[acc.id] : null;
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _balanceCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        4,
        20,
        MediaQuery.viewInsetsOf(context).bottom + 24,
      ),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  _isEdit
                      ? context.tr('Настройка кошелька', 'Wallet Settings')
                      : context.tr('Новый кошелёк / банк', 'New Wallet / Bank'),
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                if (_isEdit)
                  TextButton.icon(
                    onPressed: () async {
                      final acc = widget.existing!;
                      await ref
                          .read(ledgerRepositoryProvider)
                          .setAccountArchived(
                            acc.id,
                            archived: !acc.isArchived,
                          );
                      if (context.mounted) Navigator.of(context).pop();
                    },
                    icon: Icon(
                      widget.existing!.isArchived
                          ? Icons.unarchive_outlined
                          : Icons.archive_outlined,
                      size: 18,
                    ),
                    label: Text(
                      widget.existing!.isArchived
                          ? context.tr('Вернуть', 'Restore')
                          : context.tr('В архив', 'Archive'),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 10),
            _LiveWalletCardPreview(
              name: _nameCtrl.text.trim().isEmpty
                  ? context.tr('Моя карта', 'My Card')
                  : _nameCtrl.text.trim(),
              balanceText: (Money.tryParse(
                        _balanceCtrl.text.trim().isEmpty
                            ? '0'
                            : _balanceCtrl.text,
                        _currency,
                      ) ??
                      Money.zero(_currency))
                  .format(omitZeroDecimals: true),
              currency: _currency,
              type: _type,
              colorArgb: _colorArgb,
              skin: CardSkinCatalog.byId(_selectedSkinId),
              customSkinPath: CardSkinCatalog.customFilePath(_selectedSkinId),
            ),
            const SizedBox(height: 12),
            if (!_isEdit) ...[
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: _quickPresets.map((preset) {
                  return ActionChip(
                    visualDensity: VisualDensity.compact,
                    avatar: CircleAvatar(
                      radius: 8,
                      backgroundColor: Color(preset.$3),
                    ),
                    label: Text(preset.$1),
                    onPressed: () {
                      setState(() {
                        _nameCtrl.text = preset.$1;
                        _type = preset.$2;
                        _colorArgb = preset.$3;
                      });
                    },
                  );
                }).toList(),
              ),
              const SizedBox(height: 12),
            ],
            TextField(
              controller: _nameCtrl,
              textCapitalization: TextCapitalization.sentences,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                labelText: context.tr(
                  'Своё название кошелька или банка',
                  'Custom wallet or bank name',
                ),
                hintText: context.tr(
                  'Например: Т-Банк, Наличка дома, Копилка €',
                  'e.g. Main Card, Cash, Savings €',
                ),
                prefixIcon: const Icon(Icons.account_balance_wallet_outlined),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<AccountType>(
                    isExpanded: true,
                    initialValue: _type,
                    decoration: InputDecoration(
                      labelText: context.tr('Тип', 'Type'),
                    ),
                    items: AccountType.values
                        .map(
                          (t) => DropdownMenuItem(
                            value: t,
                            child: Text(
                              t.label(context.isEn),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        )
                        .toList(),
                    onChanged: (val) {
                      if (val != null) setState(() => _type = val);
                    },
                  ),
                ),
                const SizedBox(width: 10),
                SizedBox(
                  width: 118,
                  child: !_isEdit
                      ? DropdownButtonFormField<Currency>(
                          isExpanded: true,
                          initialValue: _currency,
                          decoration: InputDecoration(
                            labelText: context.tr('Валюта', 'Currency'),
                          ),
                          items: CurrencyCatalog.supported
                              .map(
                                (c) => DropdownMenuItem(
                                  value: c,
                                  child: Text(
                                    '${c.symbol} ${c.code}',
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              )
                              .toList(),
                          onChanged: (val) {
                            if (val != null) setState(() => _currency = val);
                          },
                        )
                      : InputDecorator(
                          decoration: InputDecoration(
                            labelText: context.tr('Валюта', 'Currency'),
                          ),
                          child: Text('${_currency.symbol} ${_currency.code}'),
                        ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _balanceCtrl,
              onChanged: (_) => setState(() {}),
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
                signed: true,
              ),
              style: theme.textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w800,
                fontFeatures: AppTheme.tabularFigures,
              ),
              decoration: InputDecoration(
                labelText: context.tr(
                  'Сумма на кошельке сейчас',
                  'Current wallet balance',
                ),
                hintText: '0',
                suffixText: _currency.symbol,
              ),
            ),
            const SizedBox(height: 8),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(
                context.tr(
                  'Учитывать в общем капитале',
                  'Include in total net worth',
                ),
              ),
              value: _includeInTotal,
              onChanged: (v) => setState(() => _includeInTotal = v),
            ),
            const SizedBox(height: 10),
            Text(
              context.tr('Назначение счёта', 'Account purpose'),
              style: theme.textTheme.labelLarge?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 7),
            SegmentedButton<AccountPurpose>(
              segments: [
                ButtonSegment(
                  value: AccountPurpose.personal,
                  label: Text(context.tr('Личный', 'Personal')),
                  icon: const Icon(Icons.person_outline_rounded, size: 17),
                ),
                ButtonSegment(
                  value: AccountPurpose.business,
                  label: Text(context.tr('Бизнес', 'Business')),
                  icon: const Icon(Icons.business_center_outlined, size: 17),
                ),
              ],
              selected: {_purpose},
              onSelectionChanged: (selection) => setState(() {
                _purposeTouched = true;
                _purpose = selection.first;
              }),
            ),
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  context.tr('Дизайн карты', 'Card Design'),
                  style: theme.textTheme.labelLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Text(
                  CardSkinCatalog.byId(_selectedSkinId)
                          ?.localizedName(isEn: context.isEn) ??
                      (CardSkinCatalog.customFilePath(_selectedSkinId) != null
                          ? (CardSkinCatalog.isGifPath(
                                CardSkinCatalog.customFilePath(_selectedSkinId),
                              )
                              ? context.tr('Свой GIF', 'Custom GIF')
                              : context.tr('Своё фото', 'Custom Photo'))
                          : context.tr('Однотонный цвет', 'Solid Color')),
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: theme.colorScheme.primary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            SizedBox(
              height: 82,
              child: ListView.separated(
                physics: AppTheme.scrollPhysics,
                scrollDirection: Axis.horizontal,
                itemCount: CardSkinCatalog.all.length + 2,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (context, index) {
                  if (index == 0) {
                    final isSelected = _selectedSkinId == null;
                    return _SkinThumbTile(
                      label: context.tr('Цвет', 'Color'),
                      selected: isSelected,
                      onTap: () {
                        HapticFeedback.selectionClick();
                        setState(() => _selectedSkinId = null);
                      },
                      preview: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              Color(_colorArgb),
                              Color.lerp(
                                Color(_colorArgb),
                                Colors.black,
                                0.30,
                              )!,
                            ],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                        ),
                        child: const Center(
                          child: Icon(
                            Icons.palette_rounded,
                            color: Colors.white,
                            size: 20,
                          ),
                        ),
                      ),
                    );
                  }
                  if (index == 1) {
                    final customPath =
                        CardSkinCatalog.customFilePath(_selectedSkinId);
                    final isSelected = customPath != null;
                    return _SkinThumbTile(
                      label: context.tr('Из галереи', 'Gallery'),
                      selected: isSelected,
                      onTap: _pickCustomSkinFromGallery,
                      preview: customPath != null
                          ? Image.file(
                              File(customPath),
                              fit: BoxFit.cover,
                              errorBuilder: (_, _, _) => const Center(
                                child: Icon(
                                  Icons.add_photo_alternate_rounded,
                                  size: 22,
                                ),
                              ),
                            )
                          : Container(
                              color: AppTheme.secondaryGroupedSurface(context),
                              child: Center(
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      Icons.add_photo_alternate_rounded,
                                      size: 20,
                                      color: theme.colorScheme.primary,
                                    ),
                                    Text(
                                      'PNG/GIF',
                                      style: TextStyle(
                                        fontSize: 8.5,
                                        fontWeight: FontWeight.w800,
                                        color: theme.colorScheme.primary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                    );
                  }
                  final skin = CardSkinCatalog.all[index - 2];
                  final isSelected = _selectedSkinId == skin.id;
                  return _SkinThumbTile(
                    label: skin.localizedName(isEn: context.isEn),
                    selected: isSelected,
                    onTap: () {
                      HapticFeedback.selectionClick();
                      setState(() {
                        _selectedSkinId = skin.id;
                        _colorArgb = skin.accentColorArgb;
                      });
                    },
                    preview: skin.isBasicStyle
                        ? _BasicCardStyleThumb(skin: skin)
                        : Image.asset(
                            skin.assetPath!,
                            fit: BoxFit.cover,
                            alignment: Alignment.centerRight,
                            filterQuality: FilterQuality.medium,
                          ),
                  );
                },
              ),
            ),
            const SizedBox(height: 10),
            ColorPalettePicker(
              selectedColor: _colorArgb,
              onSelected: (c) => setState(() => _colorArgb = c),
            ),
            if (_errorText != null) ...[
              const SizedBox(height: 10),
              Text(
                _errorText!,
                style: TextStyle(color: theme.colorScheme.error),
              ),
            ],
            const SizedBox(height: 18),
            FilledButton.icon(
              onPressed: _save,
              icon: const Icon(Icons.check_rounded),
              label: Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Text(
                  _isEdit
                      ? context.tr('Сохранить кошелёк', 'Save Wallet')
                      : context.tr('Создать кошелёк', 'Create Wallet'),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _pickCustomSkinFromGallery() async {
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
        'custom_${DateTime.now().millisecondsSinceEpoch}$safeExt',
      );
      await File(picked.path).copy(destPath);

      if (!mounted) return;
      HapticFeedback.lightImpact().ignore();
      setState(() {
        _selectedSkinId = CardSkinCatalog.encodeCustomFilePath(destPath);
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

  Future<void> _save() async {
    final title = _nameCtrl.text.trim();
    if (title.isEmpty) {
      setState(
        () => _errorText = context.tr(
          'Введите название кошелька или банка.',
          'Enter a wallet or bank name.',
        ),
      );
      return;
    }

    final rawBalance =
        _balanceCtrl.text.trim().isEmpty ? '0' : _balanceCtrl.text;
    final parsedMoney = Money.tryParse(rawBalance, _currency);
    if (parsedMoney == null) {
      setState(
        () => _errorText = context.tr(
          'Введите корректную сумму.',
          'Enter a valid amount.',
        ),
      );
      return;
    }

    var purposeToSave = _purpose;
    if (_isEdit) {
      final currentPurposes =
          await ref.read(accountPurposesProvider.future);
      if (!mounted) return;
      final previousPurpose =
          currentPurposes[widget.existing!.id] ?? AccountPurpose.personal;
      if (!_purposeTouched) {
        purposeToSave = previousPurpose;
      }
      if (purposeToSave != previousPurpose) {
        final dialogTitle = context.tr(
          'Изменить назначение счёта?',
          'Change account purpose?',
        );
        final dialogMessage = context.tr(
          'Все операции по этому счёту будут относиться к новому разделу. Личная и бизнес-аналитика, а также фильтр журнала операций изменятся. Сами операции и баланс не изменятся.',
          'All transactions in this wallet will move to the new section. Personal/business analytics and the transaction ledger filter will change. The transactions and balance themselves will not change.',
        );
        final cancelLabel = context.tr('Отмена', 'Cancel');
        final moveLabel = context.tr('Перенести историю', 'Move history');
        final confirmed = await showDialog<bool>(
          context: context,
          builder: (dialogContext) => AlertDialog(
            title: Text(dialogTitle),
            content: Text(dialogMessage),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(false),
                child: Text(cancelLabel),
              ),
              FilledButton(
                onPressed: () => Navigator.of(dialogContext).pop(true),
                child: Text(moveLabel),
              ),
            ],
          ),
        );
        if (!mounted || confirmed != true) return;
      }
    }

    final repo = ref.read(ledgerRepositoryProvider);
    final String savedAccountId;
    if (_isEdit) {
      savedAccountId = widget.existing!.id;
      await repo.updateAccount(
        accountId: savedAccountId,
        name: title,
        type: _type,
        newBalanceMinor: parsedMoney.minorUnits,
        iconKey: _type.storageKey,
        colorArgb: _colorArgb,
        includeInTotal: _includeInTotal,
      );
    } else {
      final created = await repo.createAccount(
        name: title,
        type: _type,
        currency: _currency,
        initialBalanceMinor: parsedMoney.minorUnits,
        iconKey: _type.storageKey,
        colorArgb: _colorArgb,
        includeInTotal: _includeInTotal,
      );
      savedAccountId = created.id;
    }
    await repo.setAccountPurpose(savedAccountId, purposeToSave);
    await repo.setAccountSkin(savedAccountId, _selectedSkinId);

    if (mounted) Navigator.of(context).pop();
  }
}

class _LiveWalletCardPreview extends StatelessWidget {
  const _LiveWalletCardPreview({
    required this.name,
    required this.balanceText,
    required this.currency,
    required this.type,
    required this.colorArgb,
    required this.skin,
    this.customSkinPath,
  });

  final String name;
  final String balanceText;
  final Currency currency;
  final AccountType type;
  final int colorArgb;
  final CardSkin? skin;
  final String? customSkinPath;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return TactileGradientCard(
      height: 146,
      borderRadius: 20,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      skin: skin,
      customSkinPath: customSkinPath,
      showFxBadge: true,
      colors: [
        Color(colorArgb),
        Color.lerp(Color(colorArgb), Colors.black, 0.30)!,
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Icon(
                AppIcons.byKey(type.storageKey),
                color: Colors.white,
                size: 17,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleSmall?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                    shadows: const [
                      Shadow(color: Colors.black54, blurRadius: 6),
                    ],
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.34),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  '${currency.code} ${currency.symbol}',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 10.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                balanceText,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.headlineSmall?.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w900,
                  fontFeatures: AppTheme.tabularFigures,
                  shadows: const [
                    Shadow(color: Colors.black54, blurRadius: 8),
                  ],
                ),
              ),
              Text(
                type.label(context.isEn),
                style: theme.textTheme.labelSmall?.copyWith(
                  color: Colors.white.withValues(alpha: 0.86),
                  shadows: const [
                    Shadow(color: Colors.black54, blurRadius: 6),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SkinThumbTile extends StatelessWidget {
  const _SkinThumbTile({
    required this.label,
    required this.selected,
    required this.onTap,
    required this.preview,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final Widget preview;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return GestureDetector(
      onTap: onTap,
      child: SizedBox(
        width: 96,
        child: Column(
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 160),
              height: 60,
              padding: const EdgeInsets.all(2),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(13),
                border: Border.all(
                  color: selected
                      ? theme.colorScheme.primary
                      : AppTheme.hairlineColor(context),
                  width: selected ? 2.2 : 0.8,
                ),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    preview,
                    if (selected)
                      Align(
                        alignment: Alignment.topRight,
                        child: Container(
                          margin: const EdgeInsets.all(4),
                          padding: const EdgeInsets.all(2),
                          decoration: BoxDecoration(
                            color: theme.colorScheme.primary,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.check_rounded,
                            size: 11,
                            color: Colors.white,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: theme.textTheme.labelSmall?.copyWith(
                fontSize: 10,
                fontWeight: selected ? FontWeight.w800 : FontWeight.w500,
                color: selected
                    ? theme.colorScheme.primary
                    : theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BasicCardStyleThumb extends StatelessWidget {
  const _BasicCardStyleThumb({required this.skin});

  final CardSkin skin;

  @override
  Widget build(BuildContext context) {
    final glow = skin.glowColorArgb != null ? Color(skin.glowColorArgb!) : null;
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: skin.gradientColorsArgb!.map(Color.new).toList(),
        ),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (glow != null)
            Align(
              alignment: Alignment.topRight,
              child: Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      glow.withValues(alpha: 0.45),
                      Colors.transparent,
                    ],
                  ),
                ),
              ),
            ),
          if (skin.badgeText != null)
            Positioned(
              left: 6,
              bottom: 5,
              child: Text(
                skin.badgeText!,
                style: TextStyle(
                  fontSize: 7.5,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 0.8,
                  color: (glow ?? Colors.white).withValues(alpha: 0.85),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
