import 'package:flutter/material.dart';

import 'format.dart';
import 'home_screen.dart';
import 'palette.dart';
import 'session.dart';
import 'widgets.dart';

class EntryScreen extends StatefulWidget {
  const EntryScreen({super.key});

  @override
  State<EntryScreen> createState() => _EntryScreenState();
}

class _EntryScreenState extends State<EntryScreen> {
  var _busy = false;

  Future<void> _kakao() async {
    if (_busy) {
      return;
    }
    setState(() => _busy = true);
    try {
      final account = await connectKakao();
      if (!mounted) {
        return;
      }
      if (account == null) {
        dToast(context, '로그인을 취소했습니다');
        return;
      }
      Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(builder: (context) => const HomeScreen()),
      );
    } catch (error) {
      if (mounted) {
        dToast(context, '로그인하지 못했습니다: ${dErrorText(error)}');
      }
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 32, 24, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const DWordmark(size: 26),
              const Spacer(),
              const Text(
                '말한 건\n지킵니다.',
                style: TextStyle(
                  fontSize: 44,
                  height: 1.15,
                  fontWeight: FontWeight.w900,
                  letterSpacing: -1,
                  color: DPalette.ink,
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                '약속과 점수를 계정에 남기려면 로그인이 필요합니다.',
                style: TextStyle(fontSize: 16, height: 1.45, color: DPalette.sub),
              ),
              const Spacer(),
              DButton(
                label: _busy ? '로그인 중' : '카카오로 계속',
                tone: DTone.kakao,
                onPressed: _busy ? null : _kakao,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
