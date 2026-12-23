import 'package:flutter/material.dart';
import 'chart_tab.dart';
import 'chains.dart';
import 'option_live.dart';

class ChartHub extends StatefulWidget {
  final Widget header;
  const ChartHub({super.key, required this.header});
  @override
  State<ChartHub> createState() => _ChartHubState();
}

class _ChartHubState extends State<ChartHub> {
  int ix = 0;

  Widget _tab(String t, IconData icon, int i) {
    final on = ix == i;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => ix = i),
        child: Container(
          height: 40,
          margin: EdgeInsets.only(right: i < 2 ? 8 : 0),
          padding: const EdgeInsets.only(bottom: 4),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            color: const Color(0xFF04060B),
            boxShadow: [
              if (on)
                const BoxShadow(
                    color: Color(0x663B6BFF),
                    blurRadius: 12,
                    offset: Offset(0, 4)),
              const BoxShadow(
                  color: Color(0x99000000),
                  blurRadius: 8,
                  offset: Offset(0, 5)),
            ],
          ),
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: on
                      ? const [Color(0xFF5B93FF), Color(0xFF2B4FB8)]
                      : const [Color(0xFF232C45), Color(0xFF111626)]),
              border: Border.all(
                  color:
                      on ? const Color(0x99FFFFFF) : const Color(0x44FFFFFF)),
            ),
            child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              Icon(icon, size: 15, color: on ? Colors.white : Colors.grey),
              const SizedBox(width: 5),
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(t,
                      style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: on ? Colors.white : Colors.grey)),
                ),
              ),
            ]),
          ),
        ),
      ),
    );
  }

  Widget _body() {
    if (ix == 1) return const FutureChain();
    if (ix == 2) return const LiveOptionChain();
    return ListView(
        padding: const EdgeInsets.only(bottom: 16),
        children: const [ChartTab()]);
  }

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
        child: Column(children: [
          widget.header,
          const SizedBox(height: 10),
          Row(children: [
            _tab('Chart', Icons.candlestick_chart, 0),
            _tab('Future Chain', Icons.stacked_line_chart, 1),
            _tab('Option Chain', Icons.table_chart_outlined, 2),
          ]),
          const SizedBox(height: 10),
          Expanded(child: _body()),
        ]),
      );
}
