import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../constants/svg_icons.dart';

/// 线性 SVG 图标（24 网格，1.75 描边），数据来自历史设计稿的符号定义（Lucide ISC）。
class AppIcon extends StatelessWidget {
  final String name;
  final double size;
  final Color? color;
  final double strokeWidth;

  const AppIcon(
    this.name, {
    super.key,
    this.size = 22,
    this.color,
    this.strokeWidth = 1.75,
  });

  @override
  Widget build(BuildContext context) {
    final c = color ?? IconTheme.of(context).color ?? Colors.black;
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _SvgIconPainter(name, c, strokeWidth),
      ),
    );
  }
}

class _SvgIconPainter extends CustomPainter {
  final String name;
  final Color color;
  final double strokeWidth;

  _SvgIconPainter(this.name, this.color, this.strokeWidth);

  @override
  void paint(Canvas canvas, Size size) {
    final paths = _IconCache.get(name);
    if (paths == null) return;
    final scale = size.width / 24.0;
    canvas.save();
    canvas.scale(scale);
    final stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..isAntiAlias = true;
    final fill = Paint()
      ..color = color
      ..style = PaintingStyle.fill
      ..isAntiAlias = true;
    for (final entry in paths) {
      canvas.drawPath(entry.$1, entry.$2 ? fill : stroke);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_SvgIconPainter oldDelegate) =>
      oldDelegate.name != name ||
      oldDelegate.color != color ||
      oldDelegate.strokeWidth != strokeWidth;
}

class _IconCache {
  static final Map<String, List<(Path, bool)>?> _cache = {};

  static List<(Path, bool)>? get(String name) {
    if (_cache.containsKey(name)) return _cache[name];
    final defs = kSvgIcons[name];
    if (defs == null) {
      _cache[name] = null;
      return null;
    }
    final result = <(Path, bool)>[];
    for (final def in defs) {
      try {
        final path = _SvgPathParser(def.d).parse();
        result.add((path, def.fill));
      } catch (_) {}
    }
    _cache[name] = result;
    return result;
  }
}

class _SvgPathParser {
  final List<String> _tokens;
  int _i = 0;
  late Path _path;
  double _cx = 0;
  double _cy = 0;
  double _sx = 0;
  double _sy = 0;
  double? _lastCubicCtrlX;
  double? _lastCubicCtrlY;
  double? _lastQuadCtrlX;
  double? _lastQuadCtrlY;

  _SvgPathParser(String d) : _tokens = _tokenize(d);

  static List<String> _tokenize(String d) {
    final re = RegExp(r'[a-zA-Z]|[-+]?(?:\d*\.\d+|\d+\.?)(?:[eE][-+]?\d+)?');
    return re.allMatches(d).map((m) => m.group(0)!).toList();
  }

  Path parse() {
    _path = Path();
    String? cmd;
    while (_i < _tokens.length) {
      final t = _tokens[_i];
      if (_isCommand(t)) {
        cmd = t;
        _i++;
        if (cmd == 'Z' || cmd == 'z') {
          _path.close();
          _cx = _sx;
          _cy = _sy;
          continue;
        }
      }
      if (cmd == null) break;
      _consume(cmd);
      if (cmd == 'M') cmd = 'L';
      if (cmd == 'm') cmd = 'l';
    }
    return _path;
  }

  bool _isCommand(String t) => RegExp(r'^[a-zA-Z]$').hasMatch(t);

  double _n() {
    final v = double.parse(_tokens[_i]);
    _i++;
    return v;
  }

  void _consume(String cmd) {
    switch (cmd) {
      case 'M':
      case 'm':
        final x = _n();
        final y = _n();
        if (cmd == 'm') {
          _cx += x;
          _cy += y;
        } else {
          _cx = x;
          _cy = y;
        }
        _sx = _cx;
        _sy = _cy;
        _path.moveTo(_cx, _cy);
        _lastCubicCtrlX = null;
        _lastQuadCtrlX = null;
        break;
      case 'L':
      case 'l':
        final x = _n();
        final y = _n();
        if (cmd == 'l') {
          _cx += x;
          _cy += y;
        } else {
          _cx = x;
          _cy = y;
        }
        _path.lineTo(_cx, _cy);
        _lastCubicCtrlX = null;
        _lastQuadCtrlX = null;
        break;
      case 'H':
      case 'h':
        final x = _n();
        _cx = cmd == 'h' ? _cx + x : x;
        _path.lineTo(_cx, _cy);
        _lastCubicCtrlX = null;
        _lastQuadCtrlX = null;
        break;
      case 'V':
      case 'v':
        final y = _n();
        _cy = cmd == 'v' ? _cy + y : y;
        _path.lineTo(_cx, _cy);
        _lastCubicCtrlX = null;
        _lastQuadCtrlX = null;
        break;
      case 'C':
      case 'c':
        final x1 = _n(), y1 = _n(), x2 = _n(), y2 = _n(), x = _n(), y = _n();
        final ox = cmd == 'c' ? _cx : 0.0;
        final oy = cmd == 'c' ? _cy : 0.0;
        _path.cubicTo(ox + x1, oy + y1, ox + x2, oy + y2, ox + x, oy + y);
        _lastCubicCtrlX = ox + x2;
        _lastCubicCtrlY = oy + y2;
        _cx = ox + x;
        _cy = oy + y;
        _lastQuadCtrlX = null;
        break;
      case 'S':
      case 's':
        final x2 = _n(), y2 = _n(), x = _n(), y = _n();
        final ox = cmd == 's' ? _cx : 0.0;
        final oy = cmd == 's' ? _cy : 0.0;
        final x1 = _lastCubicCtrlX != null ? _cx * 2 - _lastCubicCtrlX! : _cx;
        final y1 = _lastCubicCtrlY != null ? _cy * 2 - _lastCubicCtrlY! : _cy;
        _path.cubicTo(x1, y1, ox + x2, oy + y2, ox + x, oy + y);
        _lastCubicCtrlX = ox + x2;
        _lastCubicCtrlY = oy + y2;
        _cx = ox + x;
        _cy = oy + y;
        _lastQuadCtrlX = null;
        break;
      case 'Q':
      case 'q':
        final x1 = _n(), y1 = _n(), x = _n(), y = _n();
        final ox = cmd == 'q' ? _cx : 0.0;
        final oy = cmd == 'q' ? _cy : 0.0;
        _path.quadraticBezierTo(ox + x1, oy + y1, ox + x, oy + y);
        _lastQuadCtrlX = ox + x1;
        _lastQuadCtrlY = oy + y1;
        _cx = ox + x;
        _cy = oy + y;
        _lastCubicCtrlX = null;
        break;
      case 'T':
      case 't':
        final x = _n(), y = _n();
        final ox = cmd == 't' ? _cx : 0.0;
        final oy = cmd == 't' ? _cy : 0.0;
        final x1 = _lastQuadCtrlX != null ? _cx * 2 - _lastQuadCtrlX! : _cx;
        final y1 = _lastQuadCtrlY != null ? _cy * 2 - _lastQuadCtrlY! : _cy;
        _path.quadraticBezierTo(x1, y1, ox + x, oy + y);
        _lastQuadCtrlX = x1;
        _lastQuadCtrlY = y1;
        _cx = ox + x;
        _cy = oy + y;
        _lastCubicCtrlX = null;
        break;
      case 'A':
      case 'a':
        final rx = _n(), ry = _n(), rot = _n();
        final largeArc = _n() != 0;
        final sweep = _n() != 0;
        final x = _n(), y = _n();
        final ox = cmd == 'a' ? _cx : 0.0;
        final oy = cmd == 'a' ? _cy : 0.0;
        _arcTo(_cx, _cy, rx, ry, rot, largeArc, sweep, ox + x, oy + y);
        _cx = ox + x;
        _cy = oy + y;
        _lastCubicCtrlX = null;
        _lastQuadCtrlX = null;
        break;
      default:
        _i++;
        break;
    }
  }

  void _arcTo(double x1, double y1, double rx, double ry, double rotationDeg,
      bool largeArc, bool sweep, double x2, double y2) {
    if (rx == 0 || ry == 0 || (x1 == x2 && y1 == y2)) {
      _path.lineTo(x2, y2);
      return;
    }
    rx = rx.abs();
    ry = ry.abs();
    final phi = rotationDeg * math.pi / 180.0;
    final cosPhi = math.cos(phi);
    final sinPhi = math.sin(phi);
    final dx2 = (x1 - x2) / 2.0;
    final dy2 = (y1 - y2) / 2.0;
    final x1p = cosPhi * dx2 + sinPhi * dy2;
    final y1p = -sinPhi * dx2 + cosPhi * dy2;
    final lambda = (x1p * x1p) / (rx * rx) + (y1p * y1p) / (ry * ry);
    if (lambda > 1) {
      final s = math.sqrt(lambda);
      rx *= s;
      ry *= s;
    }
    final rx2 = rx * rx;
    final ry2 = ry * ry;
    final x1p2 = x1p * x1p;
    final y1p2 = y1p * y1p;
    var num = rx2 * ry2 - rx2 * y1p2 - ry2 * x1p2;
    final den = rx2 * y1p2 + ry2 * x1p2;
    if (num < 0) num = 0;
    var coef = den == 0 ? 0.0 : math.sqrt(num / den);
    if (largeArc == sweep) coef = -coef;
    final cxp = coef * rx * y1p / ry;
    final cyp = -coef * ry * x1p / rx;
    final cx = cosPhi * cxp - sinPhi * cyp + (x1 + x2) / 2.0;
    final cy = sinPhi * cxp + cosPhi * cyp + (y1 + y2) / 2.0;

    double vecAngle(double ux, double uy, double vx, double vy) {
      final dot = ux * vx + uy * vy;
      final len = math.sqrt((ux * ux + uy * uy) * (vx * vx + vy * vy));
      if (len == 0) return 0;
      var a = math.acos((dot / len).clamp(-1.0, 1.0));
      if (ux * vy - uy * vx < 0) a = -a;
      return a;
    }

    final ux = (x1p - cxp) / rx;
    final uy = (y1p - cyp) / ry;
    final vx = (-x1p - cxp) / rx;
    final vy = (-y1p - cyp) / ry;
    final theta1 = vecAngle(1, 0, ux, uy);
    var dTheta = vecAngle(ux, uy, vx, vy);
    if (!sweep && dTheta > 0) dTheta -= 2 * math.pi;
    if (sweep && dTheta < 0) dTheta += 2 * math.pi;

    final segments = math.max(1, (dTheta.abs() / (math.pi / 2)).ceil());
    final delta = dTheta / segments;
    final k = 4.0 / 3.0 * math.tan(delta / 4.0);
    for (var i = 0; i < segments; i++) {
      final a1 = theta1 + i * delta;
      final a2 = a1 + delta;
      final cos1 = math.cos(a1), sin1 = math.sin(a1);
      final cos2 = math.cos(a2), sin2 = math.sin(a2);
      final p1x = cx + rx * cos1 * cosPhi - ry * sin1 * sinPhi;
      final p1y = cy + rx * cos1 * sinPhi + ry * sin1 * cosPhi;
      final p2x = cx + rx * cos2 * cosPhi - ry * sin2 * sinPhi;
      final p2y = cy + rx * cos2 * sinPhi + ry * sin2 * cosPhi;
      final c1x = p1x - k * (rx * sin1 * cosPhi + ry * cos1 * sinPhi);
      final c1y = p1y - k * (rx * sin1 * sinPhi - ry * cos1 * cosPhi);
      final c2x = p2x + k * (rx * sin2 * cosPhi + ry * cos2 * sinPhi);
      final c2y = p2y + k * (rx * sin2 * sinPhi - ry * cos2 * cosPhi);
      _path.cubicTo(c1x, c1y, c2x, c2y, p2x, p2y);
    }
  }
}
