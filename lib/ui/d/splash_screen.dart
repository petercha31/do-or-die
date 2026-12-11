import 'package:flutter/material.dart';

import '../../services/api/session_token.dart';
import '../../services/first_run/first_run.dart';
import '../../services/kakao/kakao_login.dart';
import 'entry_screen.dart';
import 'first_quest_screen.dart';
import 'home_screen.dart';
import 'onboarding_screen.dart';
import 'palette.dart';
import 'widgets.dart';

/// 로고를 보여 주는 동안 로그인과 첫 실행 상태를 읽고 다음 화면을 고른다.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    _route();
  }

  Future<void> _route() async {
    final results = await Future.wait<Object?>([
      Future<void>.delayed(const Duration(milliseconds: 900)),
      _signedIn(),
      OnboardingGate.load(),
      FirstQuest.load(),
    ]);
    final signedIn = results[1] == true;
    if (!mounted) {
      return;
    }
    final Widget next;
    if (!OnboardingGate.seen) {
      next = OnboardingScreen(signedIn: signedIn);
    } else if (FirstQuest.photoPending) {
      next = FirstQuestScreen(signedIn: signedIn);
    } else if (signedIn) {
      next = const HomeScreen();
    } else {
      next = const EntryScreen();
    }
    Navigator.of(context).pushReplacement(
      PageRouteBuilder<void>(
        transitionDuration: const Duration(milliseconds: 240),
        pageBuilder: (context, animation, secondaryAnimation) => next,
        transitionsBuilder: (context, animation, secondaryAnimation, child) =>
            FadeTransition(opacity: animation, child: child),
      ),
    );
  }

  Future<bool> _signedIn() async {
    try {
      final kakao = await kakaoAccessToken().timeout(
        const Duration(milliseconds: 800),
      );
      if (kakao != null) {
        return true;
      }
      final session = await readSessionToken();
      return session != null && session.isNotEmpty;
    } catch (_) {
      return false;
    }
  }

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      backgroundColor: DPalette.ink,
      body: Center(child: DWordmark(size: 36, color: Colors.white)),
    );
  }
}
