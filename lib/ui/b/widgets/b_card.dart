import 'package:flutter/material.dart';

import 'b_palette.dart';

class BCard extends StatelessWidget {
  const BCard({super.key, required this.child, this.padding = const EdgeInsets.all(16)});

  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: BPalette.line),
      ),
      child: Padding(padding: padding, child: child),
    );
  }
}

class BDivided extends StatelessWidget {
  const BDivided({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (var i = 0; i < children.length; i++) ...[
          if (i > 0) const Divider(height: 1, color: BPalette.line),
          children[i],
        ],
      ],
    );
  }
}
