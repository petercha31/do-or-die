import 'package:flutter/material.dart';

import 'b_palette.dart';

class BButton extends StatelessWidget {
  const BButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.outlined = false,
    this.expand = true,
    this.icon,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool outlined;
  final bool expand;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final child = icon == null
        ? Text(label)
        : Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 18),
              const SizedBox(width: 8),
              Text(label),
            ],
          );
    final style = TextButton.styleFrom(
      foregroundColor: outlined ? BPalette.ink : Colors.white,
      backgroundColor: outlined ? Colors.white : BPalette.accent,
      disabledForegroundColor: outlined ? BPalette.muted : Colors.white70,
      disabledBackgroundColor: outlined ? Colors.white : const Color(0xFF9AA6C2),
      minimumSize: Size(expand ? double.infinity : 0, 48),
      textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: outlined ? const BorderSide(color: BPalette.ink) : BorderSide.none,
      ),
    );
    return TextButton(onPressed: onPressed, style: style, child: child);
  }
}
