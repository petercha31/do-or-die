import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:sqflite/sqflite.dart';

import '../../services/gemini/api_key.dart';
import '../../services/gemini/gemini_service.dart';
import '../../services/gemini/object_sighting.dart';
import '../../services/gemini/prompts.dart';
import 'entry_screen.dart';
import 'home_screen.dart';
import 'widgets/b_button.dart';
import 'widgets/b_card.dart';
import 'widgets/b_palette.dart';

enum FirstQuestStep { photo, pledge, done }

/// 첫 실행 퀘스트 진행. 테스트는 저장소를 읽거나 쓰지 않는다.
class FirstQuest {
  FirstQuest._();

  static var remember = true;
  static var step = FirstQuestStep.photo;

  static bool get photoPending => step == FirstQuestStep.photo;

  static bool get pledgePending => step == FirstQuestStep.pledge;

  static Future<void> load() async {
    if (!remember) {
      return;
    }
    try {
      final file = await _file();
      if (!await file.exists()) {
        step = FirstQuestStep.photo;
        return;
      }
      step = switch ((await file.readAsString()).trim()) {
        'pledge' => FirstQuestStep.pledge,
        'done' => FirstQuestStep.done,
        _ => FirstQuestStep.photo,
      };
    } catch (_) {
      step = FirstQuestStep.photo;
    }
  }

  static Future<void> markPhotoDone() async {
    step = FirstQuestStep.pledge;
    await _write('pledge');
  }

  static Future<void> markDone() async {
    step = FirstQuestStep.done;
    await _write('done');
  }

  static Future<void> _write(String value) async {
    if (!remember) {
      return;
    }
    try {
      final file = await _file();
      await file.writeAsString(value);
    } catch (_) {
      return;
    }
  }

  static Future<File> _file() async {
    final directory = await getDatabasesPath();
    return File('$directory/first_quest.txt');
  }
}

class QuestPhoto {
  const QuestPhoto({required this.bytes, required this.mimeType});

  final Uint8List bytes;
  final String mimeType;
}

class FirstQuestScreen extends StatefulWidget {
  const FirstQuestScreen({
    super.key,
    required this.signedIn,
    this.takePhoto,
    this.describePhoto,
  });

  final bool signedIn;
  final Future<QuestPhoto?> Function()? takePhoto;
  final Future<ObjectSighting> Function(QuestPhoto photo)? describePhoto;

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
      final photo = await (widget.takePhoto ?? _camera)();
      if (photo == null) {
        return;
      }
      final sighting = await (widget.describePhoto ?? _describe)(photo);
      if (!mounted) {
        return;
      }
      setState(() => _sighting = sighting);
    } catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _error = error is StateError
            ? error.message
            : '사진을 읽지 못했습니다. 다시 찍어 주세요.';
      });
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  Future<QuestPhoto?> _camera() async {
    final photo = await ImagePicker().pickImage(
      source: ImageSource.camera,
      maxWidth: 1600,
      maxHeight: 1600,
      imageQuality: 80,
    );
    if (photo == null) {
      return null;
    }
    return QuestPhoto(
      bytes: await photo.readAsBytes(),
      mimeType: photo.mimeType ?? 'image/jpeg',
    );
  }

  Future<ObjectSighting> _describe(QuestPhoto photo) async {
    final apiKey = await loadGeminiApiKey();
    if (apiKey == null) {
      throw StateError('GEMINI_API_KEY가 없습니다');
    }
    final response = await GeminiService(apiKey: apiKey).generateWithImage(
      GeminiPrompts.nearbyObject,
      photo.bytes,
      photo.mimeType,
    );
    return parseObjectSighting(response ?? '');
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
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
          child: sighting == null
              ? _Task(busy: _busy, error: _error, onShoot: _shoot)
              : _Reward(
                  sighting: sighting,
                  signedIn: widget.signedIn,
                  onNext: _next,
                ),
        ),
      ),
    );
  }
}

class _Task extends StatelessWidget {
  const _Task({required this.busy, required this.error, required this.onShoot});

  final bool busy;
  final String? error;
  final VoidCallback onShoot;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          '퀘스트 1 / 2',
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w700,
            color: BPalette.accent,
          ),
        ),
        const SizedBox(height: 12),
        const Text(
          '바로 앞에 있는\n물건을 찍어 주세요',
          style: TextStyle(
            fontSize: 32,
            fontWeight: FontWeight.w800,
            height: 1.25,
            color: BPalette.ink,
          ),
        ),
        const SizedBox(height: 12),
        const Text(
          '무엇이든 좋습니다. 어떤 물건인지 알려 주고, 칭찬으로 보답합니다.',
          style: TextStyle(fontSize: 16, height: 1.45, color: BPalette.muted),
        ),
        const Spacer(),
        if (error != null) ...[
          Text(
            error!,
            style: const TextStyle(
              fontSize: 14,
              height: 1.4,
              color: BPalette.red,
            ),
          ),
          const SizedBox(height: 12),
        ],
        BButton(
          label: busy ? '살펴보는 중' : '사진 찍기',
          icon: Icons.photo_camera_outlined,
          onPressed: busy ? null : onShoot,
        ),
      ],
    );
  }
}

class _Reward extends StatelessWidget {
  const _Reward({
    required this.sighting,
    required this.signedIn,
    required this.onNext,
  });

  final ObjectSighting sighting;
  final bool signedIn;
  final VoidCallback onNext;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          '보상',
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w700,
            color: BPalette.accent,
          ),
        ),
        const SizedBox(height: 12),
        Text(
          sighting.name,
          style: const TextStyle(
            fontSize: 32,
            fontWeight: FontWeight.w800,
            height: 1.25,
            color: BPalette.ink,
          ),
        ),
        const SizedBox(height: 12),
        Text(
          sighting.explain,
          style: const TextStyle(
            fontSize: 16,
            height: 1.45,
            color: BPalette.ink,
          ),
        ),
        const SizedBox(height: 16),
        DecoratedBox(
          decoration: BoxDecoration(
            color: const Color(0xFFE8EEFB),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  '칭찬',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: BPalette.accent,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  sighting.praise,
                  style: const TextStyle(
                    fontSize: 16,
                    height: 1.45,
                    fontWeight: FontWeight.w700,
                    color: BPalette.ink,
                  ),
                ),
              ],
            ),
          ),
        ),
        const Spacer(),
        BButton(label: signedIn ? '홈에서 다짐하기' : '로그인하고 다짐하기', onPressed: onNext),
      ],
    );
  }
}

class PledgeQuestCard extends StatelessWidget {
  const PledgeQuestCard({super.key});

  @override
  Widget build(BuildContext context) {
    return BCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: const [
          Text(
            '퀘스트 2 / 2',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: BPalette.accent,
            ),
          ),
          SizedBox(height: 8),
          Text(
            '다짐을 한 줄 등록하세요',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: BPalette.ink,
            ),
          ),
          SizedBox(height: 6),
          Text(
            '무엇이든 가능합니다. 등록하면 보상을 드립니다.',
            style: TextStyle(fontSize: 14, height: 1.4, color: BPalette.muted),
          ),
        ],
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
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                '보상',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: BPalette.accent,
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                '다짐을 등록했어요',
                style: TextStyle(
                  fontSize: 32,
                  fontWeight: FontWeight.w800,
                  height: 1.25,
                  color: BPalette.ink,
                ),
              ),
              const SizedBox(height: 16),
              DecoratedBox(
                decoration: BoxDecoration(
                  color: const Color(0xFFE8EEFB),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(
                    sentence,
                    style: const TextStyle(
                      fontSize: 18,
                      height: 1.4,
                      fontWeight: FontWeight.w800,
                      color: BPalette.ink,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                '한 줄을 적은 것만으로 시작입니다. 이제 그 시간 안에 지키면 됩니다.',
                style: TextStyle(
                  fontSize: 16,
                  height: 1.45,
                  color: BPalette.ink,
                ),
              ),
              const Spacer(),
              BButton(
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
