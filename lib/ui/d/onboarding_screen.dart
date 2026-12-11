import 'package:flutter/material.dart';

import '../../services/first_run/first_run.dart';
import '../../services/notifications/goal_reminders.dart';
import 'entry_screen.dart';
import 'first_quest_screen.dart';
import 'home_screen.dart';
import 'palette.dart';
import 'widgets.dart';

const _pages = [
  (
    Icons.edit_note,
    '한 줄로\n약속하세요',
    '지킬 일을 적으면 AI가 인증 방법과 시간을 정합니다.',
  ),
  (
    Icons.photo_camera_outlined,
    '시간 안에\n사진으로 증명',
    '인증 시간이 끝나기 전에 사진 한 장이면 됩니다.',
  ),
  (
    Icons.lock_outline,
    '못 지키면\n앱이 잠깁니다',
    '고른 앱은 인증 시간 동안 열리지 않습니다.',
  ),
  (
    Icons.notifications_active_outlined,
    '시작 전에\n알려 드릴게요',
    '시작 5분 전에 알림을 보냅니다. 다음 화면에서 허용을 눌러 주세요.',
  ),
];

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key, required this.signedIn});

  final bool signedIn;

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  var _page = 0;
  var _asking = false;

  bool get _last => _page == _pages.length - 1;

  Future<void> _next() async {
    if (!_last) {
      setState(() => _page++);
      return;
    }
    if (_asking) {
      return;
    }
    setState(() => _asking = true);
    try {
      await GoalReminders.instance.requestPermission();
    } catch (_) {
      // 허용 창을 띄우지 못해도 소개는 끝낸다.
    }
    await OnboardingGate.markSeen();
    if (!mounted) {
      return;
    }
    final Widget next = FirstQuest.photoPending
        ? FirstQuestScreen(signedIn: widget.signedIn)
        : widget.signedIn
        ? const HomeScreen()
        : const EntryScreen();
    Navigator.of(
      context,
    ).pushReplacement(MaterialPageRoute<void>(builder: (context) => next));
  }

  @override
  Widget build(BuildContext context) {
    final (icon, title, body) = _pages[_page];
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 24, 24, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  for (var i = 0; i < _pages.length; i++)
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      width: i == _page ? 24 : 8,
                      height: 8,
                      margin: const EdgeInsets.only(right: 6),
                      decoration: BoxDecoration(
                        color: i == _page ? DPalette.signal : DPalette.line,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                ],
              ),
              const Spacer(),
              Text(
                '0${_page + 1}',
                style: const TextStyle(
                  fontSize: 64,
                  fontWeight: FontWeight.w900,
                  height: 1,
                  color: DPalette.signal,
                ),
              ),
              const SizedBox(height: 16),
              Icon(icon, size: 36, color: DPalette.ink),
              const SizedBox(height: 16),
              Text(
                title,
                style: const TextStyle(
                  fontSize: 36,
                  height: 1.2,
                  fontWeight: FontWeight.w900,
                  letterSpacing: -0.8,
                  color: DPalette.ink,
                ),
              ),
              const SizedBox(height: 14),
              Text(
                body,
                style: const TextStyle(
                  fontSize: 16,
                  height: 1.5,
                  color: DPalette.sub,
                ),
              ),
              const Spacer(flex: 2),
              DButton(
                label: _last ? (_asking ? '확인 중' : '알림 허용하고 시작') : '다음',
                tone: _last ? DTone.signal : DTone.ink,
                onPressed: _asking ? null : _next,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
