import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../services/first_run/first_run.dart';
import '../../services/gemini/api_key.dart';
import '../../services/gemini/gemini_service.dart';
import '../../services/gemini/object_sighting.dart';
import '../../services/gemini/prompts.dart';
import 'entry_screen.dart';
import 'home_screen.dart';
import 'palette.dart';
import 'session.dart';
import 'widgets.dart';

/// 첫 퀘스트: 눈앞의 물건을 찍으면 AI가 알아보고 칭찬한다.
class FirstQuestScreen extends StatefulWidget {
  const FirstQuestScreen({super.key, required this.signedIn});

  final bool signedIn;

  @override
  State<FirstQuestScreen> createState() => _FirstQuestScreenState();
}

class _FirstQuestScreenState extends State<FirstQuestScreen> {
  var _busy = false;
  ObjectSighting? _sighting;
  String? _error;

  Future<void> _shoot() async {
    if (_busy) {
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final photo = await ImagePicker().pickImage(
        source: ImageSource.camera,
        maxWidth: 1600,
        maxHeight: 1600,
        imageQuality: 80,
      );
      if (photo == null) {
        return;
      }
      final apiKey = await loadGeminiApiKey();
      if (apiKey == null) {
        throw StateError('GEMINI_API_KEY가 없습니다');
      }
      final response = await GeminiService(apiKey: apiKey).generateWithImage(
        GeminiPrompts.nearbyObject,
        await photo.readAsBytes(),
        photo.mimeType ?? 'image/jpeg',
      );
      final sighting = parseObjectSighting(response ?? '');
      if (mounted) {
        setState(() => _sighting = sighting);
      }
    } catch (error) {
      if (mounted) {
        setState(() {
          _error = error is StateError
              ? dErrorText(error)
              : '사진을 읽지 못했습니다. 다시 찍어 주세요.';
        });
      }
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  Future<void> _next() async {
    await FirstQuest.markPhotoDone();
    if (!mounted) {
      return;
    }
    final next = widget.signedIn ? const HomeScreen() : const EntryScreen();
    Navigator.of(
      context,
    ).pushReplacement(MaterialPageRoute<void>(builder: (context) => next));
  }

  @override
  Widget build(BuildContext context) {
    final sighting = _sighting;
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 24, 24, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              DLabel(
                sighting == null ? '첫 퀘스트 · 1/2' : '퀘스트 완료',
                color: DPalette.signal,
              ),
              const SizedBox(height: 16),
              Expanded(
                child: sighting == null
                    ? _Task(error: _error)
                    : _Reward(sighting: sighting),
              ),
              DButton(
                label: sighting != null
                    ? (widget.signedIn ? '첫 약속 하러 가기' : '로그인하고 약속하기')
                    : _busy
                    ? '살펴보는 중'
                    : '사진 찍기',
                icon: sighting == null ? Icons.photo_camera : null,
                tone: sighting == null ? DTone.signal : DTone.ink,
                onPressed: _busy ? null : (sighting == null ? _shoot : _next),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Task extends StatelessWidget {
  const _Task({required this.error});

  final String? error;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          '눈앞에 있는\n물건을 찍어 보세요',
          style: TextStyle(
            fontSize: 34,
            height: 1.2,
            fontWeight: FontWeight.w900,
            color: DPalette.ink,
          ),
        ),
        const SizedBox(height: 14),
        const Text(
          '사진 인증이 어떻게 동작하는지 먼저 경험해 봅니다. 무엇이든 괜찮습니다.',
          style: TextStyle(fontSize: 16, height: 1.5, color: DPalette.sub),
        ),
        const Spacer(),
        if (error != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: Text(
              error!,
              style: const TextStyle(height: 1.4, color: DPalette.fail),
            ),
          ),
      ],
    );
  }
}

class _Reward extends StatelessWidget {
  const _Reward({required this.sighting});

  final ObjectSighting sighting;

  @override
  Widget build(BuildContext context) {
    return ListView(
      children: [
        Text(
          sighting.name,
          style: const TextStyle(
            fontSize: 34,
            height: 1.2,
            fontWeight: FontWeight.w900,
            color: DPalette.ink,
          ),
        ),
        const SizedBox(height: 12),
        Text(
          sighting.explain,
          style: const TextStyle(fontSize: 16, height: 1.5, color: DPalette.ink),
        ),
        const SizedBox(height: 20),
        DCard(
          color: DPalette.signalSoft,
          borderColor: DPalette.signalSoft,
          child: Text(
            sighting.praise,
            style: const TextStyle(
              fontSize: 17,
              height: 1.45,
              fontWeight: FontWeight.w800,
              color: DPalette.ink,
            ),
          ),
        ),
      ],
    );
  }
}

/// 홈 위에 띄우는 두 번째 퀘스트 안내.
class PledgeQuestCard extends StatelessWidget {
  const PledgeQuestCard({super.key});

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.only(bottom: 12),
      child: DCard(
        color: DPalette.signalSoft,
        borderColor: DPalette.signalSoft,
        child: Row(
          children: [
            Icon(Icons.flag_outlined, color: DPalette.signal),
            SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  DLabel('첫 퀘스트 · 2/2', color: DPalette.signal),
                  SizedBox(height: 4),
                  Text(
                    '아래 칸에 첫 약속을 적어 보세요',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: DPalette.ink,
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

class PledgeQuestReward extends StatelessWidget {
  const PledgeQuestReward({super.key, required this.sentence});

  final String sentence;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 24, 24, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const DLabel('퀘스트 완료', color: DPalette.signal),
              const Spacer(),
              const Text(
                '첫 약속을\n걸었습니다',
                style: TextStyle(
                  fontSize: 36,
                  height: 1.2,
                  fontWeight: FontWeight.w900,
                  color: DPalette.ink,
                ),
              ),
              const SizedBox(height: 20),
              DCard(
                child: Text(
                  sentence,
                  style: const TextStyle(
                    fontSize: 18,
                    height: 1.4,
                    fontWeight: FontWeight.w800,
                    color: DPalette.ink,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                '적는 순간 시작입니다. 이제 시간 안에 지키기만 하면 됩니다.',
                style: TextStyle(fontSize: 16, height: 1.5, color: DPalette.sub),
              ),
              const Spacer(flex: 2),
              DButton(
                label: '확인',
                onPressed: () => Navigator.of(context).pop(),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
