import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:kapital/l10n/l10n_helpers.dart';
import 'package:kapital/ui/core/kapital_logo.dart';

/// Full-screen Editorial Obsidian privacy shield displayed while App Lock is active.
class AppLockOverlay extends StatelessWidget {
  const AppLockOverlay({
    super.key,
    required this.authenticating,
    required this.failedAttempt,
    required this.onUnlock,
  });

  final bool authenticating;
  final bool failedAttempt;
  final VoidCallback onUnlock;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ColoredBox(
      color: theme.scaffoldBackgroundColor,
      child: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 340),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const KapitalPrismLogo(size: 64),
                  const SizedBox(height: 18),
                  Text(
                    context.tr('Капитал защищён', 'Kapital is Locked'),
                    textAlign: TextAlign.center,
                    style: theme.textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w900,
                      letterSpacing: -0.4,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    failedAttempt
                        ? context.tr(
                            'Не удалось подтвердить личность. Попробуйте ещё раз.',
                            'Verification was cancelled or failed. Try again.',
                          )
                        : context.tr(
                            'Подтвердите вход по Face ID, отпечатку или PIN-коду устройства.',
                            'Verify with Face ID, fingerprint, or device passcode.',
                          ),
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: failedAttempt
                          ? theme.colorScheme.error
                          : theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 24),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: authenticating
                          ? null
                          : () {
                              unawaited(HapticFeedback.lightImpact());
                              onUnlock();
                            },
                      icon: authenticating
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.fingerprint_rounded, size: 20),
                      label: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        child: Text(
                          authenticating
                              ? context.tr('Проверка...', 'Verifying...')
                              : context.tr('Разблокировать', 'Unlock'),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
