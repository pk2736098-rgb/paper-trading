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
          colors: [Color(0xF21A1E27), Color(0xF20B0D12)]),
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: const Color(0x2EFFFFFF)),
      boxShadow: const [
        BoxShadow(color: Color(0x99000000), blurRadius: 16, offset: Offset(0, 6))
      ],
    );

class _MagnetPainter extends CustomPainter {
  final Color c;
  _MagnetPainter(this.c);
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = c
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.6;
    canvas.drawArc(Rect.fromLTWH(3, 3, 16, 16), pi, pi, false, p);
    canvas.drawLine(const Offset(3, 11), const Offset(3, 19), p);
    canvas.drawLine(const Offset(19, 11), const Offset(19, 19), p);
  }

  @override
  bool shouldRepaint(_MagnetPainter old) => old.c != c;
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
      onUndo,
      onRedo,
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
    required this.onUndo,
    required this.onRedo,
    required this.onFavs,
    required this.onLayers,
  });

  Widget _b(IconData ic, bool on, VoidCallback f,
          {Widget? custom, bool tri = false}) =>
      GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: f,
        child: Container(
          width: 46,
          height: 44,
          margin: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
          decoration: BoxDecoration(
              color: on ? const Color(0xFF3A2A1E) : Colors.transparent,
              borderRadius: BorderRadius.circular(11)),
          child: Stack(alignment: Alignment.center, children: [
            custom ?? Icon(ic, size: 23, color: on ? ftOrange : _ftIcon),
            if (tri)
              const Positioned(
                  right: 0,
                  bottom: 2,
                  child: Icon(Icons.arrow_right_rounded,
                      size: 15, color: Color(0x99FFFFFF))),
          ]),
        ),
      );

  Widget _div() => Container(
      height: 1,
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
      color: const Color(0x22FFFFFF));

  Widget _grp(BuildContext context, int gi) {
    final list = toolGroups[gi];
    final id = sel[gi] ?? list.first.id;
    final cur = list.firstWhere((t) => t.id == id, orElse: () => list.first);
    final on = list.any((t) => t.id == tool);
    return _b(cur.icon, on, () {
      if (list.length == 1) {
        onTool(list.first.id);
      } else {
        _flyout(context, gi);
      }
    }, tri: list.length > 1);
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
          borderRadius: BorderRadius.circular(18),
          child: ConstrainedBox(
            constraints: BoxConstraints(maxHeight: maxH),
            child: ListView(
              shrinkWrap: true,
              padding: const EdgeInsets.symmetric(vertical: 6),
              children: [
                _b(Icons.add_rounded, tool == 'cursor', () => onTool('cursor')),
                for (var i = 0; i < 7; i++) _grp(context, i),
                _div(),
                _grp(context, 7),
                _b(Icons.zoom_in_rounded, false, onZoom),
                _div(),
                _b(Icons.circle, magnet, onMagnet,
                    custom: CustomPaint(
                        size: const Size(22, 22),
                        painter: _MagnetPainter(magnet ? ftOrange : _ftIcon))),
                _b(Icons.edit_rounded, stay, onStay),
                _b(lock ? Icons.lock_rounded : Icons.lock_open_rounded, lock,
                    onLock),
                _b(hide ? Icons.visibility_off_rounded : Icons.visibility_rounded,
                    hide, onHide),
                _div(),
                _b(Icons.undo_rounded, false, onUndo),
                _b(Icons.redo_rounded, false, onRedo),
                _b(Icons.delete_outline_rounded, false, onTrash),
                _div(),
                _b(Icons.star_rounded, false, onFavs),
                _b(Icons.layers_outlined, false, onLayers),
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
