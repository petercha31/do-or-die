import 'package:flutter/material.dart';

import 'palette.dart';

class GuidePage extends StatelessWidget {
  const GuidePage({super.key});

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      children: const [
        _GuideIntro(),
        SizedBox(height: 16),
        _GuideBanner(
          color: Color(0xFFFF8A3D),
          title: '실패하면 앱이 막힙니다',
          body: '지키지 못하면 고른 앱이 그 시간 동안 열리지 않습니다.',
          icon: Icons.block,
        ),
        SizedBox(height: 12),
        _GuideBanner(
          color: Color(0xFF5C3D8F),
          title: '시작 전에 알림',
          body: '다짐이 시작되기 5분 전에 알려 드립니다.',
          icon: Icons.notifications_none,
        ),
      ],
    );
  }
}

class _GuideIntro extends StatelessWidget {
  const _GuideIntro();

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('사진으로 인증', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
              SizedBox(height: 4),
              Text(
                '끝나는 시각 전에 사진으로 확인합니다.',
                style: TextStyle(color: CPalette.muted),
              ),
            ],
          ),
        ),
        Container(
          width: 72,
          height: 72,
          decoration: const BoxDecoration(
            color: Color(0xFFE8F8EA),
            shape: BoxShape.circle,
          ),
          child: const Icon(Icons.photo_camera_outlined, color: CPalette.green, size: 32),
        ),
      ],
    );
  }
}

class _GuideBanner extends StatelessWidget {
  const _GuideBanner({
    required this.color,
    required this.title,
    required this.body,
    required this.icon,
  });

  final Color color;
  final String title;
  final String body;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(body, style: const TextStyle(color: Colors.white, height: 1.35)),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Icon(icon, color: Colors.white, size: 36),
          ],
        ),
      ),
    );
  }
}
