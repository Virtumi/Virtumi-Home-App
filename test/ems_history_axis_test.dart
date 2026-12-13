import 'package:flutter_test/flutter_test.dart';
import 'package:virtumi_home/features/devices/presentation/ems_history_axis.dart';

void main() {
  List<EmsAxisMark> daysOf(List<EmsAxisMark> marks) =>
      marks.where((mark) => mark.dayChange).toList();

  test('same calendar day shows only clock labels', () {
    final marks = emsWindowAxisMarks(
      DateTime(2026, 12, 4, 8),
      DateTime(2026, 12, 4, 18),
    );

    expect(marks.map((mark) => mark.label), ['08:00', '13:00', '18:00']);
    expect(marks.every((mark) => !mark.dayChange), isTrue);
    expect(marks.first.anchor, EmsAxisAnchor.start);
    expect(marks.last.anchor, EmsAxisAnchor.end);
  });

  test('multi-day window dates the start and each midnight', () {
    final marks = emsWindowAxisMarks(
      DateTime(2026, 12, 1, 18, 12),
      DateTime(2026, 12, 4, 18, 12),
    );

    expect(marks.first.label, '01.12. 18:12');
    expect(daysOf(marks).map((mark) => mark.label), [
      '02.12.',
      '03.12.',
      '04.12.',
    ]);
    expect(daysOf(marks).map((mark) => mark.at), [
      DateTime(2026, 12, 2),
      DateTime(2026, 12, 3),
      DateTime(2026, 12, 4),
    ]);
    expect(marks.last.label, '18:12');
    expect(
      marks
          .where(
            (mark) => !mark.dayChange && mark.anchor == EmsAxisAnchor.point,
          )
          .single
          .label,
      '06:12',
    );
  });

  test('a window shorter than 24 hours still marks the crossed midnight', () {
    final marks = emsWindowAxisMarks(
      DateTime(2026, 12, 1, 22),
      DateTime(2026, 12, 2, 2),
    );

    expect(marks.first.label, '01.12. 22:00');
    expect(daysOf(marks).map((mark) => mark.label), ['02.12.']);
    expect(marks.last.label, '02:00');
  });

  test('year change is written on the first label of the new year', () {
    final marks = emsWindowAxisMarks(
      DateTime(2026, 12, 31, 22),
      DateTime(2027, 1, 2, 10),
    );

    expect(marks.first.label, '31.12. 22:00');
    expect(daysOf(marks).map((mark) => mark.label), ['01.01.2027', '02.01.']);
    expect(marks.last.label, '10:00');
  });

  test('end on an unmarked day keeps its date', () {
    final marks = emsWindowAxisMarks(
      DateTime(2026, 12, 1, 18),
      DateTime(2026, 12, 3),
    );

    expect(daysOf(marks).map((mark) => mark.label), ['02.12.']);
    expect(marks.last.label, '03.12. 00:00');
  });

  test('too many midnights are thinned evenly and keep both ends', () {
    final marks = emsWindowAxisMarks(
      DateTime(2026, 1, 1, 12),
      DateTime(2026, 1, 15, 12),
      maxDayMarks: 4,
    );
    final days = daysOf(marks);

    expect(days, hasLength(4));
    expect(days.first.at, DateTime(2026, 1, 2));
    expect(days.last.at, DateTime(2026, 1, 15));
    expect(days.map((mark) => mark.at), [
      DateTime(2026, 1, 2),
      DateTime(2026, 1, 6),
      DateTime(2026, 1, 11),
      DateTime(2026, 1, 15),
    ]);
  });

  test('a day budget of zero leaves the closing date on the end label', () {
    final marks = emsWindowAxisMarks(
      DateTime(2026, 12, 1, 18, 12),
      DateTime(2026, 12, 4, 18, 12),
      maxDayMarks: 0,
    );

    expect(marks.where((mark) => mark.dayChange), isEmpty);
    expect(marks.first.label, '01.12. 18:12');
    expect(marks.last.label, '04.12. 18:12');
  });
}
