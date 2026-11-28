import 'package:flutter/material.dart';

class SwipeActionTile extends StatefulWidget {
  static const actionWidth = 88.0;

  final String id;
  final ValueNotifier<String?> openId;
  final VoidCallback onRemove;
  final VoidCallback onChangeTier;
  final Widget child;

  const SwipeActionTile({
    super.key,
    required this.id,
    required this.openId,
    required this.onRemove,
    required this.onChangeTier,
    required this.child,
  });

  @override
  State<SwipeActionTile> createState() => _SwipeActionTileState();
}

class _SwipeActionTileState extends State<SwipeActionTile>
    with SingleTickerProviderStateMixin {
  late final AnimationController _slide = AnimationController(
    vsync: this,
    lowerBound: -1,
    upperBound: 1,
    value: 0,
    duration: const Duration(milliseconds: 180),
  );

  @override
  void initState() {
    super.initState();
    widget.openId.addListener(_onOtherOpened);
  }

  @override
  void dispose() {
    widget.openId.removeListener(_onOtherOpened);
    _slide.dispose();
    super.dispose();
  }

  void _onOtherOpened() {
    if (widget.openId.value != widget.id && _slide.value != 0) close();
  }

  void close() => _slide.animateTo(0, curve: Curves.easeOut);

  void _onDragUpdate(DragUpdateDetails d) {
    _slide.value += d.delta.dx / SwipeActionTile.actionWidth;
  }

  void _onDragEnd(DragEndDetails d) {
    final v = d.primaryVelocity ?? 0;
    final target = v.abs() > 400
        ? v.sign
        : (_slide.value.abs() > 0.4 ? _slide.value.sign : 0.0);
    _slide.animateTo(target, curve: Curves.easeOut);
    if (target != 0) widget.openId.value = widget.id;
  }

  Widget _action(Color color, IconData icon, String label, VoidCallback onTap) {
    return Material(
      color: color,
      child: InkWell(
        onTap: onTap,
        child: SizedBox(
          width: SwipeActionTile.actionWidth,
          child:
              Icon(icon, color: Colors.white, size: 30, semanticLabel: label),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ClipRect(
      child: AnimatedBuilder(
        animation: _slide,
        builder: (context, child) {
          final x = _slide.value * SwipeActionTile.actionWidth;
          return Stack(
            children: [
              Positioned.fill(
                child: x == 0
                    ? const SizedBox.shrink()
                    : Align(
                        alignment: x > 0
                            ? Alignment.centerLeft
                            : Alignment.centerRight,
                        child: x > 0
                            ? _action(
                                const Color(0xFF1E6FD9),
                                Icons.keyboard_double_arrow_up,
                                "Change tier",
                                widget.onChangeTier)
                            : _action(
                                const Color(0xFFD32F2F),
                                Icons.delete_outline,
                                "Remove card",
                                widget.onRemove),
                      ),
              ),
              Transform.translate(offset: Offset(x, 0), child: child),
            ],
          );
        },
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onHorizontalDragUpdate: _onDragUpdate,
          onHorizontalDragEnd: _onDragEnd,
          onTap: () {
            if (_slide.value != 0) close();
          },
          child: ColoredBox(
            color: Theme.of(context).scaffoldBackgroundColor,
            child: widget.child,
          ),
        ),
      ),
    );
  }
}
