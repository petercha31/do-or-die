import 'package:flutter/material.dart';

import '../../services/goals/goal_store.dart';
import 'format.dart';
import 'palette.dart';

enum DTone { ink, signal, ghost, kakao }

class DWordmark extends StatelessWidget {
  const DWordmark({super.key, this.size = 22, this.color = DPalette.ink});

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Text.rich(
      TextSpan(
        children: [
          const TextSpan(text: 'do or '),
          const TextSpan(
            text: 'die',
            style: TextStyle(color: DPalette.signal),
          ),
          TextSpan(text: '.', style: TextStyle(color: color)),
        ],
      ),
      style: TextStyle(
        fontSize: size,
        fontWeight: FontWeight.w900,
        letterSpacing: -0.5,
        height: 1,
        color: color,
      ),
    );
  }
}

class DButton extends StatelessWidget {
  const DButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.tone = DTone.ink,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final DTone tone;

  @override
  Widget build(BuildContext context) {
    final (background, foreground) = switch (tone) {
      DTone.ink => (DPalette.ink, Colors.white),
      DTone.signal => (DPalette.signal, Colors.white),
      DTone.ghost => (Colors.transparent, DPalette.ink),
      DTone.kakao => (DPalette.kakao, const Color(0xFF191919)),
    };
    return SizedBox(
      width: double.infinity,
      height: 56,
      child: TextButton(
        onPressed: onPressed,
        style: TextButton.styleFrom(
          backgroundColor: background,
          foregroundColor: foreground,
          disabledBackgroundColor: tone == DTone.ghost
              ? Colors.transparent
              : DPalette.line,
          disabledForegroundColor: DPalette.faint,
          textStyle: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: tone == DTone.ghost
                ? const BorderSide(color: DPalette.line, width: 1.5)
                : BorderSide.none,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (icon != null) ...[Icon(icon, size: 20), const SizedBox(width: 8)],
            Flexible(child: Text(label, overflow: TextOverflow.ellipsis)),
          ],
        ),
      ),
    );
  }
}

class DCard extends StatelessWidget {
  const DCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(20),
    this.onTap,
    this.color = DPalette.surface,
    this.borderColor = DPalette.line,
  });

  final Widget child;
  final EdgeInsets padding;
  final VoidCallback? onTap;
  final Color color;
  final Color borderColor;

  @override
  Widget build(BuildContext context) {
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(22),
      side: BorderSide(color: borderColor),
    );
    return Material(
      color: color,
      shape: shape,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(padding: padding, child: child),
      ),
    );
  }
}

/// 뒤로 가기와 제목만 있는 화면 틀. [bottom]은 화면 아래에 붙는다.
class DPage extends StatelessWidget {
  const DPage({
    super.key,
    required this.title,
    required this.body,
    this.bottom,
    this.action,
  });

  final String title;
  final Widget body;
  final Widget? bottom;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 4, 8, 0),
              child: Row(
                children: [
                  IconButton(
                    tooltip: '뒤로',
                    onPressed: () => Navigator.of(context).maybePop(),
                    icon: const Icon(Icons.arrow_back, color: DPalette.ink),
                  ),
                  Expanded(
                    child: Text(
                      title,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: DPalette.ink,
                      ),
                    ),
                  ),
                  ?action,
                ],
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

class DLabel extends StatelessWidget {
  const DLabel(this.text, {super.key, this.color = DPalette.sub});

  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w800,
        letterSpacing: 1.2,
        color: color,
      ),
    );
  }
}

class DTag extends StatelessWidget {
  const DTag(this.look, {super.key});

  final DGoalLook look;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: look.soft,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: look.color.withValues(alpha: 0.25)),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 6,
              height: 6,
              decoration: BoxDecoration(
                color: look.color,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 6),
            Text(
              look.label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w800,
                color: look.color,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 목록 한 줄. 왼쪽에 시작 시각, 가운데에 다짐, 오른쪽에 상태.
class DGoalRow extends StatelessWidget {
  const DGoalRow({
    super.key,
    required this.goal,
    required this.now,
    required this.onTap,
  });

  final StoredGoal goal;
  final DateTime now;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final startAt = goal.startAt;
    final look = dLook(goal, now);
    final done = look.color == DPalette.pass || look.color == DPalette.fail;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        child: Row(
          children: [
            SizedBox(
              width: 56,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    startAt == null ? '--:--' : dClock(startAt),
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: DPalette.ink,
                      fontFeatures: [FontFeature.tabularFigures()],
                    ),
                  ),
                  if (startAt != null && !dSameDay(startAt, now))
                    Text(
                      '${startAt.month}/${startAt.day}',
                      style: const TextStyle(fontSize: 12, color: DPalette.sub),
                    ),
                ],
              ),
            ),
            Expanded(
              child: Text(
                goal.text,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 15,
                  height: 1.35,
                  fontWeight: FontWeight.w600,
                  color: done ? DPalette.sub : DPalette.ink,
                ),
              ),
            ),
            const SizedBox(width: 12),
            DTag(look),
          ],
        ),
      ),
    );
  }
}

class DDivided extends StatelessWidget {
  const DDivided({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (var i = 0; i < children.length; i++) ...[
          if (i > 0)
            const Divider(
              height: 1,
              thickness: 1,
              indent: 20,
              endIndent: 20,
              color: DPalette.line,
            ),
          children[i],
        ],
      ],
    );
  }
}

class DInfoRow extends StatelessWidget {
  const DInfoRow({
    super.key,
    required this.label,
    required this.value,
    this.detail = '',
  });

  final String label;
  final String value;
  final String detail;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 72,
            child: Text(
              label,
              style: const TextStyle(fontSize: 14, color: DPalette.sub),
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 15,
                    height: 1.35,
                    fontWeight: FontWeight.w700,
                    color: DPalette.ink,
                  ),
                ),
                if (detail.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    detail,
                    style: const TextStyle(
                      fontSize: 13,
                      height: 1.4,
                      color: DPalette.sub,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
