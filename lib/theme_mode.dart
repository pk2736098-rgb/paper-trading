import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

final ValueNotifier<bool> darkMode = ValueNotifier<bool>(true);

Future<void> loadTheme() async {
  final p = await SharedPreferences.getInstance();
  darkMode.value = p.getBool('dark_mode') ?? true;
}

Future<void> toggleTheme() async {
  darkMode.value = !darkMode.value;
  final p = await SharedPreferences.getInstance();
  await p.setBool('dark_mode', darkMode.value);
}

class ThemeButton extends StatelessWidget {
  const ThemeButton({super.key});

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<bool>(
        valueListenable: darkMode,
        builder: (c, d, _) => InkWell(
          onTap: toggleTheme,
          borderRadius: BorderRadius.circular(24),
          child: Container(
            width: 44,
            height: 44,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0xFF252E4A), Color(0xFF121726)]),
              border: Border.all(color: const Color(0x44FFFFFF)),
              boxShadow: const [
                BoxShadow(
                    color: Color(0xAA000000),
                    blurRadius: 8,
                    offset: Offset(2, 4)),
              ],
            ),
            child: Icon(d ? Icons.dark_mode : Icons.light_mode,
                color: d ? const Color(0xFF9DB4FF) : const Color(0xFFFFC857),
                size: 22),
          ),
        ),
      );
}

// Light mode: rang ulte (invert + hue rotate), taaki red/green waise hi rahein
const _lightMatrix = <double>[
  0.574, -1.430, -0.144, 0, 255,
  -0.426, -0.430, -0.144, 0, 255,
  -0.426, -1.430, 0.856, 0, 255,
  0, 0, 0, 1, 0,
];

class ThemeShell extends StatefulWidget {
  final Widget child;
  const ThemeShell({super.key, required this.child});
  @override
  State<ThemeShell> createState() => _ThemeShellState();
}

class _ThemeShellState extends State<ThemeShell> {
  final GlobalKey _k = GlobalKey();

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<bool>(
        valueListenable: darkMode,
        builder: (c, d, _) {
          final kid = KeyedSubtree(key: _k, child: widget.child);
          if (d) return kid;
          return ColorFiltered(
              colorFilter: const ColorFilter.matrix(_lightMatrix),
              child: kid);
        },
      );
}
