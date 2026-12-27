import 'dart:math';
import 'package:flutter/material.dart';
import 'fcore.dart';

const ftOrange = Color(0xFFFF8A1F);
const _ftIcon = Color(0xFFD5DAE8);

class TDef {
  final String id, label;
  final IconData icon;
  const TDef(this.id, this.label, this.icon);
}

// Rail ke group (jaise TradingView me). Ek se zyada tool ho to flyout khulta hai.
const List<List<TDef>> toolGroups = [
  [
    TDef('trend', 'Trend line', Icons.show_chart_rounded),
    TDef('ray', 'Ray', Icons.trending_up_rounded),
    TDef('hline', 'Horizontal line', Icons.horizontal_rule_rounded),
    TDef('hray', 'Horizontal ray', Icons.arrow_right_alt_rounded),
    TDef('vline', 'Vertical line', Icons.more_vert_rounded),
    TDef('arrow', 'Arrow', Icons.north_east_rounded),
  ],
  [
    TDef('fib', 'Fib retracement', Icons.reorder_rounded),
    TDef('channel', 'Parallel channel', Icons.view_stream_rounded),
    TDef('rect', 'Rectangle', Icons.crop_square_rounded),
    TDef('ellipse', 'Ellipse', Icons.circle_outlined),
  ],
  [TDef('xabcd', 'XABCD pattern', Icons.stacked_line_chart_rounded)],
  [
    TDef('longpos', 'Long position', Icons.arrow_circle_up_rounded),
    TDef('shortpos', 'Short position', Icons.arrow_circle_down_rounded),
  ],
  [
    TDef('brush', 'Brush', Icons.brush_rounded),
    TDef('hl', 'Highlighter', Icons.border_color_rounded),
  ],
  [TDef('text', 'Text', Icons.title_rounded)],
  [TDef('emoji', 'Emoji', Icons.sentiment_satisfied_alt_rounded)],
  [TDef('measure', 'Measure', Icons.straighten_rounded)],
];

const _dragIds = {
  'trend',
  'ray',
  'arrow',
  'rect',
  'ellipse',
  'fib',
  'channel',
  'longpos',
  'shortpos',
  'measure',
  'brush',
  'hl'
};
const _tapIds = {'hline', 'vline', 'hray', 'text', 'emoji', 'xabcd'};

bool isDragTool(String t) => _dragIds.contains(t);
bool isTapTool(String t) => _tapIds.contains(t);

List<TDef> get allTools => [for (final g in toolGroups) ...g];

String toolLabel(String kind) {
  if (kind.startsWith('text:')) return 'Text "${kind.substring(5)}"';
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
          colors: [Color(0xFF1C1F27), Color(0xFF14171D)]),
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: const Color(0x24FFFFFF)),
      boxShadow: const [
        BoxShadow(color: Color(0x99000000), blurRadius: 14, offset: Offset(0, 5))
      ],
    );

const _panelBg = Color(0xFF181B22);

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
    void ring(double x, double y, [double r = 2.7]) =>
        canvas.drawCircle(Offset(x, y), r, p);
    void ln(double a, double b, double c2, double d) =>
        canvas.drawLine(Offset(a, b), Offset(c2, d), p);

    if (k == 'cross') {
      ln(14, 2, 14, 10);
      ln(14, 18, 14, 26);
      ln(2, 14, 10, 14);
      ln(18, 14, 26, 14);
    } else if (k == 'trend') {
      ring(5, 23, 3);
      ring(23, 5, 3);
      ln(7.2, 20.8, 20.8, 7.2);
    } else if (k == 'fib') {
      ln(3, 5, 18.6, 5);
      ring(21.5, 5);
      ln(3, 11, 25, 11);
      ln(3, 17, 25, 17);
      ring(6.5, 23);
      ln(9.2, 23, 25, 23);
    } else if (k == 'pattern') {
      const a = Offset(6, 7), b = Offset(20, 5), cc = Offset(12, 14);
      const d = Offset(5, 24), e = Offset(22, 22);
      canvas.drawLine(d, a, p);
      canvas.drawLine(a, cc, p);
      canvas.drawLine(cc, b, p);
      canvas.drawLine(cc, e, p);
      for (final o in [a, b, cc, d, e]) {
        canvas.drawCircle(o, 2.4, Paint()..color = _panelBg);
        canvas.drawCircle(o, 2.4, p);
      }
    } else if (k == 'fcast') {
      ring(4.5, 6);
      ln(7.2, 6, 25, 6);
      ring(4.5, 14);
      ln(7.2, 14, 19, 14);
      ring(22, 14);
      ring(4.5, 22);
      ln(7.2, 22, 25, 22);
      ln(8, 12, 10.4, 11.2);
      ln(12.8, 10.4, 15.2, 9.6);
      ln(17.6, 8.8, 20, 8);
    } else if (k == 'brush') {
      final leaf = Path()
        ..moveTo(4, 24)
        ..quadraticBezierTo(2.5, 16.5, 10, 14.5)
        ..quadraticBezierTo(14.5, 17, 13.5, 21)
        ..quadraticBezierTo(9.5, 25.5, 4, 24)
        ..close();
      canvas.drawPath(leaf, p);
      ln(12, 15.5, 18, 10);
      final chk = Path()
        ..moveTo(19, 7)
        ..lineTo(21.5, 9.5)
        ..lineTo(26.5, 3.5);
      canvas.drawPath(chk, p);
    } else if (k == 'text') {
      ln(6, 5, 22, 5);
      ln(6, 5, 6, 8.5);
      ln(22, 5, 22, 8.5);
      ln(14, 5, 14, 23);
      ln(10, 23, 18, 23);
    } else if (k == 'emoji') {
      canvas.drawCircle(const Offset(14, 14), 11.5, p);
      canvas.drawCircle(const Offset(10.3, 11.5), 1.4, fill);
      canvas.drawCircle(const Offset(17.7, 11.5), 1.4, fill);
      canvas.drawArc(Rect.fromLTWH(8.5, 9.5, 11, 10), 0.45, 2.25, false, p);
    } else if (k == 'ruler') {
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
    } else if (k == 'zoom') {
      canvas.drawCircle(const Offset(11.5, 11.5), 8.2, p);
      ln(17.6, 17.6, 25, 25);
      ln(8, 11.5, 15, 11.5);
      ln(11.5, 8, 11.5, 15);
    } else if (k == 'magnet') {
      canvas.drawArc(Rect.fromLTWH(7, 4, 14, 14), pi, pi, false, p);
      ln(7, 11, 7, 19);
      ln(21, 11, 21, 19);
      canvas.drawRect(Rect.fromLTWH(4.5, 19.5, 5, 5), p);
      canvas.drawRect(Rect.fromLTWH(18.5, 19.5, 5, 5), p);
    } else if (k == 'pencil') {
      final body = Path()
        ..moveTo(4, 24)
        ..lineTo(5.5, 17.5)
        ..lineTo(17.5, 5.5)
        ..lineTo(22, 10)
        ..lineTo(10, 22)
        ..close();
      canvas.drawPath(body, p);
      ln(5.5, 17.5, 10, 22);
      canvas.drawRRect(
          RRect.fromRectAndRadius(
              const Rect.fromLTRB(14, 12, 27, 27), const Radius.circular(2)),
          Paint()..color = _panelBg);
      canvas.drawRRect(
          RRect.fromRectAndRadius(
              const Rect.fromLTRB(16, 18, 25, 25), const Radius.circular(1.6)),
          p);
      final sh = Path()
        ..moveTo(18, 18)
        ..lineTo(18, 16)
        ..quadraticBezierTo(18, 13, 20.5, 13)
        ..quadraticBezierTo(23, 13, 23, 15.5);
      if (alt) sh.lineTo(23, 18);
      canvas.drawPath(sh, p);
    } else if (k == 'lock') {
      canvas.drawRRect(
          RRect.fromRectAndRadius(
              const Rect.fromLTRB(7, 13, 21, 25), const Radius.circular(2.5)),
          p);
      canvas.drawCircle(const Offset(14, 18.6), 1.5, fill);
      ln(14, 19.2, 14, 21.8);
      final sh = Path()
        ..moveTo(10, 13)
        ..lineTo(10, 9.5)
        ..quadraticBezierTo(10, 4.5, 14, 4.5)
        ..quadraticBezierTo(18, 4.5, 18, alt ? 9.5 : 8);
      if (alt) sh.lineTo(18, 13);
      canvas.drawPath(sh, p);
    } else if (k == 'eye') {
      final eye = Path()
        ..moveTo(2.5, 12)
        ..quadraticBezierTo(14, -1, 25.5, 12)
        ..quadraticBezierTo(14, 25, 2.5, 12);
      canvas.drawPath(eye, p);
      ring(14, 12, 3.6);
      ln(20, 22, 25, 26);
      if (alt) {
        canvas.drawLine(const Offset(4, 25), const Offset(25, 3),
            Paint()
              ..color = _panelBg
              ..strokeWidth = 5
              ..strokeCap = StrokeCap.round);
        ln(4, 25, 25, 3);
      }
    } else if (k == 'trash') {
      ln(5, 7.5, 23, 7.5);
      final h = Path()
        ..moveTo(10.5, 7.5)
        ..lineTo(10.5, 4.5)
        ..lineTo(17.5, 4.5)
        ..lineTo(17.5, 7.5);
      canvas.drawPath(h, p);
      final b = Path()
        ..moveTo(7, 7.5)
        ..lineTo(8.5, 24)
        ..lineTo(19.5, 24)
        ..lineTo(21, 7.5);
      canvas.drawPath(b, p);
      ln(12, 11.5, 12, 20.5);
      ln(16, 11.5, 16, 20.5);
    } else if (k == 'star') {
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
    } else if (k == 'layers') {
      final d = Path()
        ..moveTo(14, 3.5)
        ..lineTo(25, 9)
        ..lineTo(14, 14.5)
        ..lineTo(3, 9)
        ..close();
      canvas.drawPath(d, p);
      final c1 = Path()
        ..moveTo(3, 14)
        ..lineTo(14, 19.5)
        ..lineTo(25, 14);
      canvas.drawPath(c1, p);
      final c2 = Path()
        ..moveTo(3, 19)
        ..lineTo(14, 24.5)
        ..lineTo(25, 19);
      canvas.drawPath(c2, p);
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
          child: CustomPaint(
              size: const Size(26, 26),
              painter: _TvIcon(
                  kind,
                  star
                      ? Colors.white
                      : (on ? ftOrange : const Color(0xFFD1D4DC)),
                  alt)),
        ),
      );

  Widget _div() => Container(
      height: 1,
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      color: const Color(0x26FFFFFF));

  Widget _grp(BuildContext context, int gi, String kind) {
    final list = toolGroups[gi];
    final on = list.any((t) => t.id == tool);
    return _t(kind, on, () {
      if (list.length == 1) {
        onTool(list.first.id);
      } else {
        _flyout(context, gi);
      }
    });
  }

  void _flyout(BuildContext context, int gi) {
    final list = toolGroups[gi];
    final avail = MediaQuery.of(context).size.height - 40;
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
                width: 260,
                constraints: BoxConstraints(maxHeight: avail),
                decoration: _panel(),
                child: ListView(
                  shrinkWrap: true,
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  children: [
                    for (final t in list)
                      InkWell(
                        onTap: () {
                          Navigator.pop(dc);
                          onTool(t.id);
                        },
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 14, vertical: 11),
                          child: Row(children: [
                            Icon(t.icon,
                                size: 22,
                                color: t.id == tool ? ftOrange : _ftIcon),
                            const SizedBox(width: 12),
                            Expanded(
                                child: Text(t.label,
                                    style: const TextStyle(
                                        fontSize: 14.5, color: Colors.white))),
                            GestureDetector(
                              onTap: () {
                                onFav(t.id);
                                setD(() {});
                              },
                              child: Icon(
                                  favs.contains(t.id)
                                      ? Icons.star_rounded
                                      : Icons.star_border_rounded,
                                  size: 22,
                                  color: favs.contains(t.id)
                                      ? ftOrange
                                      : const Color(0x88FFFFFF)),
                            ),
                          ]),
                        ),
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
                _t('cross', tool == 'cursor', () => onTool('cursor')),
                _grp(context, 0, 'trend'),
                _grp(context, 1, 'fib'),
                _grp(context, 2, 'pattern'),
                _grp(context, 3, 'fcast'),
                _grp(context, 4, 'brush'),
                _grp(context, 5, 'text'),
                _grp(context, 6, 'emoji'),
                _div(),
                _grp(context, 7, 'ruler'),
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
            width: 260,
            decoration: _panel(),
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: list.isEmpty
                ? const Padding(
                    padding: EdgeInsets.all(16),
                    child: Text(
                        'Koi favorite nahi. Kisi tool ke aage tara dabao.',
                        style: TextStyle(color: Colors.white70)))
                : Column(mainAxisSize: MainAxisSize.min, children: [
                    for (final t in list)
                      InkWell(
                        onTap: () {
                          Navigator.pop(dc);
                          onTool(t.id);
                        },
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 14, vertical: 11),
                          child: Row(children: [
                            Icon(t.icon,
                                size: 22,
                                color: t.id == tool ? ftOrange : _ftIcon),
                            const SizedBox(width: 12),
                            Text(t.label,
                                style: const TextStyle(
                                    fontSize: 14.5, color: Colors.white)),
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
  final maxH = MediaQuery.of(context).size.height - 40;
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
              width: 270,
              constraints: BoxConstraints(maxHeight: maxH),
              decoration: _panel(),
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
                                horizontal: 14, vertical: 8),
                            child: Row(children: [
                              Expanded(
                                  child: Text(toolLabel(drawings[i].kind),
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                          fontSize: 14.5, color: Colors.white))),
                              GestureDetector(
                                onTap: () {
                                  onDelete(i);
                                  setD(() {});
                                },
                                child: const Icon(Icons.delete_outline_rounded,
                                    size: 22, color: Color(0xFFF7525F)),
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
