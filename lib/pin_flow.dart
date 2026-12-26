import 'package:flutter/material.dart';
import 'auth.dart';
import 'pin_ui.dart';

enum PinMode { set, change, off }

// MPIN chalu / badlo / band karne ka premium screen
class PinFlowPage extends StatefulWidget {
  final PinMode mode;
  const PinFlowPage(this.mode, {super.key});
  @override
  State<PinFlowPage> createState() => _PinFlowState();
}

class _PinFlowState extends State<PinFlowPage> {
  int step = 0;
  String first = '';

  List<String> get _steps {
    if (widget.mode == PinMode.off) return ['current'];
    if (widget.mode == PinMode.change) return ['current', 'create', 'confirm'];
    return ['create', 'confirm'];
  }

  void _close() => Navigator.pop(context);

  Widget _closeBtn() => GestureDetector(
        onTap: _close,
        child: Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: pkSurf,
              boxShadow: pkRaised(0.5)),
          child: const Icon(Icons.close_rounded, size: 22, color: pkInk),
        ),
      );

  Widget _core() {
    final kind = _steps[step];
    final last = step == _steps.length - 1;
    if (kind == 'current') {
      final off = widget.mode == PinMode.off;
      return PinCore(
        key: ValueKey('s$step'),
        title: 'Enter current MPIN',
        subtitle: off ? 'Confirm to turn off the lock' : 'Confirm it\'s you first',
        okTitle: off ? 'MPIN turned off' : 'Verified',
        okSub: off ? 'The app will open without a lock.' : 'Now set a new MPIN.',
        idleLabel: 'Locked',
        okLabel: off ? 'Unlocked' : 'Verified',
        celebrate: off,
        onComplete: (p) async =>
            auth.checkPin(p) ? null : 'Wrong MPIN. Please try again.',
        onDone: (_) {
          if (off) {
            auth.clearPin();
            _close();
          } else {
            setState(() => step++);
          }
        },
      );
    }
    if (kind == 'create') {
      return PinCore(
        key: ValueKey('s$step'),
        title: widget.mode == PinMode.change ? 'Create new MPIN' : 'Create your MPIN',
        subtitle: 'Choose a 4-digit code',
        idleLabel: 'New MPIN',
        cornerLabel: 'Secure setup',
        verify: false,
        celebrate: false,
        onComplete: (p) async => null,
        onDone: (p) => setState(() {
          first = p;
          step++;
        }),
      );
    }
    return PinCore(
      key: ValueKey('s$step'),
      title: 'Confirm your MPIN',
      subtitle: 'Enter the same code again',
      okTitle: 'MPIN is on',
      okSub: 'Your app is now protected.',
      idleLabel: 'Confirm',
      okLabel: 'Protected',
      cornerLabel: 'Secure setup',
      verify: false,
      celebrate: last,
      onComplete: (p) async => p == first ? null : "MPINs don't match. Try again.",
      onDone: (p) {
        auth.setPin(first);
        _close();
      },
      bottom: GestureDetector(
        onTap: () => setState(() => step = step - 1),
        behavior: HitTestBehavior.opaque,
        child: const Text('Start over',
            style: TextStyle(
                fontSize: 13, fontWeight: FontWeight.w700, color: pkBlue)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) =>
      PinBackdrop(top: _closeBtn(), child: _core());
}
