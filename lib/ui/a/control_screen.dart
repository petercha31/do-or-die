import 'package:flutter/material.dart';

import '../ui_version.dart';
import 'home_screen.dart';
import 'widgets/app_button.dart';

/// 통제에 걸렸을 때 여는 화면.
class ControlScreen extends StatelessWidget {
  const ControlScreen({super.key});

  static const routeName = controlRouteName;

  void _openHome(BuildContext context) {
    final navigator = Navigator.of(context);
    if (navigator.canPop()) {
      navigator.pop();
      return;
    }
    navigator.pushReplacement(
      MaterialPageRoute<void>(builder: (context) => const HomeScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Expanded(
                child: Center(
                  child: Text('통제중입니다'),
                ),
              ),
              AppButton(
                label: '홈 화면',
                onPressed: () => _openHome(context),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
