import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import '../../../../core/theme/theme.dart';
import '../../../../shared/models/models.dart';
import '../../../rooms/presentation/widgets/ems_climate_widgets.dart';
import '../ems_history_axis.dart';

/// Tells a parent pan gesture to wait while a finger is reading the curve.
class EmsChartGestureGate {
  bool scrubbing = false;
  bool pan = false;

  void reset() {
    scrubbing = false;
    pan = false;
  }
}

/// Area chart for one climate series inside [windowStart] and [windowEnd].
///
/// A short tap places a readout. Holding still, then dragging, moves that
/// readout with the finger. A tap on the readout clears it.
class EmsSeriesChart extends StatefulWidget {
  const EmsSeriesChart({
    super.key,
    required this.metric,
    required this.points,
    required this.windowStart,
    required this.windowEnd,
    required this.color,
    required this.dotColor,
    this.focusAt,
    this.dayChanges = const [],
    this.probeAt,
    this.onProbe,
    this.onDoubleTap,
    this.gestureGate,
  });

  final EmsHistoryMetric metric;
  final List<EmsHistoryPoint> points;
  final DateTime windowStart;
  final DateTime windowEnd;
  final Color color;
  final Color dotColor;

  /// When set, the marker sits on the sample closest to this time.
  final DateTime? focusAt;

  /// Local midnights inside the window that the axis labels as a new day.
  final List<DateTime> dayChanges;

  /// Readout time. When [onProbe] is set, the parent owns this value.
  final DateTime? probeAt;

  /// Called with a time while scrubbing or tapping, or null to clear.
  final ValueChanged<DateTime?>? onProbe;

  /// Fraction along the plot, from the second tap of a double tap.
  final ValueChanged<double>? onDoubleTap;

  final EmsChartGestureGate? gestureGate;

  @override
  State<EmsSeriesChart> createState() => _EmsSeriesChartState();
}

class _EmsSeriesChartState extends State<EmsSeriesChart> {
  static const _hold = Duration(milliseconds: 280);
  static const _doubleTapWindow = Duration(milliseconds: 280);
  static const _clearDistance = 36.0;

  DateTime? _localProbe;
  int? _pointer;
  Offset? _down;
  bool _scrubbing = false;
  bool _moved = false;
  bool _secondTap = false;
  Offset? _latest;
  DateTime? _downAt;
  Timer? _holdTimer;
  Timer? _tapTimer;

  DateTime? get _probeAt =>
      widget.onProbe != null ? widget.probeAt : _localProbe;

  @override
  void dispose() {
    _holdTimer?.cancel();
    _tapTimer?.cancel();
    super.dispose();
  }

  void _onPointerDown(PointerDownEvent event) {
    if (_pointer != null) {
      _holdTimer?.cancel();
      _scrubbing = false;
      widget.gestureGate?.scrubbing = false;
      widget.gestureGate?.pan = false;
      return;
    }
    if (_tapTimer?.isActive ?? false) {
      _tapTimer!.cancel();
      _pointer = event.pointer;
      _down = event.localPosition;
      _secondTap = true;
      return;
    }
    _pointer = event.pointer;
    _down = event.localPosition;
    _downAt = DateTime.now();
    _moved = false;
    _scrubbing = false;
    _secondTap = false;
    widget.gestureGate?.reset();
    _holdTimer?.cancel();
    _latest = event.localPosition;
    _holdTimer = Timer(_hold, () {
      if (_pointer != event.pointer || !mounted) return;
      _beginScrub(_latest ?? event.localPosition);
    });
  }

  void _onPointerMove(PointerMoveEvent event) {
    if (event.pointer != _pointer || _secondTap) return;
    final down = _down;
    if (down == null) return;
    _latest = event.localPosition;
    if (!_scrubbing && (event.localPosition - down).distance > kTouchSlop) {
      _moved = true;
      _holdTimer?.cancel();
      final held = DateTime.now().difference(_downAt ?? DateTime.now());
      if (held >= _hold) {
        _beginScrub(event.localPosition);
      } else {
        widget.gestureGate?.pan = true;
        widget.gestureGate?.scrubbing = false;
      }
      return;
    }
    if (_scrubbing) _scrubAt(event.localPosition);
  }

  void _onPointerUp(PointerUpEvent event) {
    if (event.pointer != _pointer) return;
    final down = _down;
    final scrubbing = _scrubbing;
    final moved = _moved;
    final secondTap = _secondTap;
    _pointer = null;
    _down = null;
    _holdTimer?.cancel();
    _scrubbing = false;
    _secondTap = false;
    widget.gestureGate?.scrubbing = false;
    if (down == null) return;
    if (secondTap) {
      final fraction = _fractionAt(event.localPosition);
      if (fraction != null) widget.onDoubleTap?.call(fraction);
      if (widget.onDoubleTap == null) _handleTap(event.localPosition);
      return;
    }
    if (scrubbing) return;
    if (moved || (event.localPosition - down).distance > kTouchSlop) return;
    _tapTimer?.cancel();
    _tapTimer = Timer(_doubleTapWindow, () {
      if (!mounted) return;
      _handleTap(event.localPosition);
    });
  }

  void _onPointerCancel(PointerCancelEvent event) {
    if (event.pointer != _pointer) return;
    _pointer = null;
    _down = null;
    _holdTimer?.cancel();
    _scrubbing = false;
    _secondTap = false;
    widget.gestureGate?.reset();
  }

  void _beginScrub(Offset local) {
    _scrubbing = true;
    _holdTimer?.cancel();
    widget.gestureGate?.scrubbing = true;
    widget.gestureGate?.pan = false;
    _scrubAt(local);
  }

  void _scrubAt(Offset local) {
    final time = _timeAt(local);
    if (time != null) _setProbe(time);
  }

  void _handleTap(Offset local) {
    final time = _timeAt(local);
    if (time == null) return;
    final current = _probeAt;
    if (current != null && _isOnProbe(local, current)) {
      _setProbe(null);
      return;
    }
    _setProbe(time);
  }

  void _setProbe(DateTime? at) {
    final callback = widget.onProbe;
    if (callback != null) {
      callback(at);
      return;
    }
    setState(() => _localProbe = at);
  }

  bool _isOnProbe(Offset local, DateTime probe) {
    final box = context.findRenderObject() as RenderBox?;
    if (box == null || !box.hasSize) return false;
    final plot = _plotRect(box.size);
    final span = widget.windowEnd.difference(widget.windowStart).inMicroseconds;
    if (span <= 0 || plot.width <= 0) return false;
    final fraction = probe.difference(widget.windowStart).inMicroseconds / span;
    final x = plot.left + fraction.clamp(0.0, 1.0) * plot.width;
    return (local.dx - x).abs() <= _clearDistance;
  }

  double? _fractionAt(Offset local) {
    final box = context.findRenderObject() as RenderBox?;
    if (box == null || !box.hasSize) return null;
    final plot = _plotRect(box.size);
    if (plot.width <= 0) return null;
    return ((local.dx - plot.left) / plot.width).clamp(0.0, 1.0);
  }

  DateTime? _timeAt(Offset local) {
    final fraction = _fractionAt(local);
    if (fraction == null) return null;
    final span = widget.windowEnd.difference(widget.windowStart).inMicroseconds;
    if (span <= 0) return null;
    final micros =
        widget.windowStart.microsecondsSinceEpoch + (span * fraction).round();
    return widget.windowStart.isUtc
        ? DateTime.fromMicrosecondsSinceEpoch(micros, isUtc: true)
        : DateTime.fromMicrosecondsSinceEpoch(micros);
  }

  @override
  Widget build(BuildContext context) {
    final spanUs = widget.windowEnd
        .difference(widget.windowStart)
        .inMicroseconds;
    final plotted = spanUs <= 0
        ? const _PlottedSeries.empty()
        : _samples(spanUs);
    final samples = plotted.samples;
    final gapFraction = spanUs <= 0
        ? 1.0
        : const Duration(minutes: 30).inMicroseconds / spanUs;
    final probe = _probeMark(samples);
    final dayFractions = <double>[
      for (final at in widget.dayChanges)
        if (spanUs > 0)
          (at.difference(widget.windowStart).inMicroseconds / spanUs).clamp(
            0.0,
            1.0,
          ),
    ];
    return Listener(
      behavior: HitTestBehavior.opaque,
      onPointerDown: _onPointerDown,
      onPointerMove: _onPointerMove,
      onPointerUp: _onPointerUp,
      onPointerCancel: _onPointerCancel,
      child: CustomPaint(
        painter: _SeriesChartPainter(
          samples: samples,
          color: widget.color,
          dotColor: widget.dotColor,
          gapFraction: gapFraction,
          probeColor: context.colors.onSurface,
          probeBackground: context.colors.surface,
          probe: probe,
          dayFractions: dayFractions,
          guideColor: context.colors.onSurfaceVariant.withValues(alpha: 0.45),
          minValue: plotted.minValue,
          maxValue: plotted.maxValue,
          bands: _qualityBands(context),
        ),
        child: const SizedBox.expand(),
      ),
    );
  }

  List<_QualityBand> _qualityBands(BuildContext context) {
    if (widget.metric != EmsHistoryMetric.aqi) return const [];
    Color tone(EmsAirQuality quality) =>
        emsAirQualityColor(context, quality).withValues(alpha: 0.16);
    return [
      _QualityBand(0, 50, tone(EmsAirQuality.excellent)),
      _QualityBand(50, 100, tone(EmsAirQuality.good)),
      _QualityBand(100, 150, tone(EmsAirQuality.light)),
      _QualityBand(150, 200, tone(EmsAirQuality.moderate)),
      _QualityBand(200, 250, tone(EmsAirQuality.heavy)),
      _QualityBand(250, 350, tone(EmsAirQuality.severe)),
      _QualityBand(350, 500, tone(EmsAirQuality.extreme)),
    ];
  }

  _ProbeMark? _probeMark(List<_Sample> samples) {
    final probeAt = _probeAt;
    if (probeAt == null || samples.isEmpty) return null;
    if (probeAt.isBefore(widget.windowStart) ||
        probeAt.isAfter(widget.windowEnd)) {
      return null;
    }
    var nearest = samples.first;
    var bestDelta = nearest.at.difference(probeAt).inMicroseconds.abs();
    for (final sample in samples.skip(1)) {
      final delta = sample.at.difference(probeAt).inMicroseconds.abs();
      if (delta < bestDelta) {
        nearest = sample;
        bestDelta = delta;
      }
    }
    final span = widget.windowEnd.difference(widget.windowStart).inMicroseconds;
    if (span <= 0) return null;
    final fraction =
        probeAt.difference(widget.windowStart).inMicroseconds / span;
    final withYear = probeAt.year != widget.windowStart.year;
    return _ProbeMark(
      x: fraction.clamp(0.0, 1.0),
      y: nearest.y,
      label:
          '${emsAxisDateLabel(probeAt, withYear: withYear)} '
          '${emsAxisClockLabel(probeAt)} · ${nearest.label}',
    );
  }

  _PlottedSeries _samples([int? spanUs]) {
    final span =
        spanUs ??
        widget.windowEnd.difference(widget.windowStart).inMicroseconds;
    if (span <= 0) return const _PlottedSeries.empty();
    final values = <(DateTime, double)>[];
    for (final point in widget.points) {
      if (point.loggedAt.isBefore(widget.windowStart)) continue;
      if (point.loggedAt.isAfter(widget.windowEnd)) continue;
      final value = point.valueFor(widget.metric);
      if (value == null) continue;
      values.add((point.loggedAt, value));
    }
    if (values.isEmpty) return const _PlottedSeries.empty();

    var minValue = values.first.$2;
    var maxValue = values.first.$2;
    for (final sample in values) {
      if (sample.$2 < minValue) minValue = sample.$2;
      if (sample.$2 > maxValue) maxValue = sample.$2;
    }
    final range = maxValue - minValue;
    if (range < 0.01) {
      minValue -= 1;
      maxValue += 1;
    } else {
      final pad = range * 0.14;
      minValue -= pad;
      maxValue += pad;
    }
    final valueSpan = maxValue - minValue;

    var focusIndex = -1;
    final focus = widget.focusAt;
    if (focus != null) {
      var bestDelta = 1 << 62;
      for (var i = 0; i < values.length; i++) {
        final delta = values[i].$1.difference(focus).inMicroseconds.abs();
        if (delta < bestDelta) {
          bestDelta = delta;
          focusIndex = i;
        }
      }
      if (bestDelta > const Duration(minutes: 2).inMicroseconds) {
        focusIndex = -1;
      }
    }

    return _PlottedSeries(
      minValue: minValue,
      maxValue: maxValue,
      samples: [
        for (var i = 0; i < values.length; i++)
          _Sample(
            x:
                values[i].$1.difference(widget.windowStart).inMicroseconds /
                span,
            y: (1 - (values[i].$2 - minValue) / valueSpan).clamp(0, 1),
            at: values[i].$1,
            label: formatEmsHistoryValue(widget.metric, values[i].$2),
            focused: i == focusIndex,
          ),
      ],
    );
  }
}

class _Sample {
  const _Sample({
    required this.x,
    required this.y,
    required this.at,
    required this.label,
    this.focused = false,
  });

  final double x;
  final double y;
  final DateTime at;
  final String label;
  final bool focused;
}

class _PlottedSeries {
  const _PlottedSeries({
    required this.samples,
    required this.minValue,
    required this.maxValue,
  });

  const _PlottedSeries.empty() : samples = const [], minValue = 0, maxValue = 1;

  final List<_Sample> samples;
  final double minValue;
  final double maxValue;
}

class _ProbeMark {
  const _ProbeMark({required this.x, required this.y, required this.label});

  final double x;
  final double y;
  final String label;
}

class _QualityBand {
  const _QualityBand(this.min, this.max, this.color);

  final double min;
  final double max;
  final Color color;
}

const emsChartPlotLeft = 4.0;
const emsChartPlotTop = 12.0;
const emsChartPlotRightInset = 8.0;
const emsChartPlotBottomInset = 8.0;

/// X position of [fraction] (0 at the window start, 1 at the end) in a chart
/// of [width]. Shared with the axis labels so a day mark sits on its guide.
double emsChartPlotX(double width, double fraction) {
  final plotWidth = width - emsChartPlotLeft - emsChartPlotRightInset;
  if (plotWidth <= 0) return emsChartPlotLeft;
  return emsChartPlotLeft + fraction.clamp(0.0, 1.0) * plotWidth;
}

bool _sameFractions(List<double> a, List<double> b) {
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}

Rect _plotRect(Size size) {
  return Rect.fromLTWH(
    emsChartPlotLeft,
    emsChartPlotTop,
    size.width - emsChartPlotLeft - emsChartPlotRightInset,
    size.height - emsChartPlotTop - emsChartPlotBottomInset,
  );
}

class _SeriesChartPainter extends CustomPainter {
  _SeriesChartPainter({
    required this.samples,
    required this.color,
    required this.dotColor,
    required this.gapFraction,
    required this.probeColor,
    required this.probeBackground,
    required this.probe,
    required this.dayFractions,
    required this.guideColor,
    required this.minValue,
    required this.maxValue,
    required this.bands,
  });

  final List<_Sample> samples;
  final Color color;
  final Color dotColor;
  final double gapFraction;
  final Color probeColor;
  final Color probeBackground;
  final _ProbeMark? probe;
  final List<double> dayFractions;
  final Color guideColor;
  final double minValue;
  final double maxValue;
  final List<_QualityBand> bands;

  @override
  void paint(Canvas canvas, Size size) {
    final plot = _plotRect(size);
    if (plot.width <= 0 || plot.height <= 0) return;
    _drawQualityBands(canvas, plot);
    _drawDayGuides(canvas, plot);
    if (samples.isEmpty) return;
    final pixels = [
      for (final sample in samples)
        Offset(
          plot.left + sample.x.clamp(0, 1) * plot.width,
          plot.top + sample.y * plot.height,
        ),
    ];

    final segments = <List<Offset>>[];
    var current = <Offset>[pixels.first];
    for (var i = 1; i < pixels.length; i++) {
      if (samples[i].x - samples[i - 1].x > gapFraction) {
        segments.add(current);
        current = [pixels[i]];
      } else {
        current.add(pixels[i]);
      }
    }
    segments.add(current);

    for (final segment in segments) {
      _drawSegment(canvas, segment, plot, color);
    }

    final focusIndex = samples.indexWhere((sample) => sample.focused);
    final dot = focusIndex >= 0 ? pixels[focusIndex] : pixels.last;
    if (focusIndex >= 0) {
      canvas.drawLine(
        Offset(dot.dx, plot.top),
        Offset(dot.dx, plot.bottom),
        Paint()
          ..color = color.withValues(alpha: 0.35)
          ..strokeWidth = 1.5,
      );
    }
    _drawDot(canvas, dot, color);
    final selected = probe;
    if (selected == null) return;
    _drawProbe(
      canvas,
      Offset(
        plot.left + selected.x.clamp(0.0, 1.0) * plot.width,
        plot.top + selected.y.clamp(0.0, 1.0) * plot.height,
      ),
      plot,
      selected.label,
    );
  }

  void _drawQualityBands(Canvas canvas, Rect plot) {
    if (bands.isEmpty) return;
    final span = maxValue - minValue;
    if (span <= 0) return;
    for (final band in bands) {
      final top = plot.top + (1 - (band.max - minValue) / span) * plot.height;
      final bottom =
          plot.top + (1 - (band.min - minValue) / span) * plot.height;
      final rect = Rect.fromLTRB(
        plot.left,
        top.clamp(plot.top, plot.bottom),
        plot.right,
        bottom.clamp(plot.top, plot.bottom),
      );
      if (rect.height < 1) continue;
      canvas.drawRect(rect, Paint()..color = band.color);
    }
  }

  void _drawDayGuides(Canvas canvas, Rect plot) {
    if (dayFractions.isEmpty) return;
    final paint = Paint()
      ..color = guideColor
      ..strokeWidth = 1;
    for (final fraction in dayFractions) {
      final x = plot.left + fraction.clamp(0.0, 1.0) * plot.width;
      canvas.drawLine(Offset(x, plot.top), Offset(x, plot.bottom), paint);
    }
  }

  void _drawProbe(Canvas canvas, Offset point, Rect plot, String text) {
    canvas.drawLine(
      Offset(point.dx, plot.top),
      Offset(point.dx, plot.bottom),
      Paint()
        ..color = probeColor
        ..strokeWidth = 1.75,
    );
    _drawDot(canvas, point, probeColor);

    final label = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          color: probeColor,
          fontSize: 14,
          fontWeight: FontWeight.w700,
        ),
      ),
      textDirection: TextDirection.ltr,
      maxLines: 1,
    )..layout();

    const pad = 6.0;
    final chipWidth = label.width + pad * 2;
    final chipHeight = label.height + pad * 2;
    var left = point.dx - chipWidth / 2;
    var top = plot.top;
    if (left + chipWidth > plot.right) left = plot.right - chipWidth;
    if (left < plot.left) left = plot.left;
    if (top + chipHeight > point.dy - 8) {
      top = point.dy - chipHeight - 8;
    }
    if (top < plot.top) top = plot.top;

    final chip = RRect.fromRectAndRadius(
      Rect.fromLTWH(left, top, chipWidth, chipHeight),
      const Radius.circular(6),
    );
    canvas.drawRRect(chip, Paint()..color = probeBackground);
    canvas.drawRRect(
      chip,
      Paint()
        ..color = probeColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1,
    );
    label.paint(canvas, Offset(left + pad, top + pad));
  }

  void _drawSegment(
    Canvas canvas,
    List<Offset> points,
    Rect plot,
    Color color,
  ) {
    if (points.length < 2) return;
    final path = Path()..moveTo(points.first.dx, points.first.dy);
    for (var i = 1; i < points.length; i++) {
      final previous = points[i - 1];
      final current = points[i];
      final midX = (previous.dx + current.dx) / 2;
      final midY = (previous.dy + current.dy) / 2;
      path.quadraticBezierTo(previous.dx, previous.dy, midX, midY);
    }
    path.lineTo(points.last.dx, points.last.dy);

    final fill = Path.from(path)
      ..lineTo(points.last.dx, plot.bottom)
      ..lineTo(points.first.dx, plot.bottom)
      ..close();
    canvas.drawPath(
      fill,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            color.withValues(alpha: 0.28),
            color.withValues(alpha: 0.02),
          ],
        ).createShader(plot),
    );
    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  void _drawDot(Canvas canvas, Offset point, Color color) {
    canvas.drawCircle(point, 5.5, Paint()..color = color);
    canvas.drawCircle(point, 3.2, Paint()..color = dotColor);
  }

  @override
  bool shouldRepaint(covariant _SeriesChartPainter oldDelegate) {
    return oldDelegate.color != color ||
        oldDelegate.dotColor != dotColor ||
        oldDelegate.gapFraction != gapFraction ||
        oldDelegate.probeColor != probeColor ||
        oldDelegate.probeBackground != probeBackground ||
        oldDelegate.probe?.x != probe?.x ||
        oldDelegate.probe?.y != probe?.y ||
        oldDelegate.probe?.label != probe?.label ||
        oldDelegate.minValue != minValue ||
        oldDelegate.maxValue != maxValue ||
        oldDelegate.bands.length != bands.length ||
        oldDelegate.guideColor != guideColor ||
        !_sameFractions(oldDelegate.dayFractions, dayFractions) ||
        oldDelegate.samples != samples;
  }
}
