import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:kapital/app/theme/app_theme.dart';

/// Impeller-safe frosted glass chrome used strictly on navigation bars and floating shells.
class FrostedGlassBar extends StatelessWidget {
  const FrostedGlassBar({
    required this.child,
    this.borderRadius = 26,
    this.padding = EdgeInsets.zero,
    super.key,
  });

  final Widget child;
  final double borderRadius;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final isDark = AppTheme.isDark(context);
    final radius = BorderRadius.circular(borderRadius);

    return RepaintBoundary(
      child: Container(
        decoration: BoxDecoration(
          borderRadius: radius,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: isDark ? 0.52 : 0.10),
              blurRadius: isDark ? 18 : 28,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: radius,
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: isDark ? 16 : 24, sigmaY: isDark ? 16 : 24),
            child: Container(
              padding: padding,
              decoration: BoxDecoration(
                borderRadius: radius,
                color: isDark
                    ? AppTheme.obsidianCard.withValues(alpha: 0.94)
                    : Colors.white.withValues(alpha: 0.88),
                border: Border.all(
                  width: isDark ? 1.0 : 0.85,
                  color: isDark
                      ? AppTheme.obsidianBorder
                      : Colors.white.withValues(alpha: 0.96),
                ),
              ),
              child: child,
            ),
          ),
        ),
      ),
    );
  }
}

/// iOS-style grouped inset section with optional muted header and hairline dividers.
class InsetGroupedSection extends StatelessWidget {
  const InsetGroupedSection({
    required this.children,
    this.header,
    this.trailing,
    this.padding = EdgeInsets.zero,
    super.key,
  });

  final String? header;
  final Widget? trailing;
  final List<Widget> children;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (header != null || trailing != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(6, 0, 2, 4),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                if (header != null)
                  Flexible(
                    child: Text(
                      header!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.2,
                      ),
                    ),
                  ),
                ?trailing,
              ],
            ),
          ),
        Material(
          color: AppTheme.groupedSurface(context),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: BorderSide(
              color: AppTheme.hairlineColor(context),
              width: AppTheme.isDark(context) ? 1.0 : 0.55,
            ),
          ),
          clipBehavior: Clip.antiAlias,
          child: Padding(
            padding: padding,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                for (var i = 0; i < children.length; i++) ...[
                  if (i > 0)
                    Divider(
                      height: 1,
                      thickness: 0.6,
                      indent: 16,
                      color: AppTheme.hairlineColor(context),
                    ),
                  children[i],
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// Sleek Apple-style sliding pill segmented control preserving Material semantics.
class AppleSlidingToggle<T> extends StatelessWidget {
  const AppleSlidingToggle({
    required this.segments,
    required this.selected,
    required this.onChanged,
    this.compact = false,
    super.key,
  });

  final List<({T value, String label, IconData? icon})> segments;
  final T selected;
  final ValueChanged<T> onChanged;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = AppTheme.isDark(context);

    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: isDark
            ? Colors.white.withValues(alpha: 0.08)
            : Colors.black.withValues(alpha: 0.055),
        borderRadius: BorderRadius.circular(13),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: segments.map((seg) {
          final isSelected = seg.value == selected;
          return Expanded(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () {
                if (isSelected) return;
                HapticFeedback.selectionClick();
                onChanged(seg.value);
              },
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 220),
                curve: Curves.easeOutQuart,
                padding: EdgeInsets.symmetric(
                  horizontal: compact ? 8 : 12,
                  vertical: compact ? 6 : 8,
                ),
                decoration: BoxDecoration(
                  color: isSelected
                      ? (isDark ? AppTheme.obsidianElevated : Colors.white)
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(10),
                  border: isSelected
                      ? Border.all(
                          width: isDark ? 0.9 : 0.6,
                          color: isDark
                              ? AppTheme.obsidianBorder
                              : Colors.black.withValues(alpha: 0.04),
                        )
                      : null,
                  boxShadow: isSelected && !isDark
                      ? [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.08),
                            blurRadius: 8,
                            offset: const Offset(0, 2),
                          ),
                        ]
                      : null,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (seg.icon != null) ...[
                      Icon(
                        seg.icon,
                        size: compact ? 14 : 15,
                        color: isSelected
                            ? theme.colorScheme.onSurface
                            : theme.colorScheme.onSurfaceVariant,
                      ),
                      const SizedBox(width: 5),
                    ],
                    Flexible(
                      child: Text(
                        seg.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.labelMedium?.copyWith(
                          fontSize: compact ? 11.5 : 12.5,
                          fontWeight:
                              isSelected ? FontWeight.w700 : FontWeight.w500,
                          color: isSelected
                              ? theme.colorScheme.onSurface
                              : theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}

/// Shared color swatch selector eliminating duplication across editor sheets.
class ColorPalettePicker extends StatelessWidget {
  const ColorPalettePicker({
    required this.selectedColor,
    required this.onSelected,
    super.key,
  });

  final int selectedColor;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 10,
      runSpacing: 8,
      children: AppIcons.paletteColors.map((colorVal) {
        final selected = colorVal == selectedColor;
        return InkWell(
          onTap: () {
            HapticFeedback.selectionClick();
            onSelected(colorVal);
          },
          borderRadius: BorderRadius.circular(99),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 140),
            padding: const EdgeInsets.all(2),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: selected ? Color(colorVal) : Colors.transparent,
                width: 2,
              ),
            ),
            child: CircleAvatar(
              radius: 14,
              backgroundColor: Color(colorVal),
              child: selected
                  ? const Icon(
                      Icons.check_rounded,
                      size: 14,
                      color: Colors.white,
                    )
                  : null,
            ),
          ),
        );
      }).toList(),
    );
  }
}

/// Compact Apple-style rounded-square tinted badge for icons or initials.
class SquircleBadge extends StatelessWidget {
  const SquircleBadge({
    required this.color,
    required this.child,
    this.size = 36,
    this.radius = 11,
    this.fillAlpha = 0.14,
    super.key,
  });

  final Color color;
  final Widget child;
  final double size;
  final double radius;
  final double fillAlpha;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: color.withValues(alpha: fillAlpha),
        borderRadius: BorderRadius.circular(radius),
      ),
      child: child,
    );
  }
}
