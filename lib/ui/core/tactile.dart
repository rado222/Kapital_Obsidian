import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:kapital/app/theme/app_theme.dart';
import 'package:kapital/app/theme/card_skins.dart';
import 'package:kapital/core/money/currency.dart';
import 'package:kapital/l10n/l10n_helpers.dart';
import 'package:kapital/ui/core/pixel_fx.dart';

/// Wraps any interactive widget with subtle spring-like press scaling and haptic feedback.
class PressScale extends StatefulWidget {
  const PressScale({
    required this.child,
    this.onTap,
    this.scaleDown = 0.97,
    this.enableHaptic = true,
    super.key,
  });

  final Widget child;
  final VoidCallback? onTap;
  final double scaleDown;
  final bool enableHaptic;

  @override
  State<PressScale> createState() => _PressScaleState();
}

class _PressScaleState extends State<PressScale> {
  bool _pressed = false;

  void _setPressed(bool value) {
    if (_pressed == value) return;
    setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    return Listener(
      onPointerDown: widget.onTap == null ? null : (_) => _setPressed(true),
      onPointerUp: (_) => _setPressed(false),
      onPointerCancel: (_) => _setPressed(false),
      child: AnimatedScale(
        scale: _pressed ? widget.scaleDown : 1.0,
        duration: const Duration(milliseconds: 95),
        curve: Curves.easeOutCubic,
        child: widget.onTap == null
            ? widget.child
            : GestureDetector(
                behavior: HitTestBehavior.translucent,
                onTap: () {
                  if (widget.enableHaptic) {
                    HapticFeedback.selectionClick();
                  }
                  widget.onTap!();
                },
                child: widget.child,
              ),
      ),
    );
  }
}

/// Gradient card that preserves Material ink ripples OVER the gradient and adds press compression.
class TactileGradientCard extends StatefulWidget {
  const TactileGradientCard({
    required this.colors,
    required this.child,
    this.onTap,
    this.borderRadius = 18,
    this.padding = const EdgeInsets.all(14),
    this.width,
    this.height,
    this.showSheen = true,
    this.skin,
    this.customSkinPath,
    this.showFxBadge = false,
    super.key,
  });

  final List<Color> colors;
  final Widget child;
  final VoidCallback? onTap;
  final double borderRadius;
  final EdgeInsetsGeometry padding;
  final double? width;
  final double? height;
  final bool showSheen;
  final CardSkin? skin;
  final String? customSkinPath;
  final bool showFxBadge;

  @override
  State<TactileGradientCard> createState() => _TactileGradientCardState();
}

class _TactileGradientCardState extends State<TactileGradientCard> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(widget.borderRadius);
    final isDark = AppTheme.isDark(context);
    final skin = widget.skin;
    final customPath = widget.customSkinPath;
    final hasBasicStyle = customPath == null && (skin?.isBasicStyle ?? false);
    final hasImageArtwork = customPath != null || (skin?.assetPath != null);
    final hasVisualSkin = hasBasicStyle || hasImageArtwork;
    final isLightArtwork = skin?.isLightArtwork ?? false;
    final isGif = CardSkinCatalog.isGifPath(customPath ?? skin?.assetPath);
    final effectiveColors = hasBasicStyle
        ? skin!.gradientColorsArgb!.map(Color.new).toList()
        : widget.colors;
    final basicGlowColor = hasBasicStyle && skin!.glowColorArgb != null
        ? Color(skin.glowColorArgb!)
        : null;

    return Listener(
      onPointerDown: widget.onTap == null
          ? null
          : (_) => setState(() => _pressed = true),
      onPointerUp: (_) => setState(() => _pressed = false),
      onPointerCancel: (_) => setState(() => _pressed = false),
      child: AnimatedScale(
        scale: _pressed ? 0.97 : 1.0,
        duration: const Duration(milliseconds: 95),
        curve: Curves.easeOutCubic,
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: radius,
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: isDark ? 0.36 : 0.14),
                blurRadius: hasVisualSkin ? 18 : 14,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Material(
            color: Colors.transparent,
            borderRadius: radius,
            clipBehavior: Clip.antiAlias,
            child: Ink(
              width: widget.width,
              height: widget.height,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: effectiveColors,
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: radius,
                border: Border.all(
                  color: hasVisualSkin
                      ? (basicGlowColor ?? Colors.white).withValues(alpha: 0.24)
                      : (isDark
                          ? AppTheme.hairlineColor(context)
                          : Colors.white.withValues(alpha: 0.18)),
                  width: isDark && !hasVisualSkin ? 1.0 : 0.8,
                ),
              ),
              child: InkWell(
                onTap: widget.onTap == null
                    ? null
                    : () {
                        HapticFeedback.selectionClick();
                        widget.onTap!();
                      },
                borderRadius: radius,
                splashColor: Colors.white.withValues(alpha: 0.14),
                highlightColor: Colors.white.withValues(alpha: 0.06),
                child: Stack(
                  fit: StackFit.passthrough,
                  children: [
                    if (hasImageArtwork) ...[
                      Positioned.fill(
                        child: customPath != null
                            ? Image.file(
                                File(customPath),
                                fit: BoxFit.cover,
                                alignment: Alignment.centerRight,
                                filterQuality: FilterQuality.medium,
                                errorBuilder: (_, _, _) =>
                                    const SizedBox.shrink(),
                              )
                            : Image.asset(
                                skin!.assetPath!,
                                fit: BoxFit.cover,
                                alignment: Alignment.centerRight,
                                filterQuality: FilterQuality.medium,
                              ),
                      ),
                      Positioned.fill(
                        child: IgnorePointer(
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.centerLeft,
                                end: Alignment.centerRight,
                                stops: const [0.0, 0.56, 1.0],
                                colors: [
                                  Colors.black.withValues(
                                    alpha: isLightArtwork ? 0.78 : 0.68,
                                  ),
                                  Colors.black.withValues(
                                    alpha: isLightArtwork ? 0.34 : 0.22,
                                  ),
                                  Colors.transparent,
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                      Positioned.fill(
                        child: IgnorePointer(
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                stops: const [0.0, 0.35, 1.0],
                                colors: [
                                  Colors.white.withValues(alpha: 0.14),
                                  Colors.transparent,
                                  Colors.black.withValues(alpha: 0.14),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ] else if (hasBasicStyle) ...[
                      if (basicGlowColor != null)
                        Positioned(
                          right: -28,
                          top: -28,
                          child: IgnorePointer(
                            child: Container(
                              width: 132,
                              height: 132,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                gradient: RadialGradient(
                                  colors: [
                                    basicGlowColor.withValues(alpha: 0.30),
                                    basicGlowColor.withValues(alpha: 0.0),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      Positioned.fill(
                        child: IgnorePointer(
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                stops: const [0.0, 0.42, 1.0],
                                colors: [
                                  Colors.white.withValues(alpha: 0.12),
                                  Colors.transparent,
                                  Colors.black.withValues(alpha: 0.18),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                      if (skin?.badgeText != null)
                        Positioned(
                          right: 12,
                          bottom: 9,
                          child: IgnorePointer(
                            child: Text(
                              skin!.badgeText!,
                              style: TextStyle(
                                fontSize: 9,
                                fontWeight: FontWeight.w900,
                                letterSpacing: 1.4,
                                color: (basicGlowColor ?? Colors.white)
                                    .withValues(alpha: 0.55),
                              ),
                            ),
                          ),
                        ),
                    ] else if (widget.showSheen && !isDark) ...[
                      Positioned(
                        right: -36,
                        top: -36,
                        child: IgnorePointer(
                          child: Container(
                            width: 140,
                            height: 140,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: RadialGradient(
                                colors: [
                                  Colors.white.withValues(alpha: 0.18),
                                  Colors.white.withValues(alpha: 0.0),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                    Padding(
                      padding: widget.padding,
                      child: widget.child,
                    ),
                    if (hasImageArtwork && widget.showFxBadge)
                      Positioned(
                        right: 10,
                        bottom: 10,
                        child: IgnorePointer(
                          child: PixelFxCardBadge(isGif: isGif),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Compact pill button used inside dark/gradient cards (e.g. Hero action bar).
class GlassActionPill extends StatelessWidget {
  const GlassActionPill({
    required this.icon,
    required this.label,
    required this.onTap,
    super.key,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final radius = BorderRadius.circular(13);

    return Material(
      color: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: radius,
        side: BorderSide(
          color: Colors.white.withValues(alpha: 0.22),
          width: 0.65,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: Ink(
        decoration: BoxDecoration(
          borderRadius: radius,
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Colors.white.withValues(alpha: 0.22),
              Colors.white.withValues(alpha: 0.13),
            ],
          ),
        ),
        child: InkWell(
          onTap: () {
            HapticFeedback.lightImpact();
            onTap();
          },
          borderRadius: radius,
          splashColor: Colors.white.withValues(alpha: 0.20),
          child: Container(
            height: 36,
            padding: const EdgeInsets.symmetric(horizontal: 8),
            alignment: Alignment.center,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 15, color: Colors.white),
                const SizedBox(width: 5),
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Uniform compact currency selector pill for AppBar actions.
class CompactCurrencyChip extends StatelessWidget {
  const CompactCurrencyChip({
    required this.currency,
    required this.onTap,
    super.key,
  });

  final Currency currency;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final radius = BorderRadius.circular(11);

    return Padding(
      padding: const EdgeInsets.only(right: 12),
      child: Material(
        color: theme.colorScheme.surfaceContainerHigh,
        borderRadius: radius,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () {
            HapticFeedback.selectionClick();
            onTap();
          },
          borderRadius: radius,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  currency.symbol,
                  style: theme.textTheme.labelLarge?.copyWith(
                    fontWeight: FontWeight.w900,
                    color: theme.colorScheme.primary,
                  ),
                ),
                const SizedBox(width: 4),
                Text(
                  currency.code,
                  style: theme.textTheme.labelMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(width: 2),
                Icon(
                  Icons.keyboard_arrow_down_rounded,
                  size: 16,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Uniform settings action button placed in AppBars across tabs.
class SettingsActionButton extends StatelessWidget {
  const SettingsActionButton({
    required this.onTap,
    super.key,
  });

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: context.l10n.settingsTitle,
      onPressed: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      icon: const Icon(Icons.settings_outlined, size: 20),
    );
  }
}
