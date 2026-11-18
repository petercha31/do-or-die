import 'package:flutter/material.dart';

import 'ui_version.dart';

/// 디버그에서 A와 B를 바꾼다. 릴리스 빌드에는 넣지 않는다.
class UiVersionSwitch extends StatelessWidget {
  const UiVersionSwitch({super.key, required this.onChanged});

  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    final current = UiVersion.current;
    final label = current == AppUi.a ? 'UI A' : 'UI B';
    return Material(
      color: const Color(0xFF111111),
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        onTap: () async {
          final next = current == AppUi.a ? AppUi.b : AppUi.a;
          await UiVersion.select(next);
          onChanged();
        },
        borderRadius: BorderRadius.circular(20),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Text(label, style: const TextStyle(color: Colors.white)),
        ),
      ),
    );
  }
}
