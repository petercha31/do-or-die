import 'package:flutter/material.dart';

import 'b_palette.dart';

class BPage extends StatelessWidget {
  const BPage({
    super.key,
    required this.title,
    required this.body,
    this.action,
    this.bottom,
  });

  final String title;
  final Widget body;
  final Widget? action;
  final Widget? bottom;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: BPalette.background,
      body: SafeArea(
        child: Column(
          children: [
            SizedBox(
              height: 48,
              child: NavigationToolbar(
                leading: IconButton(
                  onPressed: () => Navigator.of(context).maybePop(),
                  icon: const Icon(Icons.arrow_back, color: BPalette.ink),
                ),
                middle: Text(
                  title,
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: BPalette.ink,
                  ),
                ),
                trailing: action ?? const SizedBox(width: 48),
              ),
            ),
            Expanded(child: body),
            if (bottom != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                child: bottom,
              ),
          ],
        ),
      ),
    );
  }
}
