import 'dart:math';
import 'package:flutter/material.dart';
import 'fcore.dart';

const ftOrange = Color(0xFFFF7A1A);
const _ftIcon = Color(0xFFD1D4DC);
const _rowText = Color(0xFFE6E8ED);
const _panelBg = Color(0xFF181B22);
const _starOn = Color(0xFFFFA928);

// sec: null = header nahi, '' = sirf line, 'NAAM' = section ka naam
class TDef {
  final String id, label, ik;
  final String? sec;
  const TDef(this.id, this.label, this.ik, [this.sec]);
}

const List<List<TDef>> toolGroups = [
  [
    TDef('cursor', 'Cross', 'cross'),
    TDef('eraser', 'Eraser', 'eraser', ''),
  ],
  [
    TDef('trend', 'Trend Line', 'trend'),
    TDef('ray', 'Ray', 'ray'),
    TDef('extline', 'Extended Line', 'extline'),
    TDef('hline', 'Horizontal Line', 'hline'),
    TDef('hray', 'Horizontal Ray', 'hray'),
    TDef('vline', 'Vertical Line', 'vline'),
    TDef('crossline', 'Cross Line', 'crossline'),
    TDef('channel', 'Parallel Channel', 'channel', 'CHANNELS'),
  ],
  [
    TDef('fib', 'Fib Retracement', 'fibret', 'FIBONACCI'),
    TDef('fibext', 'Trend-Based Fib Extension', 'fibext'),
    TDef('fibchan', 'Fib Channel', 'fibchan'),
  ],
  [
    TDef('xabcd', 'XABCD Pattern', 'xabcd', 'PATTERNS'),
    TDef('abcd', 'ABCD Pattern', 'abcd'),
    TDef('elliott', 'Elliott Impulse Wave (12345)', 'elliott', 'ELLIOTT WAVES'),
  ],
  [
    TDef('longpos', 'Long Position', 'longpos', 'PROJECTION'),
    TDef('shortpos', 'Short Position', 'shortpos'),
  ],
  [
    TDef('brush', 'Brush', 'brush', 'BRUSHES'),
    TDef('hl', 'Highlighter', 'hl'),
    TDef('arrowmarker', 'Arrow Marker', 'arrowmarker', 'ARROWS'),
    TDef('arrow', 'Arrow', 'arrow'),
    TDef('arrup', 'Arrow Mark Up', 'arrup'),
    TDef('arrdn', 'Arrow Mark Down', 'arrdn'),
    TDef('arrlf', 'Arrow Mark Left', 'arrlf'),
    TDef('arrrt', 'Arrow Mark Right', 'arrrt'),
    TDef('rect', 'Rectangle', 'rect', 'SHAPES'),
    TDef('path', 'Path', 'path'),
    TDef('circle', 'Circle', 'circle'),
    TDef('ellipse', 'Ellipse', 'ellipse'),
  ],
  [
    TDef('text', 'Text', 'text', 'TEXT & NOTES'),
    TDef('note', 'Note', 'note'),
    TDef('pnote', 'Price Note', 'pnote'),
    TDef('pin', 'Pin', 'pin'),
    TDef('comment', 'Comment', 'comment'),
  ],
  [TDef('emoji', 'Emoji', 'emoji')],
  [TDef('measure', 'Measure', 'ruler')],
];

const _dragIds = {
  'trend',
  'ray',
  'extline',
  'channel',
  'fib',
  'fibext',
  'fibchan',
  'longpos',
  'shortpos',
  'measure',
  'brush',
  'hl',
  'arrowmarker',
  'arrow',
  'rect',
  'circle',
  'ellipse'
};
const _tapIds = {
  'hline',
  'hray',
  'vline',
  'crossline',
  'text',
  'note',
  'pnote',
  'pin',
  'comment',
  'emoji',
  'arrup',
  'arrdn',
  'arrlf',
  'arrrt',
  'eraser',
  'xabcd',
  'abcd',
  'elliott',
  'path'
};

bool isDragTool(String t) => _dragIds.contains(t);
bool isTapTool(String t) => _tapIds.contains(t);

// kitne tap me drawing poori: 0 = single tap tool, -1 = jab tak aakhri point par dubara tap na ho
int multiPoints(String t) => t == 'xabcd'
    ? 5
    : t == 'abcd'
        ? 4
        : t == 'elliott'
            ? 6
            : t == 'path'
                ? -1
                : 0;

List<TDef> get allTools => [for (final g in toolGroups) ...g];

String toolLabel(String kind) {
  if (kind.startsWith('text:')) return 'Text "${kind.substring(5)}"';
  if (kind.startsWith('note:')) return 'Note "${kind.substring(5)}"';
  if (kind.startsWith('cmt:')) return 'Comment "${kind.substring(4)}"';
  if (kind.startsWith('pin:')) return 'Pin';
  if (kind.startsWith('emoji:')) return 'Emoji ${kind.substring(6)}';
  for (final t in allTools) {
    if (t.id == kind) return t.label;
  }
  return kind;
}

BoxDecoration _panel() => BoxDecoration(
      gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF23262E), Color(0xFF1A1D24)]),
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: const Color(0x24FFFFFF)),
      boxShadow: const [
        BoxShadow(color: Color(0xB3000000), blurRadius: 18, offset: Offset(0, 6))
      ],
    );

Widget tvIcon(String k, Color c, {double size = 26, bool alt = false}) =>
    SizedBox(
        width: size,
        height: size,
        child: CustomPaint(painter: _TvIcon(k, c, alt)));

class _TvIcon extends CustomPainter {
  final String k;
  final Color c;
  final bool alt;
  _TvIcon(this.k, this.c, this.alt);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 28);
    final p = Paint()
      ..color = c
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.7
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final fill = Paint()..color = c;
    void ring(double x, double y, [double r = 2.5]) =>
        canvas.drawCircle(Offset(x, y), r, p);
    void ln(double a, double b, double c2, double d) =>
        canvas.drawLine(Offset(a, b), Offset(c2, d), p);
    void poly(List<double> v, {bool close = false}) {
      final path = Path()..moveTo(v[0], v[1]);
      for (var i = 2; i + 1 < v.length; i += 2) {
        path.lineTo(v[i], v[i + 1]);
      }
      if (close) path.close();
      canvas.drawPath(path, p);
    }

    void nodes(List<double> v, [double r = 2.3]) {
      for (var i = 0; i + 1 < v.length; i += 2) {
        canvas.drawCircle(Offset(v[i], v[i + 1]), r, Paint()..color = _panelBg);
        canvas.drawCircle(Offset(v[i], v[i + 1]), r, p);
      }
    }

    void txt(String s, double x, double y, double fs) {
      final tp = TextPainter(
          text: TextSpan(
              text: s,
              style: TextStyle(
                  color: c, fontSize: fs, fontWeight: FontWeight.w700)),
          textDirection: TextDirection.ltr)
        ..layout();
      tp.paint(canvas, Offset(x - tp.width / 2, y - tp.height / 2));
    }

    switch (k) {
      case 'cross':
        ln(14, 2, 14, 10);
        ln(14, 18, 14, 26);
        ln(2, 14, 10, 14);
        ln(18, 14, 26, 14);
        break;
      case 'eraser':
        canvas.save();
        canvas.translate(14, 14);
        canvas.rotate(-0.72);
        canvas.drawRRect(
            RRect.fromRectAndRadius(
                const Rect.fromLTRB(-10, -5.5, 10, 5.5), const Radius.circular(2.5)),
            p);
        canvas.drawLine(const Offset(-2.5, -5.5), const Offset(-2.5, 5.5), p);
        canvas.restore();
        break;
      case 'trend':
        ring(5, 23, 3);
        ring(23, 5, 3);
        ln(7.2, 20.8, 20.8, 7.2);
        break;
      case 'ray':
        ring(5, 23, 2.6);
        ring(12.5, 15.5, 2.6);
        ln(7, 21, 10.7, 17.3);
        ln(14.3, 13.7, 25, 3);
        break;
      case 'extline':
        ring(10, 18, 2.6);
        ring(18, 10, 2.6);
        ln(3, 25, 8.1, 19.9);
        ln(11.9, 16.1, 16.1, 11.9);
        ln(19.9, 8.1, 25.5, 2.5);
        break;
      case 'hline':
        ln(3, 14, 11, 14);
        ring(14, 14, 2.6);
        ln(17, 14, 25, 14);
        break;
      case 'hray':
        ring(5, 14, 2.6);
        ln(7.8, 14, 25, 14);
        break;
      case 'vline':
        ln(14, 3, 14, 11);
        ring(14, 14, 2.6);
        ln(14, 17, 14, 25);
        break;
      case 'crossline':
        ln(3, 14, 11, 14);
        ln(17, 14, 25, 14);
        ln(14, 3, 14, 11);
        ln(14, 17, 14, 25);
        ring(14, 14, 2.6);
        break;
      case 'channel':
        ln(7, 20.5, 21.5, 7.5);
        ring(5, 22, 2.4);
        ring(23, 6, 2.4);
        ln(4, 15, 14, 6.5);
        ring(16.5, 4.5, 2.2);
        ln(10, 25, 25, 12);
        break;
      case 'fibret':
        ln(3, 5, 18.6, 5);
        ring(21.5, 5);
        ln(3, 11, 25, 11);
        ln(3, 17, 25, 17);
        ring(6.5, 23);
        ln(9.2, 23, 25, 23);
        break;
      case 'fibext':
        ring(4.5, 11, 2.3);
        ln(6.3, 9.6, 12, 6.2);
        ring(15, 5, 2.3);
        ln(3, 15, 25, 15);
        ln(3, 19.5, 25, 19.5);
        ln(3, 24, 25, 24);
        break;
      case 'fibchan':
        ln(5, 11, 21, 4);
        ring(23.5, 3.2, 2.2);
        ring(3.5, 11.8, 2.2);
        ln(3, 17.5, 25, 8.5);
        ln(3, 24, 25, 15);
        break;
      case 'xabcd':
        poly([5, 24, 6, 7, 12, 14, 20, 5, 22, 22]);
        ln(12, 14, 22, 22);
        nodes([6, 7, 20, 5, 12, 14, 5, 24, 22, 22]);
        break;
      case 'abcd':
        poly([6, 24, 5, 5, 23, 4, 21, 22], close: true);
        ln(5, 5, 21, 22);
        nodes([6, 24, 5, 5, 23, 4, 21, 22]);
        break;
      case 'elliott':
        poly([3, 23, 8, 13, 12, 18, 19, 6, 22, 11, 25, 5]);
        nodes([3, 23, 8, 13, 12, 18, 19, 6, 22, 11], 2.1);
        txt('1', 8, 7, 9);
        txt('5', 21, 4.5, 9);
        break;
      case 'longpos':
      case 'shortpos':
        ring(4.5, 6);
        ln(7.2, 6, 25, 6);
        ring(4.5, 14);
        ln(7.2, 14, 19, 14);
        ring(22, 14);
        ring(4.5, 22);
        ln(7.2, 22, 25, 22);
        if (k == 'longpos') {
          ln(8, 12, 10.4, 11.2);
          ln(12.8, 10.4, 15.2, 9.6);
          ln(17.6, 8.8, 20, 8);
        } else {
          ln(8, 8, 10.4, 8.8);
          ln(12.8, 9.6, 15.2, 10.4);
          ln(17.6, 11.2, 20, 12);
        }
        break;
      case 'brush':
        final leaf = Path()
          ..moveTo(4, 24)
          ..quadraticBezierTo(2.5, 16.5, 10, 14.5)
          ..quadraticBezierTo(14.5, 17, 13.5, 21)
          ..quadraticBezierTo(9.5, 25.5, 4, 24)
          ..close();
        canvas.drawPath(leaf, p);
        ln(12, 15.5, 18, 10);
        poly([19, 7, 21.5, 9.5, 26.5, 3.5]);
        break;
      case 'hl':
        poly([7, 17, 15, 5, 22, 11, 13, 21, 7, 21], close: true);
        ln(15, 5, 12, 12);
        ln(3, 25, 11, 25);
        break;
      case 'arrowmarker':
        poly([23, 4, 14.5, 6, 21, 12.5], close: true);
        ln(19.5, 8.5, 5, 23);
        ln(16, 12, 3.5, 24.5);
        break;
      case 'arrow':
        ring(5, 23, 2.4);
        ln(7, 21, 19, 9);
        canvas.drawPath(
            Path()
              ..moveTo(25, 3)
              ..lineTo(15.5, 6)
              ..lineTo(22, 12.5)
              ..close(),
            fill);
        break;
      case 'arrup':
        poly([14, 3, 24, 14, 18, 14, 18, 25, 10, 25, 10, 14, 4, 14], close: true);
        break;
      case 'arrdn':
        poly([14, 25, 24, 14, 18, 14, 18, 3, 10, 3, 10, 14, 4, 14], close: true);
        break;
      case 'arrlf':
        poly([3, 14, 14, 4, 14, 10, 25, 10, 25, 18, 14, 18, 14, 24], close: true);
        break;
      case 'arrrt':
        poly([25, 14, 14, 4, 14, 10, 3, 10, 3, 18, 14, 18, 14, 24], close: true);
        break;
      case 'rect':
        canvas.drawRect(Rect.fromLTRB(5, 5, 23, 23), p);
        nodes([5, 5, 23, 5, 5, 23, 23, 23], 2.2);
        break;
      case 'path':
        poly([3, 22, 9, 12, 15, 19, 24, 6]);
        poly([24, 6, 19.5, 6.8]);
        poly([24, 6, 23.2, 10.6]);
        nodes([9, 12, 15, 19], 2.0);
        break;
      case 'circle':
        canvas.drawCircle(const Offset(14, 14), 10.5, p);
        ring(14, 14, 1.7);
        ring(24.5, 14, 2.0);
        break;
      case 'ellipse':
        canvas.drawOval(Rect.fromLTWH(3.5, 7, 21, 14), p);
        nodes([14, 7, 14, 21, 3.5, 14, 24.5, 14], 2.0);
        break;
      case 'text':
        ln(6, 5, 22, 5);
        ln(6, 5, 6, 8.5);
        ln(22, 5, 22, 8.5);
        ln(14, 5, 14, 23);
        ln(10, 23, 18, 23);
        break;
      case 'note':
      case 'pnote':
        canvas.drawRRect(
            RRect.fromRectAndRadius(
                const Rect.fromLTRB(5, 3, 23, 17), const Radius.circular(2)),
            p);
        if (k == 'note') {
          ln(10, 8, 18, 8);
          ln(14, 8, 14, 14);
        } else {
          txt('\$', 14, 10, 12);
        }
        ln(14, 17, 14, 21.5);
        ring(14, 24, 2.2);
        break;
      case 'pin':
        final pin = Path()
          ..moveTo(14, 26)
          ..lineTo(7, 15)
          ..arcToPoint(const Offset(21, 15),
              radius: const Radius.circular(7.9), clockwise: true)
          ..close();
        canvas.drawPath(pin, p);
        ring(14, 11, 2.8);
        break;
      case 'comment':
        canvas.drawRRect(
            RRect.fromRectAndRadius(
                const Rect.fromLTRB(3, 6, 25, 21), const Radius.circular(7)),
            p);
        break;
      case 'emoji':
        canvas.drawCircle(const Offset(14, 14), 11.5, p);
        canvas.drawCircle(const Offset(10.3, 11.5), 1.4, fill);
        canvas.drawCircle(const Offset(17.7, 11.5), 1.4, fill);
        canvas.drawArc(Rect.fromLTWH(8.5, 9.5, 11, 10), 0.45, 2.25, false, p);
        break;
      case 'ruler':
        canvas.save();
        canvas.translate(14, 14);
        canvas.rotate(-0.7854);
        canvas.drawRRect(
            RRect.fromRectAndRadius(
                const Rect.fromLTRB(-12, -5, 12, 5), const Radius.circular(2)),
            p);
        for (final x in [-8.0, -4.0, 0.0, 4.0, 8.0]) {
          canvas.drawLine(Offset(x, -5), Offset(x, x == 0 ? 0 : -1.5), p);
        }
        canvas.restore();
        break;
      case 'zoom':
        canvas.drawCircle(const Offset(11.5, 11.5), 8.2, p);
        ln(17.6, 17.6, 25, 25);
        ln(8, 11.5, 15, 11.5);
        ln(11.5, 8, 11.5, 15);
        break;
      case 'magnet':
        canvas.drawArc(Rect.fromLTWH(7, 4, 14, 14), pi, pi, false, p);
        ln(7, 11, 7, 19);
        ln(21, 11, 21, 19);
        canvas.drawRect(Rect.fromLTWH(4.5, 19.5, 5, 5), p);
        canvas.drawRect(Rect.fromLTWH(18.5, 19.5, 5, 5), p);
        break;
      case 'pencil':
        poly([4, 24, 5.5, 17.5, 17.5, 5.5, 22, 10, 10, 22], close: true);
        ln(5.5, 17.5, 10, 22);
        canvas.drawRRect(
            RRect.fromRectAndRadius(
                const Rect.fromLTRB(14, 12, 27, 27), const Radius.circular(2)),
            Paint()..color = _panelBg);
        canvas.drawRRect(
            RRect.fromRectAndRadius(const Rect.fromLTRB(16, 18, 25, 25),
                const Radius.circular(1.6)),
            p);
        final sh = Path()
          ..moveTo(18, 18)
          ..lineTo(18, 16)
          ..quadraticBezierTo(18, 13, 20.5, 13)
          ..quadraticBezierTo(23, 13, 23, 15.5);
        if (alt) sh.lineTo(23, 18);
        canvas.drawPath(sh, p);
        break;
      case 'lock':
        canvas.drawRRect(
            RRect.fromRectAndRadius(
                const Rect.fromLTRB(7, 13, 21, 25), const Radius.circular(2.5)),
            p);
        canvas.drawCircle(const Offset(14, 18.6), 1.5, fill);
        ln(14, 19.2, 14, 21.8);
        final sh2 = Path()
          ..moveTo(10, 13)
          ..lineTo(10, 9.5)
          ..quadraticBezierTo(10, 4.5, 14, 4.5)
          ..quadraticBezierTo(18, 4.5, 18, alt ? 9.5 : 8);
        if (alt) sh2.lineTo(18, 13);
        canvas.drawPath(sh2, p);
        break;
      case 'eye':
        canvas.drawPath(
            Path()
              ..moveTo(2.5, 12)
              ..quadraticBezierTo(14, -1, 25.5, 12)
              ..quadraticBezierTo(14, 25, 2.5, 12),
            p);
        ring(14, 12, 3.6);
        ln(20, 22, 25, 26);
        if (alt) {
          canvas.drawLine(
              const Offset(4, 25),
              const Offset(25, 3),
              Paint()
                ..color = _panelBg
                ..strokeWidth = 5
                ..strokeCap = StrokeCap.round);
          ln(4, 25, 25, 3);
        }
        break;
      case 'trash':
        ln(5, 7.5, 23, 7.5);
        poly([10.5, 7.5, 10.5, 4.5, 17.5, 4.5, 17.5, 7.5]);
        poly([7, 7.5, 8.5, 24, 19.5, 24, 21, 7.5]);
        ln(12, 11.5, 12, 20.5);
        ln(16, 11.5, 16, 20.5);
        break;
      case 'star':
        final st = Path();
        for (var i = 0; i < 10; i++) {
          final r = i.isEven ? 9.6 : 4.3;
          final a = -pi / 2 + i * pi / 5;
          final x = 14 + r * cos(a), y = 14.6 + r * sin(a);
          if (i == 0) {
            st.moveTo(x, y);
          } else {
            st.lineTo(x, y);
          }
        }
        st.close();
        canvas.drawPath(st, p);
        break;
      case 'layers':
        poly([14, 3.5, 25, 9, 14, 14.5, 3, 9], close: true);
        poly([3, 14, 14, 19.5, 25, 14]);
        poly([3, 19, 14, 24.5, 25, 19]);
        break;
      default:
        break;
    }
  }

  @override
  bool shouldRepaint(_TvIcon old) =>
      old.k != k || old.c != c || old.alt != alt;
}

class ToolRail extends StatelessWidget {
  final String tool;
  final Map<int, String> sel;
  final Set<String> favs;
  final bool magnet, stay, lock, hide;
  final double maxH;
  final ValueChanged<String> onTool, onFav;
  final VoidCallback onZoom,
      onMagnet,
      onStay,
      onLock,
      onHide,
      onTrash,
      onFavs,
      onLayers;
  const ToolRail({
    super.key,
    required this.tool,
    required this.sel,
    required this.favs,
    required this.magnet,
    required this.stay,
    required this.lock,
    required this.hide,
    required this.maxH,
    required this.onTool,
    required this.onFav,
    required this.onZoom,
    required this.onMagnet,
    required this.onStay,
    required this.onLock,
    required this.onHide,
    required this.onTrash,
    required this.onFavs,
    required this.onLayers,
  });

  Widget _t(String kind, bool on, VoidCallback f,
          {bool alt = false, bool star = false}) =>
      GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: f,
        child: Container(
          width: 46,
          height: 46,
          margin: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
          decoration: BoxDecoration(
              color: star
                  ? const Color(0xFFF2711C)
                  : (on ? const Color(0xFF35261B) : Colors.transparent),
              borderRadius: BorderRadius.circular(11)),
          alignment: Alignment.center,
          child: tvIcon(
              kind,
              star ? Colors.white : (on ? ftOrange : _ftIcon),
              alt: alt),
        ),
      );

  Widget _div() => Container(
      height: 1,
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      color: const Color(0x26FFFFFF));

  Widget _grp(BuildContext context, int gi) {
    final list = toolGroups[gi];
    final id = sel[gi] ?? list.first.id;
    final cur = list.firstWhere((t) => t.id == id, orElse: () => list.first);
    final on = list.any((t) => t.id == tool);
    return _t(cur.ik, on, () {
      if (list.length == 1) {
        onTool(list.first.id);
      } else {
        _flyout(context, gi);
      }
    });
  }

  void _flyout(BuildContext context, int gi) {
    final list = toolGroups[gi];
    final mq = MediaQuery.of(context).size;
    showDialog<void>(
      context: context,
      barrierColor: Colors.transparent,
      builder: (dc) => Align(
        alignment: Alignment.centerLeft,
        child: Padding(
          padding: const EdgeInsets.only(left: 72),
          child: Material(
            color: Colors.transparent,
            child: StatefulBuilder(
              builder: (c, setD) => Container(
                width: min(340.0, mq.width - 90),
                constraints: BoxConstraints(maxHeight: mq.height - 30),
                decoration: _panel(),
                clipBehavior: Clip.antiAlias,
                child: ListView(
                  shrinkWrap: true,
                  padding: const EdgeInsets.only(bottom: 6),
                  children: [
                    for (var i = 0; i < list.length; i++) ...[
                      if (list[i].sec != null) _secHead(list[i].sec!, i == 0),
                      _row(dc, setD, list[i]),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _secHead(String t, bool first) {
    if (t.isEmpty) {
      return Container(
          height: 1,
          margin: const EdgeInsets.symmetric(vertical: 5),
          color: const Color(0x26FFFFFF));
    }
    return Padding(
      padding: EdgeInsets.fromLTRB(16, first ? 14 : 10, 16, 6),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        if (!first)
          Container(
              height: 1,
              margin: const EdgeInsets.only(bottom: 12),
              color: const Color(0x26FFFFFF)),
        Text(t,
            style: const TextStyle(
                fontSize: 12,
                letterSpacing: 0.7,
                fontWeight: FontWeight.w500,
                color: Color(0xFF8A8F9C))),
      ]),
    );
  }

  Widget _row(BuildContext dc, StateSetter setD, TDef t) {
    final on = t.id == tool;
    final fav = favs.contains(t.id);
    return InkWell(
      onTap: () {
        Navigator.pop(dc);
        onTool(t.id);
      },
      child: Container(
        color: on ? const Color(0xFF35261B) : Colors.transparent,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(children: [
          tvIcon(t.ik, on ? ftOrange : _rowText, size: 28),
          const SizedBox(width: 16),
          Expanded(
              child: Text(t.label,
                  style: TextStyle(
                      fontSize: 16,
                      color: on ? ftOrange : _rowText,
                      fontWeight: FontWeight.w400))),
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () {
              onFav(t.id);
              setD(() {});
            },
            child: Padding(
              padding: const EdgeInsets.only(left: 8),
              child: Icon(fav ? Icons.star_rounded : Icons.star_border_rounded,
                  size: 26, color: fav ? _starOn : const Color(0xCCFFFFFF)),
            ),
          ),
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Container(
        width: 58,
        decoration: _panel(),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: ConstrainedBox(
            constraints: BoxConstraints(maxHeight: maxH),
            child: ListView(
              shrinkWrap: true,
              padding: const EdgeInsets.symmetric(vertical: 6),
              children: [
                for (var i = 0; i < 8; i++) _grp(context, i),
                _div(),
                _grp(context, 8),
                _t('zoom', false, onZoom),
                _div(),
                _t('magnet', magnet, onMagnet),
                _t('pencil', stay, onStay, alt: stay),
                _t('lock', lock, onLock, alt: lock),
                _t('eye', hide, onHide, alt: hide),
                _div(),
                _t('trash', false, onTrash),
                _t('star', false, onFavs, star: true),
                _t('layers', false, onLayers),
              ],
            ),
          ),
        ),
      );
}

void showFavDialog(BuildContext context, Set<String> favs, String tool,
    ValueChanged<String> onTool) {
  final list = [
    for (final t in allTools)
      if (favs.contains(t.id)) t
  ];
  final mq = MediaQuery.of(context).size;
  showDialog<void>(
    context: context,
    barrierColor: Colors.transparent,
    builder: (dc) => Align(
      alignment: Alignment.centerLeft,
      child: Padding(
        padding: const EdgeInsets.only(left: 72),
        child: Material(
          color: Colors.transparent,
          child: Container(
            width: min(340.0, mq.width - 90),
            constraints: BoxConstraints(maxHeight: mq.height - 30),
            decoration: _panel(),
            clipBehavior: Clip.antiAlias,
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: list.isEmpty
                ? const Padding(
                    padding: EdgeInsets.all(16),
                    child: Text(
                        'Koi favorite nahi. Kisi tool ke aage tara dabao.',
                        style: TextStyle(color: Colors.white70)))
                : ListView(shrinkWrap: true, children: [
                    for (final t in list)
                      InkWell(
                        onTap: () {
                          Navigator.pop(dc);
                          onTool(t.id);
                        },
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 12),
                          child: Row(children: [
                            tvIcon(t.ik, t.id == tool ? ftOrange : _rowText,
                                size: 28),
                            const SizedBox(width: 16),
                            Expanded(
                                child: Text(t.label,
                                    style: TextStyle(
                                        fontSize: 16,
                                        color: t.id == tool
                                            ? ftOrange
                                            : _rowText))),
                          ]),
                        ),
                      ),
                  ]),
          ),
        ),
      ),
    ),
  );
}

void showLayersDialog(BuildContext context, List<Drawing> drawings,
    void Function(int) onDelete) {
  final mq = MediaQuery.of(context).size;
  showDialog<void>(
    context: context,
    barrierColor: Colors.transparent,
    builder: (dc) => Align(
      alignment: Alignment.centerLeft,
      child: Padding(
        padding: const EdgeInsets.only(left: 72),
        child: Material(
          color: Colors.transparent,
          child: StatefulBuilder(
            builder: (c, setD) => Container(
              width: min(340.0, mq.width - 90),
              constraints: BoxConstraints(maxHeight: mq.height - 30),
              decoration: _panel(),
              clipBehavior: Clip.antiAlias,
              child: drawings.isEmpty
                  ? const Padding(
                      padding: EdgeInsets.all(16),
                      child: Text('Chart par koi drawing nahi hai',
                          style: TextStyle(color: Colors.white70)))
                  : ListView(
                      shrinkWrap: true,
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      children: [
                        for (var i = drawings.length - 1; i >= 0; i--)
                          Padding(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 16, vertical: 10),
                            child: Row(children: [
                              Expanded(
                                  child: Text(toolLabel(drawings[i].kind),
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                          fontSize: 16, color: _rowText))),
                              GestureDetector(
                                onTap: () {
                                  onDelete(i);
                                  setD(() {});
                                },
                                child: tvIcon('trash', const Color(0xFFF7525F),
                                    size: 24),
                              ),
                            ]),
                          ),
                      ],
                    ),
            ),
          ),
        ),
      ),
    ),
  );
}
