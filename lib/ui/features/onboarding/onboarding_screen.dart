import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:kapital/app/theme/app_theme.dart';
import 'package:kapital/l10n/l10n_helpers.dart';

class _GuideSlide {
  const _GuideSlide({
    required this.assetPath,
    required this.tagRu,
    required this.tagEn,
    required this.titleRu,
    required this.titleEn,
    required this.subtitleRu,
    required this.subtitleEn,
    required this.featuresRu,
    required this.featuresEn,
    required this.accentColor,
  });

  final String assetPath;
  final String tagRu;
  final String tagEn;
  final String titleRu;
  final String titleEn;
  final String subtitleRu;
  final String subtitleEn;
  final List<(IconData, String)> featuresRu;
  final List<(IconData, String)> featuresEn;
  final Color accentColor;
}

const List<_GuideSlide> _guideSlides = <_GuideSlide>[
  _GuideSlide(
    assetPath: 'assets/onboarding/guide_wallets.jpg',
    tagRu: 'КОШЕЛЬКИ И СЧЕТА',
    tagEn: 'WALLETS & ACCOUNTS',
    titleRu: 'Кошельки и раздельные счета',
    titleEn: 'Wallets & Split Card History',
    subtitleRu: 'Добавляйте свои карты и наличные — ничего лишнего',
    subtitleEn: 'Add only your real cards and cash — zero clutter',
    accentColor: Color(0xFF0A7E75),
    featuresRu: [
      (
        Icons.add_card_rounded,
        'Добавляйте свои банки (Сбер, Т-Банк, наличные) во вкладке «Кошельки» или с главного экрана.'
      ),
      (
        Icons.history_rounded,
        'Нажмите на любую карту, чтобы видеть операции только по ней и вносить расход/доход с неё.'
      ),
      (
        Icons.visibility_off_outlined,
        'Иконка глаза на главном экране мгновенно скрывает все суммы, когда показываете экран.'
      ),
    ],
    featuresEn: [
      (
        Icons.add_card_rounded,
        'Add only the banks, cards, or cash wallets you actually use.'
      ),
      (
        Icons.history_rounded,
        'Tap any card to open its dedicated history and record expenses or income directly from it.'
      ),
      (
        Icons.visibility_off_outlined,
        'Toggle the eye icon anytime to mask all balances when clients are nearby.'
      ),
    ],
  ),
  _GuideSlide(
    assetPath: 'assets/onboarding/guide_planner.jpg',
    tagRu: 'ПЛАН ДНЯ И ГРАФИК',
    tagEn: 'PLANNER & SHIFTS',
    titleRu: 'План дня и график смен',
    titleEn: 'Day Planner & Shift Schedule',
    subtitleRu: 'Удобный календарь записей клиентов и личных дел',
    subtitleEn: 'Calendar for client bookings, shifts, and personal tasks',
    accentColor: Color(0xFF007AFF),
    featuresRu: [
      (
        Icons.view_agenda_outlined,
        'Лента «Ближайшие» показывает все предстоящие записи, а клик по дате — план на выбранный день.'
      ),
      (
        Icons.tune_rounded,
        'Кнопка «График» автоматически отмечает рабочие смены и выходные (2/2, 3/1, 5/2 и свой ритм).'
      ),
      (
        Icons.schedule_rounded,
        'Выбор времени барабаном как на iPhone, быстрые слоты и отдельный список «Дело дня».'
      ),
    ],
    featuresEn: [
      (
        Icons.view_agenda_outlined,
        'Switch between the full Upcoming feed and any specific calendar day.'
      ),
      (
        Icons.tune_rounded,
        'Configure rotating work shifts (2/2, 3/1, 5/2) to highlight workdays and days off.'
      ),
      (
        Icons.schedule_rounded,
        'Fast time-wheel booking and personal daily checklist tasks in one timeline.'
      ),
    ],
  ),
  _GuideSlide(
    assetPath: 'assets/onboarding/guide_clients.jpg',
    tagRu: 'КЛИЕНТЫ И ОПЛАТА',
    tagEn: 'CLIENTS & PAYMENTS',
    titleRu: 'Клиенты и оплата в 1 нажатие',
    titleEn: 'Clients & 1-Tap Checkout',
    subtitleRu: 'Все визиты и оплаты без таблиц и калькулятора',
    subtitleEn: 'Track visits, retention, and payments effortlessly',
    accentColor: Color(0xFF16A34A),
    featuresRu: [
      (
        Icons.people_alt_rounded,
        'Карточки клиентов хранят историю визитов, общую выручку и список будущих записей.'
      ),
      (
        Icons.notifications_active_outlined,
        'Фильтр «Давно не были» находит клиентов, которые не заходили больше 21 дня.'
      ),
      (
        Icons.check_circle_outline_rounded,
        'Кнопка «Оплатил» сразу переводит визит в доход и пополняет выбранную вами карту.'
      ),
    ],
    featuresEn: [
      (
        Icons.people_alt_rounded,
        'Keep visit history, upcoming slots, and total revenue per client automatically.'
      ),
      (
        Icons.notifications_active_outlined,
        'Use the Dormant filter to spot clients who have not visited in 21+ days.'
      ),
      (
        Icons.check_circle_outline_rounded,
        'Tap Paid on any appointment to credit the selected card atomically in one step.'
      ),
    ],
  ),
  _GuideSlide(
    assetPath: 'assets/onboarding/guide_notes.jpg',
    tagRu: 'ЗАМЕТКИ И НАБРОСКИ',
    tagEn: 'NOTES & HANDWRITING',
    titleRu: 'Заметки текстом и от руки',
    titleEn: 'Typed Notes & Freehand Sketching',
    subtitleRu: 'Записывайте на бегу с клавиатуры или прямо пальцем',
    subtitleEn: 'Capture thoughts quickly by typing or finger drawing',
    accentColor: Color(0xFFD97706),
    featuresRu: [
      (
        Icons.edit_note_rounded,
        'Быстрый старт с главного экрана «Обзор»: кнопки «Записать текстом» и «От руки» всегда под рукой.'
      ),
      (
        Icons.draw_rounded,
        'Внутри заметки есть линованный холст с цветами и толщиной пера для рукописных записей.'
      ),
      (
        Icons.event_available_rounded,
        'Если написать в заметке даты и имена (например: «15 дек 14:00 Марина»), кнопка «В записи» перенесёт их в календарь.'
      ),
    ],
    featuresEn: [
      (
        Icons.edit_note_rounded,
        'Open a new note in 1 tap from Overview using Type or Handwrite shortcuts.'
      ),
      (
        Icons.draw_rounded,
        'Draw or handwrite freely on ruled paper with custom ink colors and brush widths.'
      ),
      (
        Icons.event_available_rounded,
        'Schedule lines written in notes can be converted into calendar bookings automatically.'
      ),
    ],
  ),
  _GuideSlide(
    assetPath: 'assets/onboarding/guide_analytics.jpg',
    tagRu: 'АНАЛИТИКА И ПРИВАТНОСТЬ',
    tagEn: 'ANALYTICS & PRIVACY',
    titleRu: 'Аналитика, бюджеты и приватность',
    titleEn: 'Analytics, Budgets & Local Privacy',
    subtitleRu: 'Полный финансовый контроль без интернета и серверов',
    subtitleEn: 'Complete financial insight stored strictly on your device',
    accentColor: Color(0xFF5856D6),
    featuresRu: [
      (
        Icons.pie_chart_rounded,
        'Вкладка «Аналитика» показывает доходы по каждому клиенту (доля, визиты, средний чек) и траты по категориям.'
      ),
      (
        Icons.track_changes_rounded,
        'Месячные бюджеты и лимиты, несколько валют с точностью до копейки и экспорт базы в JSON.'
      ),
      (
        Icons.lock_outline_rounded,
        'Все данные хранятся только локально в SQLite. Открыть эту инструкцию снова можно в Настройках.'
      ),
    ],
    featuresEn: [
      (
        Icons.pie_chart_rounded,
        'Analytics breaks down client revenue shares, average check, and monthly spending categories.'
      ),
      (
        Icons.track_changes_rounded,
        'Set monthly category budgets, track multiple currencies accurately, and export JSON backups.'
      ),
      (
        Icons.lock_outline_rounded,
        'Everything stays 100% offline on your device. Re-open this guide anytime in Settings.'
      ),
    ],
  ),
];

/// Fullscreen illustrated guide shown on first startup and accessible from Settings.
class OnboardingGuideScreen extends StatefulWidget {
  const OnboardingGuideScreen({
    required this.onFinished,
    this.isReplay = false,
    super.key,
  });

  final VoidCallback onFinished;
  final bool isReplay;

  @override
  State<OnboardingGuideScreen> createState() => _OnboardingGuideScreenState();
}

class _OnboardingGuideScreenState extends State<OnboardingGuideScreen> {
  final PageController _pageController = PageController();
  int _currentPage = 0;

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _next() {
    unawaited(HapticFeedback.lightImpact());
    if (_currentPage < _guideSlides.length - 1) {
      unawaited(
        _pageController.nextPage(
          duration: const Duration(milliseconds: 320),
          curve: Curves.easeOutCubic,
        ),
      );
    } else {
      widget.onFinished();
    }
  }

  void _previous() {
    if (_currentPage <= 0) return;
    unawaited(HapticFeedback.selectionClick());
    unawaited(
      _pageController.previousPage(
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeOutCubic,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isEn = context.isEn;
    final activeSlide = _guideSlides[_currentPage];
    final isLast = _currentPage == _guideSlides.length - 1;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 680),
            child: Column(
              children: [
                // Top navigation & progress bar
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 12, 4),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Flexible(
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color:
                                activeSlide.accentColor.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(99),
                          ),
                          child: Text(
                            '${context.tr('Гид по Капиталу', 'Kapital Guide')} · ${_currentPage + 1}/${_guideSlides.length}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: activeSlide.accentColor,
                              fontWeight: FontWeight.w800,
                              fontFeatures: AppTheme.tabularFigures,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      TextButton(
                        onPressed: () {
                          unawaited(HapticFeedback.selectionClick());
                          widget.onFinished();
                        },
                        child: Text(
                          widget.isReplay
                              ? context.tr('Закрыть', 'Close')
                              : context.tr('Пропустить', 'Skip'),
                        ),
                      ),
                    ],
                  ),
                ),

                // Main interactive illustrated pages
                Expanded(
                  child: PageView.builder(
                    controller: _pageController,
                    physics: AppTheme.scrollPhysics,
                    itemCount: _guideSlides.length,
                    onPageChanged: (index) {
                      unawaited(HapticFeedback.selectionClick());
                      setState(() => _currentPage = index);
                    },
                    itemBuilder: (context, index) {
                      final slide = _guideSlides[index];
                      return _GuidePageBody(
                        slide: slide,
                        isEn: isEn,
                      );
                    },
                  ),
                ),

                // Dots + Back / Next controls
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 14),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          for (var i = 0; i < _guideSlides.length; i++)
                            GestureDetector(
                              onTap: () {
                                unawaited(HapticFeedback.selectionClick());
                                unawaited(
                                  _pageController.animateToPage(
                                    i,
                                    duration: const Duration(milliseconds: 280),
                                    curve: Curves.easeOutCubic,
                                  ),
                                );
                              },
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 220),
                                margin:
                                    const EdgeInsets.symmetric(horizontal: 4),
                                height: 7,
                                width: _currentPage == i ? 24 : 7,
                                decoration: BoxDecoration(
                                  color: _currentPage == i
                                      ? activeSlide.accentColor
                                      : theme.colorScheme.onSurfaceVariant
                                          .withValues(alpha: 0.25),
                                  borderRadius: BorderRadius.circular(99),
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          if (_currentPage > 0) ...[
                            IconButton.filledTonal(
                              tooltip: context.tr('Назад', 'Back'),
                              onPressed: _previous,
                              style: IconButton.styleFrom(
                                minimumSize: const Size(48, 48),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                              ),
                              icon: const Icon(
                                Icons.arrow_back_ios_new_rounded,
                                size: 18,
                              ),
                            ),
                            const SizedBox(width: 10),
                          ],
                          Expanded(
                            child: FilledButton.icon(
                              onPressed: _next,
                              style: FilledButton.styleFrom(
                                backgroundColor: activeSlide.accentColor,
                                foregroundColor: Colors.white,
                                minimumSize: const Size(0, 48),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(16),
                                ),
                              ),
                              icon: Icon(
                                isLast
                                    ? Icons.check_rounded
                                    : Icons.arrow_forward_rounded,
                                size: 19,
                              ),
                              label: Text(
                                isLast
                                    ? (widget.isReplay
                                        ? context.tr('Понятно', 'Got it')
                                        : context.tr(
                                            'Начать работу',
                                            'Get Started',
                                          ))
                                    : context.tr('Далее', 'Next'),
                                style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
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

class _GuidePageBody extends StatelessWidget {
  const _GuidePageBody({
    required this.slide,
    required this.isEn,
  });

  final _GuideSlide slide;
  final bool isEn;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final features = isEn ? slide.featuresEn : slide.featuresRu;
    final tag = isEn ? slide.tagEn : slide.tagRu;
    final title = isEn ? slide.titleEn : slide.titleRu;
    final subtitle = isEn ? slide.subtitleEn : slide.subtitleRu;

    return LayoutBuilder(
      builder: (context, constraints) {
        final availableH = constraints.maxHeight;
        final imageHeight = (availableH * 0.36).clamp(150.0, 260.0);

        return SingleChildScrollView(
          physics: AppTheme.scrollPhysics,
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Editorial illustration frame
              Center(
                child: Container(
                  height: imageHeight,
                  width: imageHeight * 1.18,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(28),
                    border: Border.all(
                      color: AppTheme.hairlineColor(context),
                      width: 0.8,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: slide.accentColor.withValues(alpha: 0.12),
                        blurRadius: 24,
                        offset: const Offset(0, 10),
                      ),
                    ],
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(28),
                    child: Image.asset(
                      slide.assetPath,
                      fit: BoxFit.cover,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Section tag + title + subtitle
              Center(
                child: Text(
                  tag,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: slide.accentColor,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.0,
                  ),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                title,
                textAlign: TextAlign.center,
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w900,
                  letterSpacing: -0.4,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                subtitle,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 14),

              // Feature breakdown card ("описание что есть")
              Card(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
                  child: Column(
                    children: [
                      for (var i = 0; i < features.length; i++) ...[
                        if (i > 0)
                          Divider(
                            height: 16,
                            thickness: 0.6,
                            color: AppTheme.hairlineColor(context),
                          ),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              width: 30,
                              height: 30,
                              decoration: BoxDecoration(
                                color:
                                    slide.accentColor.withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(9),
                              ),
                              child: Icon(
                                features[i].$1,
                                size: 17,
                                color: slide.accentColor,
                              ),
                            ),
                            const SizedBox(width: 11),
                            Expanded(
                              child: Padding(
                                padding: const EdgeInsets.only(top: 2),
                                child: Text(
                                  features[i].$2,
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    height: 1.38,
                                    fontSize: 13,
                                    color: theme.colorScheme.onSurface,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
