import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:kapital/app/di/providers.dart';
import 'package:kapital/app/router/app_router.dart';
import 'package:kapital/app/theme/app_theme.dart';
import 'package:kapital/app/theme/card_skins.dart';
import 'package:kapital/domain/models/client_appointment.dart';
import 'package:kapital/l10n/app_localizations.dart';
import 'package:kapital/ui/core/app_lock_gate.dart';
import 'package:kapital/ui/features/onboarding/onboarding_screen.dart';
import 'package:path_provider/path_provider.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Future.wait([
    initializeDateFormatting('ru_RU'),
    initializeDateFormatting('en_US'),
  ]);
  try {
    final docsDir = await getApplicationDocumentsDirectory();
    CardSkinCatalog.setDocumentsDirPath(docsDir.path);
  } catch (_) {
    // Keep startup resilient if path_provider is unavailable in headless tests.
  }
  runApp(const ProviderScope(child: KapitalApp()));
}

class KapitalApp extends ConsumerStatefulWidget {
  const KapitalApp({super.key});

  @override
  ConsumerState<KapitalApp> createState() => _KapitalAppState();
}

class _KapitalAppState extends ConsumerState<KapitalApp>
    with WidgetsBindingObserver {
  bool _unlocked = false;
  bool _authenticating = false;
  bool _failedAttempt = false;
  bool _initialLockChecked = false;
  bool? _lastKnownLockEnabled;
  DateTime? _pausedAt;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused) {
      _pausedAt = DateTime.now();
    } else if (state == AppLifecycleState.resumed) {
      ref.read(currentDayProvider.notifier).refreshIfChanged();
      final pausedAt = _pausedAt;
      _pausedAt = null;
      final lockEnabled = ref.read(appLockEnabledProvider).value ?? false;
      if (lockEnabled &&
          pausedAt != null &&
          DateTime.now().difference(pausedAt) >= const Duration(seconds: 30)) {
        setState(() {
          _unlocked = false;
          _failedAttempt = false;
        });
        unawaited(_triggerUnlock());
      }
      ref.read(cloudSyncControllerProvider.notifier).scheduleAutoSync();
    }
  }

  Future<void> _triggerUnlock() async {
    if (_authenticating) return;
    setState(() {
      _authenticating = true;
      _failedAttempt = false;
    });
    final isEn = (ref.read(localeCodeProvider).value ?? 'ru') == 'en';
    final ok = await ref.read(appLockServiceProvider).authenticate(
          localizedReason: isEn
              ? 'Unlock Kapital with biometrics or device passcode'
              : 'Разблокируйте Капитал с помощью биометрии или PIN-кода',
        );
    if (!mounted) return;
    setState(() {
      _authenticating = false;
      if (ok) {
        _unlocked = true;
        _failedAttempt = false;
      } else {
        _failedAttempt = true;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final themeMode = ref.watch(themeModeProvider);
    final themePreset = ref.watch(themePresetProvider);
    final appLocale = ref.watch(appLocaleProvider);
    final onboardingAsync = ref.watch(onboardingSeenProvider);
    final lockAsync = ref.watch(appLockEnabledProvider);
    final lockEnabled = lockAsync.value ?? false;

    if (lockAsync.hasValue) {
      if (_lastKnownLockEnabled == false && lockEnabled) {
        // User just verified biometrics in Settings to turn App Lock on;
        // keep the active session unlocked until next launch or 30s pause.
        _unlocked = true;
      }
      _lastKnownLockEnabled = lockEnabled;
    }

    if (lockEnabled && !_unlocked && !_initialLockChecked) {
      _initialLockChecked = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && !_unlocked) {
          unawaited(_triggerUnlock());
        }
      });
    } else if (!lockEnabled) {
      _initialLockChecked = false;
    }

    void scheduleReminderSync() {
      final leadMinutes =
          ref.read(appointmentReminderMinutesProvider).value ?? 0;
      final appointments =
          ref.read(allAppointmentsProvider).value ??
          const <ClientAppointment>[];
      final clients = ref.read(clientsProvider).value ?? const <Client>[];
      final isEn = (ref.read(localeCodeProvider).value ?? 'ru') == 'en';
      unawaited(
        ref.read(appointmentReminderServiceProvider).syncUpcomingReminders(
              appointments: appointments,
              clientsById: {for (final c in clients) c.id: c},
              leadMinutes: leadMinutes,
              isEn: isEn,
            ),
      );
    }

    ref
      ..listen(appointmentReminderMinutesProvider, (_, _) {
        scheduleReminderSync();
      })
      ..listen(allAppointmentsProvider, (_, _) {
        if ((ref.read(appointmentReminderMinutesProvider).value ?? 0) > 0) {
          scheduleReminderSync();
        }
      })
      ..listen(pendingSyncCountProvider, (prev, next) {
        final count = next.value ?? 0;
        final prevCount = prev?.value ?? 0;
        if (count > 0 && count != prevCount) {
          ref.read(cloudSyncControllerProvider.notifier).scheduleAutoSync();
        }
      });

    return MaterialApp.router(
      onGenerateTitle: (context) => AppLocalizations.of(context).appTitle,
      debugShowCheckedModeBanner: false,
      scrollBehavior: const AppScrollBehavior(),
      themeMode: themeMode,
      theme: AppTheme.light(themePreset),
      darkTheme: AppTheme.dark(themePreset),
      routerConfig: appRouter,
      locale: appLocale,
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      builder: (context, child) {
        final content = onboardingAsync.when(
          loading: () => const Scaffold(
            key: ValueKey('onboarding_loading'),
            body: Center(child: CircularProgressIndicator()),
          ),
          error: (_, _) => KeyedSubtree(
            key: const ValueKey('app_shell'),
            child: child ?? const SizedBox.shrink(),
          ),
          data: (seen) {
            if (!seen) {
              return Overlay(
                key: const ValueKey('onboarding_guide'),
                initialEntries: [
                  OverlayEntry(
                    builder: (_) => OnboardingGuideScreen(
                      onFinished: () => ref
                          .read(ledgerRepositoryProvider)
                          .setOnboardingSeen(seen: true),
                    ),
                  ),
                ],
              );
            }
            return KeyedSubtree(
              key: const ValueKey('app_shell'),
              child: child ?? const SizedBox.shrink(),
            );
          },
        );
        final gated = AnimatedSwitcher(
          duration: const Duration(milliseconds: 240),
          child: content,
        );
        if (lockEnabled && !_unlocked) {
          return Stack(
            fit: StackFit.expand,
            children: [
              gated,
              AppLockOverlay(
                authenticating: _authenticating,
                failedAttempt: _failedAttempt,
                onUnlock: () => unawaited(_triggerUnlock()),
              ),
            ],
          );
        }
        return gated;
      },
    );
  }
}
