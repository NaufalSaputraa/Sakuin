import 'package:flutter/material.dart';

/// Tactile press-scale wrapper using [Listener] so pointer feedback never
/// competes with inner [InkWell], [GestureDetector], or scroll gestures.
class SakuinPressScale extends StatefulWidget {
  final Widget child;
  final double pressedScale;
  final Duration duration;

  const SakuinPressScale({
    super.key,
    required this.child,
    this.pressedScale = 0.96,
    this.duration = const Duration(milliseconds: 110),
  });

  @override
  State<SakuinPressScale> createState() => _SakuinPressScaleState();
}

class _SakuinPressScaleState extends State<SakuinPressScale> {
  bool _pressed = false;

  void _setPressed(bool value) {
    if (_pressed == value || !mounted) return;
    setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: (_) => _setPressed(true),
      onPointerUp: (_) => _setPressed(false),
      onPointerCancel: (_) => _setPressed(false),
      child: AnimatedScale(
        scale: _pressed ? widget.pressedScale : 1.0,
        duration: disableAnimations ? Duration.zero : widget.duration,
        curve: Curves.easeOutCubic,
        child: widget.child,
      ),
    );
  }
}
