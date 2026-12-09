import 'package:flutter/material.dart';

import '../../services/api/session_token.dart';
import '../../services/kakao/kakao_login.dart';
import 'entry_screen.dart';
import 'first_quest_screen.dart';
import 'home_screen.dart';
import 'onboarding_screen.dart';

/// 가운데 첫 글자가 줄어들며 왼쪽으로 이동하고, 나머지 글자가 이어서 나타난다.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  static const _lead = 'd';
  static const _rest = 'o or die';
  static const _style = TextStyle(
    fontSize: 34,
    fontWeight: FontWeight.w700,
    color: Color(0xFF111827),
    letterSpacing: -0.6,
    height: 1,
  );

  late final AnimationController _controller;
  var _animationDone = false;
  var _sessionReady = false;
  var _signedIn = false;
  var _left = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    )..forward();
    _controller.addStatusListener((status) {
      if (status != AnimationStatus.completed) {
        return;
      }
      _animationDone = true;
      _openNext();
    });
    _loadSession();
  }

  Future<void> _loadSession() async {
    try {
      _signedIn = await _hasLogin().timeout(const Duration(milliseconds: 800));
    } catch (_) {
      _signedIn = false;
    }
    await OnboardingGate.load();
    await FirstQuest.load();
    _sessionReady = true;
    _openNext();
  }

  Future<bool> _hasLogin() async {
    final kakao = await kakaoAccessToken();
    if (kakao != null) {
      return true;
    }
    final session = await readSessionToken();
    return session != null && session.isNotEmpty;
  }

  void _openNext() {
    if (!_animationDone || !_sessionReady || _left || !mounted) {
      return;
    }
    _left = true;
    final Widget next;
    if (!OnboardingGate.seen) {
      next = OnboardingScreen(signedIn: _signedIn);
    } else if (FirstQuest.photoPending) {
      next = FirstQuestScreen(signedIn: _signedIn);
    } else if (_signedIn) {
      next = const HomeScreen();
    } else {
      next = const EntryScreen();
    }
    Navigator.of(context).pushReplacement(
      PageRouteBuilder<void>(
        transitionDuration: const Duration(milliseconds: 240),
        pageBuilder: (context, animation, secondaryAnimation) => next,
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          return FadeTransition(opacity: animation, child: child);
        },
      ),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final lead = _measure(_lead);
    final rest = _measure(_rest);
    return Scaffold(
      backgroundColor: Color(0xFFF7F8FA),
      body: AnimatedBuilder(
        animation: _controller,
        builder: (context, child) {
          final t = _controller.value;
          final move = Curves.easeInOut.transform(_span(t, 0.28, 0.50));
          final reveal = Curves.easeOut.transform(_span(t, 0.55, 0.82));
          final scale = 1.5 - (0.5 * move);
          final travel = (rest.width / 2) * (1 - move);
          return Center(
            child: SizedBox(
              width: lead.width + rest.width,
              child: Row(
                children: [
                  Transform.translate(
                    offset: Offset(travel, 0),
                    child: Transform.scale(
                      scale: scale,
                      child: const Text(_lead, style: _style),
                    ),
                  ),
                  SizedBox(
                    width: rest.width,
                    child: ClipRect(
                      child: Align(
                        alignment: Alignment.centerLeft,
                        widthFactor: reveal,
                        child: const Text(_rest, style: _style),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  TextPainter _measure(String text) {
    return TextPainter(
      text: TextSpan(text: text, style: _style),
      textDirection: TextDirection.ltr,
    )..layout();
  }

  double _span(double t, double start, double end) {
    if (t <= start) {
      return 0;
    }
    if (t >= end) {
      return 1;
    }
    return (t - start) / (end - start);
  }
}
