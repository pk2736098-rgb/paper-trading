import 'package:flutter/material.dart';
import 'theme_mode.dart';

const _lightMatrix = <double>[
  0.574, -1.430, -0.144, 0, 255,
  -0.426, -0.430, -0.144, 0, 255,
  -0.426, -1.430, 0.856, 0, 255,
  0, 0, 0, 1, 0,
];

class ShellMark extends InheritedWidget {
  const ShellMark({super.key, required super.child});
  @override
  bool updateShouldNotify(ShellMark old) => false;
}

class KeepColors extends StatelessWidget {
  final Widget child;
  const KeepColors({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    if (context.getElementForInheritedWidgetOfExactType<ShellMark>() == null) {
      return child;
    }
    return ValueListenableBuilder<bool>(
      valueListenable: darkMode,
      child: child,
      builder: (context, dark, ch) => ColorFiltered(
        colorFilter: dark
            ? const ColorFilter.mode(Color(0x00000000), BlendMode.dst)
            : const ColorFilter.matrix(_lightMatrix),
        child: ch,
      ),
    );
  }
}
