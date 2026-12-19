import 'package:equatable/equatable.dart';

class ParsedScheduleEntry extends Equatable {
  const ParsedScheduleEntry({
    required this.clientName,
    required this.scheduledAt,
    this.note,
    this.isPersonal = false,
  });

  final String clientName;
  final DateTime scheduledAt;
  final String? note;
  final bool isPersonal;

  @override
  List<Object?> get props => [clientName, scheduledAt, note, isPersonal];
}

/// Parses freehand schedule notes like:
/// "1 декабр 12.00 врач 14.00 марина 17.00 геля"
/// or "14 декабря 11 00 ирина" or "25.12 16:00 Полина".
class ParseScheduleNotesUseCase {
  const ParseScheduleNotesUseCase();

  static const _personalKeywords = <String>{
    'врач',
    'доктор',
    'зубы',
    'стоматолог',
    'поликлиника',
    'анализы',
    'парикмахер',
    'др',
  };

  static final _monthPrefixes = <(String, int)>[
    ('январ', 1),
    ('янв', 1),
    ('jan', 1),
    ('феврал', 2),
    ('фев', 2),
    ('feb', 2),
    ('март', 3),
    ('мар', 3),
    ('mar', 3),
    ('апрел', 4),
    ('апр', 4),
    ('apr', 4),
    ('мая', 5),
    ('май', 5),
    ('may', 5),
    ('июн', 6),
    ('jun', 6),
    ('июл', 7),
    ('jul', 7),
    ('август', 8),
    ('авг', 8),
    ('aug', 8),
    ('сентябр', 9),
    ('сен', 9),
    ('sep', 9),
    ('октябр', 10),
    ('окт', 10),
    ('oct', 10),
    ('ноябр', 11),
    ('ноя', 11),
    ('nov', 11),
    ('декабр', 12),
    ('дек', 12),
    ('dec', 12),
  ];

  static final RegExp _numericDatePrefix = RegExp(
    r'^\s*(\d{1,2})\.(\d{1,2})(?:\.(\d{2,4}))?(?:\s+|$)',
  );

  static final RegExp _namedDatePrefix = RegExp(
    r'^\s*(\d{1,2})\s+([а-яА-ЯёЁa-zA-Z]+)(?:\s+(\d{4}))?(?:\s+|$)',
  );

  static final RegExp _timePattern = RegExp(
    r'(?:^|[\s,;])([01]?\d|2[0-3])(?:[:.]|\s+)([0-5]\d)(?=\s|,|;|-|–|—|$)',
  );

  static final RegExp _monthHeader = RegExp(
    r'^\s*([а-яА-ЯёЁa-zA-Z]+)(?:\s+(\d{4}))?\s*$',
  );

  List<ParsedScheduleEntry> parse(
    String rawText, {
    DateTime? referenceDate,
  }) {
    final now = referenceDate ?? DateTime.now();
    var currentYear = now.year;
    var currentMonth = now.month;
    DateTime? activeDay;

    final result = <ParsedScheduleEntry>[];

    for (final rawLine in rawText.split('\n')) {
      final line = rawLine.trim();
      if (line.isEmpty) continue;

      final headerMatch = _monthHeader.firstMatch(line);
      if (headerMatch != null) {
        final maybeMonth = _matchMonth(headerMatch.group(1)!);
        if (maybeMonth != null) {
          currentMonth = maybeMonth;
          final yearStr = headerMatch.group(2);
          if (yearStr != null) {
            currentYear = int.tryParse(yearStr) ?? currentYear;
          }
          continue;
        }
      }

      var rest = line;
      final numMatch = _numericDatePrefix.firstMatch(line);
      if (numMatch != null) {
        final day = int.tryParse(numMatch.group(1)!);
        final month = int.tryParse(numMatch.group(2)!);
        final yearRaw = numMatch.group(3);
        if (day != null && month != null && month >= 1 && month <= 12 && day >= 1 && day <= 31) {
          currentMonth = month;
          if (yearRaw != null) {
            final parsedYear = int.tryParse(yearRaw);
            if (parsedYear != null) {
              currentYear = parsedYear < 100 ? 2000 + parsedYear : parsedYear;
            }
          }
          activeDay = DateTime(currentYear, currentMonth, day);
          rest = line.substring(numMatch.end).trim();
        }
      } else {
        final namedMatch = _namedDatePrefix.firstMatch(line);
        if (namedMatch != null) {
          final day = int.tryParse(namedMatch.group(1)!);
          final month = _matchMonth(namedMatch.group(2)!);
          if (day != null && month != null && day >= 1 && day <= 31) {
            currentMonth = month;
            final yearRaw = namedMatch.group(3);
            if (yearRaw != null) {
              currentYear = int.tryParse(yearRaw) ?? currentYear;
            }
            activeDay = DateTime(currentYear, currentMonth, day);
            rest = line.substring(namedMatch.end).trim();
          }
        }
      }

      final dayContext = activeDay ?? DateTime(now.year, now.month, now.day);
      final timeMatches = _timePattern.allMatches(rest).toList();
      if (timeMatches.isEmpty) continue;

      for (var i = 0; i < timeMatches.length; i++) {
        final m = timeMatches[i];
        final hour = int.parse(m.group(1)!);
        final minute = int.parse(m.group(2)!);
        final labelStart = m.end;
        final labelEnd =
            i + 1 < timeMatches.length ? timeMatches[i + 1].start : rest.length;
        final rawLabel = rest.substring(labelStart, labelEnd).trim();
        final cleaned = _cleanLabel(rawLabel);
        if (cleaned.isEmpty) continue;

        final lower = cleaned.toLowerCase();
        final firstWord = lower.split(RegExp(r'\s+')).first;
        final isPersonal = _personalKeywords.contains(firstWord);
        final formattedName = _capitalizeFirst(cleaned);

        result.add(
          ParsedScheduleEntry(
            clientName: formattedName,
            scheduledAt: DateTime(
              dayContext.year,
              dayContext.month,
              dayContext.day,
              hour,
              minute,
            ),
            note: isPersonal ? cleaned : null,
            isPersonal: isPersonal,
          ),
        );
      }
    }

    return result;
  }

  int? _matchMonth(String word) {
    final lower = word.toLowerCase();
    for (final pair in _monthPrefixes) {
      if (lower.startsWith(pair.$1)) return pair.$2;
    }
    return null;
  }

  String _cleanLabel(String value) {
    var v = value.replaceAll(RegExp(r'^[,;\-–—]+|[,;\-–—]+$'), '').trim();
    v = v.replaceAll(RegExp(r'\s+'), ' ');
    return v;
  }

  String _capitalizeFirst(String text) {
    if (text.isEmpty) return text;
    return '${text.substring(0, 1).toUpperCase()}${text.substring(1)}';
  }
}
