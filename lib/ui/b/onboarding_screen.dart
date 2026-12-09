import 'dart:io';

import 'package:flutter/material.dart';
import 'package:sqflite/sqflite.dart';

import '../../services/notifications/goal_reminders.dart';
import 'entry_screen.dart';
import 'first_quest_screen.dart';
import 'home_screen.dart';
import 'widgets/b_button.dart';
import 'widgets/b_palette.dart';

/// 첫 실행에서 온보딩을 봤는지. 테스트는 저장소를 읽거나 쓰지 않는다.
class OnboardingGate {
  OnboardingGate._();

  static var remember = true;
  static var seen = false;

  static Future<void> load() async {
    if (!remember) {
      return;
    }
    try {
      final file = await _file();
      seen = await file.exists();
    } catch (_) {
      seen = false;
    }
  }

  static Future<void> markSeen() async {
    seen = true;
    if (!remember) {
      return;
    }
    try {
      final file = await _file();
      await file.writeAsString('1');
    } catch (_) {
      return;
    }
  }

  static Future<File> _file() async {
    final directory = await getDatabasesPath();
    return File('$directory/onboarding_seen.txt');
  }
}

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key, required this.signedIn});

  final bool signedIn;

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  var _step = 0;
  var _asking = false;

  Future<void> _finish() async {
    await OnboardingGate.markSeen();
    if (!mounted) {
      return;
    }
    final next = FirstQuest.photoPending
        ? FirstQuestScreen(signedIn: widget.signedIn)
        : widget.signedIn
        ? const HomeScreen()
        : const EntryScreen();
    Navigator.of(
      context,
    ).pushReplacement(MaterialPageRoute<void>(builder: (context) => next));
  }

  Future<void> _allow() async {
    if (_asking) {
      return;
    }
    setState(() => _asking = true);
    try {
      await GoalReminders.instance.requestPermission();
    } catch (_) {
      // 허용 창을 띄우지 못해도 온보딩은 끝낸다.
    }
    await _finish();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
          child: switch (_step) {
            0 => _IntroPage(onNext: () => setState(() => _step = 1)),
            1 => _BenefitPage(onNext: () => setState(() => _step = 2)),
            _ => _PermissionPage(asking: _asking, onAllow: _allow),
          },
        ),
      ),
    );
  }
}

class _IntroPage extends StatelessWidget {
  const _IntroPage({required this.onNext});

  final VoidCallback onNext;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          '다짐을 적고\n시간 안에 지키세요',
          style: TextStyle(
            fontSize: 32,
            fontWeight: FontWeight.w800,
            height: 1.25,
            color: BPalette.ink,
          ),
        ),
        const SizedBox(height: 12),
        const Text(
          '끝나는 시각을 정하고, 그 안에 사진으로 인증합니다.',
          style: TextStyle(fontSize: 16, height: 1.45, color: BPalette.muted),
        ),
        const SizedBox(height: 28),
        const _ValueCard(
          icon: Icons.photo_camera_outlined,
          title: '사진으로 인증',
          body: '끝나는 시각 전에 사진으로 다짐을 확인합니다.',
        ),
        const SizedBox(height: 12),
        const _ValueCard(
          icon: Icons.block,
          title: '실패하면 앱이 막힙니다',
          body: '고른 앱은 그 시간 동안 열리지 않습니다.',
        ),
        const Spacer(),
        BButton(label: '다음', onPressed: onNext),
      ],
    );
  }
}

class _BenefitPage extends StatelessWidget {
  const _BenefitPage({required this.onNext});

  final VoidCallback onNext;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const Text(
          'do or die',
          style: TextStyle(
            fontSize: 28,
            fontWeight: FontWeight.w800,
            color: BPalette.accent,
          ),
        ),
        const SizedBox(height: 24),
        const Expanded(
          child: SingleChildScrollView(
            child: Column(
              children: [
                _OutlineCard(
                  icon: Icons.edit_outlined,
                  title: '한 줄로 다짐',
                  body: '오늘 지킬 일을 적습니다.',
                ),
                SizedBox(height: 12),
                _OutlineCard(
                  icon: Icons.photo_camera_outlined,
                  title: '사진으로 인증',
                  body: '끝나는 시각 전에 사진으로 확인합니다.',
                ),
                SizedBox(height: 12),
                _OutlineCard(
                  icon: Icons.block,
                  title: '실패하면 통제',
                  body: '고른 앱은 그 시간 동안 열리지 않습니다.',
                ),
                SizedBox(height: 12),
                _OutlineCard(
                  icon: Icons.notifications_outlined,
                  title: '시작 전에 알림',
                  body: '시작 5분 전에 알려 줍니다.',
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        BButton(label: '다음', onPressed: onNext),
      ],
    );
  }
}

class _PermissionPage extends StatelessWidget {
  const _PermissionPage({required this.asking, required this.onAllow});

  final bool asking;
  final VoidCallback onAllow;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          '알림을\n허용해 주세요',
          style: TextStyle(
            fontSize: 32,
            fontWeight: FontWeight.w800,
            height: 1.25,
            color: BPalette.ink,
          ),
        ),
        const SizedBox(height: 12),
        const Text(
          '다짐이 시작되기 전에 알려 드립니다. 알림을 켜고 바로 인증하세요.',
          style: TextStyle(fontSize: 16, height: 1.45, color: BPalette.muted),
        ),
        const SizedBox(height: 28),
        const _ValueCard(
          icon: Icons.notifications_outlined,
          title: '시작 5분 전',
          body: '다짐이 시작되기 전에 알림을 받습니다.',
        ),
        const SizedBox(height: 12),
        const _ValueCard(
          icon: Icons.schedule_outlined,
          title: '시간을 놓치지 않기',
          body: '인증 시각을 넘기기 전에 다시 확인합니다.',
        ),
        const Spacer(),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            color: Color(0xFFE8EEFB),
            borderRadius: BorderRadius.circular(12),
          ),
          child: const Text(
            '곧 나타나는 화면에서 허용을 눌러주세요',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontWeight: FontWeight.w700,
              color: BPalette.accent,
            ),
          ),
        ),
        const SizedBox(height: 12),
        BButton(
          label: asking ? '확인 중' : '확인',
          onPressed: asking ? null : onAllow,
        ),
      ],
    );
  }
}

class _ValueCard extends StatelessWidget {
  const _ValueCard({
    required this.icon,
    required this.title,
    required this.body,
  });

  final IconData icon;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: BPalette.background,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Icon(icon, size: 36, color: BPalette.ink),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: BPalette.ink,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    body,
                    style: const TextStyle(
                      fontSize: 14,
                      height: 1.4,
                      color: BPalette.muted,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _OutlineCard extends StatelessWidget {
  const _OutlineCard({
    required this.icon,
    required this.title,
    required this.body,
  });

  final IconData icon;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: BPalette.line),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            DecoratedBox(
              decoration: BoxDecoration(
                color: BPalette.background,
                borderRadius: BorderRadius.circular(12),
              ),
              child: SizedBox(
                width: 48,
                height: 48,
                child: Icon(icon, color: BPalette.ink),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: BPalette.ink,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    body,
                    style: const TextStyle(
                      fontSize: 14,
                      height: 1.4,
                      color: BPalette.muted,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
