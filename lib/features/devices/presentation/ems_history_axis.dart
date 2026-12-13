// Logical x-axis labels for an air-quality history chart.
//
// Pixel placement stays in the widgets. This only decides which instants are
// labeled, and whether a label is a calendar day change.

enum EmsAxisAnchor { start, point, end }

class EmsAxisMark {
  const EmsAxisMark({
    required this.at,
    required this.label,
    required this.fraction,
    required this.dayChange,
    required this.anchor,
  });

  final DateTime at;
  final String label;

  /// Position of [at] inside the window, from 0 at the start to 1 at the end.
  final double fraction;

  /// True when this mark is a local midnight inside the open window.
  final bool dayChange;
  final EmsAxisAnchor anchor;
}

String emsAxisClockLabel(DateTime time) =>
    '${_two(time.hour)}:${_two(time.minute)}';

/// `dd.MM.` or, when [withYear] is set, `dd.MM.yyyy`.
String emsAxisDateLabel(DateTime time, {required bool withYear}) {
  final date = '${_two(time.day)}.${_two(time.month)}.';
  if (!withYear) return date;
  return '$date${time.year}';
}

/// Labels for the inclusive window from [start] to [end].
///
/// A window that stays on one calendar day is labeled with the clock only.
/// A window that crosses midnight keeps the date on the start label and adds
/// one date label per local midnight strictly inside the window. [maxDayMarks]
/// thins those midnights to an even subset that still includes the first and
/// the last midnight. The end label keeps the date only when that day has no
/// midnight mark of its own.
List<EmsAxisMark> emsWindowAxisMarks(
  DateTime start,
  DateTime end, {
  int? maxDayMarks,
}) {
  if (!end.isAfter(start)) {
    return [
      EmsAxisMark(
        at: start,
        label: emsAxisClockLabel(start),
        fraction: 0,
        dayChange: false,
        anchor: EmsAxisAnchor.start,
      ),
    ];
  }

  final spanUs = end.difference(start).inMicroseconds;
  final shown = _thinDays(_midnightsBetween(start, end), maxDayMarks);
  final multiDay = !_sameDay(start, end);
  final marks = <EmsAxisMark>[
    EmsAxisMark(
      at: start,
      label: multiDay
          ? '${emsAxisDateLabel(start, withYear: false)} ${emsAxisClockLabel(start)}'
          : emsAxisClockLabel(start),
      fraction: 0,
      dayChange: false,
      anchor: EmsAxisAnchor.start,
    ),
  ];

  var labeledYear = start.year;
  for (final midnight in shown) {
    final withYear = midnight.year != labeledYear;
    labeledYear = midnight.year;
    marks.add(
      EmsAxisMark(
        at: midnight,
        label: emsAxisDateLabel(midnight, withYear: withYear),
        fraction: _fraction(midnight, start, spanUs),
        dayChange: true,
        anchor: EmsAxisAnchor.point,
      ),
    );
  }

  final midUs = start.microsecondsSinceEpoch + spanUs ~/ 2;
  final mid = start.isUtc
      ? DateTime.fromMicrosecondsSinceEpoch(midUs, isUtc: true)
      : DateTime.fromMicrosecondsSinceEpoch(midUs);
  marks.add(
    EmsAxisMark(
      at: mid,
      label: emsAxisClockLabel(mid),
      fraction: _fraction(mid, start, spanUs),
      dayChange: false,
      anchor: EmsAxisAnchor.point,
    ),
  );

  final lastDay = shown.isEmpty ? null : shown.last;
  final endOnMarkedDay = lastDay != null && _sameDay(end, lastDay);
  final endNeedsDate = multiDay && !endOnMarkedDay;
  marks.add(
    EmsAxisMark(
      at: end,
      label: endNeedsDate
          ? '${emsAxisDateLabel(end, withYear: end.year != labeledYear)} ${emsAxisClockLabel(end)}'
          : emsAxisClockLabel(end),
      fraction: 1,
      dayChange: false,
      anchor: EmsAxisAnchor.end,
    ),
  );
  return marks;
}

String _two(int value) => value.toString().padLeft(2, '0');

bool _sameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

double _fraction(DateTime at, DateTime start, int spanUs) {
  if (spanUs <= 0) return 0;
  return (at.difference(start).inMicroseconds / spanUs).clamp(0.0, 1.0);
}

DateTime _atMidnight(DateTime time) => time.isUtc
    ? DateTime.utc(time.year, time.month, time.day)
    : DateTime(time.year, time.month, time.day);

DateTime _dayAfter(DateTime midnight) {
  final next = midnight.add(const Duration(days: 1));
  return midnight.isUtc
      ? DateTime.utc(next.year, next.month, next.day)
      : DateTime(next.year, next.month, next.day);
}

/// Local midnights strictly after [start] and strictly before [end].
List<DateTime> _midnightsBetween(DateTime start, DateTime end) {
  var cursor = _atMidnight(start);
  if (!cursor.isAfter(start)) cursor = _dayAfter(cursor);
  final marks = <DateTime>[];
  while (cursor.isBefore(end)) {
    marks.add(cursor);
    cursor = _dayAfter(cursor);
  }
  return marks;
}

/// Keeps [days] when they already fit. Otherwise picks an even subset that
/// still includes the first and last midnight. A budget of one keeps the last.
List<DateTime> _thinDays(List<DateTime> days, int? max) {
  if (max == null || days.length <= max) return days;
  if (max <= 0) return const [];
  if (max == 1) return [days.last];
  final indexes = <int>{};
  for (var i = 0; i < max; i++) {
    indexes.add((i * (days.length - 1) / (max - 1)).round());
  }
  final sorted = indexes.toList()..sort();
  return [for (final index in sorted) days[index]];
}
