import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../theme/beelapay_theme.dart';

/// A numeric-only entry field rendered as masked dots (used for the
/// transaction PIN and, by reuse, the OTP code) — the underlying
/// [TextField] is kept off-screen/invisible so the platform's real numeric
/// keyboard still drives it, while [digits] is what's actually displayed.
class PinDotsInput extends StatefulWidget {
  const PinDotsInput({
    super.key,
    required this.length,
    required this.onCompleted,
    this.onChanged,
    this.obscure = true,
    this.autofocus = true,
  });

  final int length;
  final ValueChanged<String> onCompleted;
  final ValueChanged<String>? onChanged;
  final bool obscure;
  final bool autofocus;

  @override
  State<PinDotsInput> createState() => PinDotsInputState();
}

class PinDotsInputState extends State<PinDotsInput> {
  final _controller = TextEditingController();
  final _focusNode = FocusNode();

  @override
  void dispose() {
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void clear() => _controller.clear();

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => _focusNode.requestFocus(),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(widget.length, (i) {
              final filled = i < _controller.text.length;
              return Container(
                margin: const EdgeInsets.symmetric(horizontal: 8),
                width: 18,
                height: 18,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: filled ? BeelapayColors.emerald500 : BeelapayColors.surface100,
                  border: Border.all(color: filled ? BeelapayColors.emerald500 : BeelapayColors.ink300, width: 1.5),
                ),
              );
            }),
          ),
          Opacity(
            opacity: 0,
            child: SizedBox(
              width: 1,
              height: 1,
              child: TextField(
                controller: _controller,
                focusNode: _focusNode,
                autofocus: widget.autofocus,
                keyboardType: TextInputType.number,
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(widget.length),
                ],
                onChanged: (value) {
                  setState(() {});
                  widget.onChanged?.call(value);
                  if (value.length == widget.length) widget.onCompleted(value);
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}
