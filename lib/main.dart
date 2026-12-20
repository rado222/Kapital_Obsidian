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
    if (state == AppLifecycleState.resumed) {
      ref.read(currentDayProvider.notifier).refreshIfChanged();
    }
  }

  @override
  Widget build(BuildContext context) {
    final themeMode = ref.watch(themeModeProvider);
    final appLocale = ref.watch(appLocaleProvider);
    final onboardingAsync = ref.watch(onboardingSeenProvider);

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
      });

    return MaterialApp.router(
      onGenerateTitle: (context) => AppLocalizations.of(context).appTitle,
      debugShowCheckedModeBanner: false,
      scrollBehavior: const AppScrollBehavior(),
      themeMode: themeMode,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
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
        return AnimatedSwitcher(
          duration: const Duration(milliseconds: 240),
          child: content,
        );
      },
    );
  }
}
