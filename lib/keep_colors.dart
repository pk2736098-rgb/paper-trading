import 'package:flutter/material.dart';
import 'theme_mode.dart';

class ShellMark extends InheritedWidget {
  const ShellMark({super.key, required super.child});
  @override
  bool updateShouldNotify(ShellMark old) => false;
}

// Photo aur logo ko light mode me bhi asli rang me rakhta hai
class KeepColors extends StatelessWidget {
  final Widget child;
  const KeepColors({super.key, required this.child});

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<double>(
        valueListenable: themeT,
        child: child,
        builder: (context, t, ch) => ColorFiltered(
          colorFilter: ColorFilter.matrix(restoreMatrix(t)),
          child: ch,
        ),
      );
}
