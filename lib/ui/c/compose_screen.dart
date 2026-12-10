import 'package:flutter/material.dart';

import 'palette.dart';

/// Daybook 작성 화면의 배치. 저장하지 않고 닫는다.
class ComposeScreen extends StatefulWidget {
  const ComposeScreen({super.key, required this.day});

  final DateTime day;

  @override
  State<ComposeScreen> createState() => _ComposeScreenState();
}

class _ComposeScreenState extends State<ComposeScreen> {
  final _title = TextEditingController();
  final _body = TextEditingController();

  @override
  void dispose() {
    _title.dispose();
    _body.dispose();
    super.dispose();
  }

  bool get _dirty => _title.text.trim().isNotEmpty || _body.text.trim().isNotEmpty;

  Future<void> _close() async {
    if (_dirty) {
      final discard = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          content: const Text('작성을 취소할까요?'),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('취소')),
            TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('버리기')),
          ],
        ),
      );
      if (discard != true || !mounted) {
        return;
      }
    }
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final day = widget.day;
    const weekdays = ['월요일', '화요일', '수요일', '목요일', '금요일', '토요일', '일요일'];
    return Scaffold(
      backgroundColor: CPalette.page,
      body: SafeArea(
        child: Column(
          children: [
            Row(
              children: [
                IconButton(onPressed: _close, icon: const Icon(Icons.arrow_back)),
                const Spacer(),
                IconButton(onPressed: _close, icon: const Icon(Icons.close)),
              ],
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${day.day}',
                    style: const TextStyle(
                      fontSize: 36,
                      fontWeight: FontWeight.w800,
                      color: CPalette.green,
                      height: 1,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${day.month}월',
                        style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
                      ),
                      Text(
                        '${day.year}, ${weekdays[day.weekday - 1]}',
                        style: const TextStyle(color: CPalette.muted),
                      ),
                    ],
                  ),
                  const Spacer(),
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                      _clock(DateTime.now()),
                      style: const TextStyle(
                        color: CPalette.greenBright,
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const Divider(height: 1, color: CPalette.line),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(24, 18, 24, 12),
                child: Column(
                  children: [
                    TextField(
                      controller: _title,
                      cursorColor: CPalette.fab,
                      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                      decoration: const InputDecoration(
                        hintText: '제목',
                        hintStyle: TextStyle(color: Color(0xFFB0B0B0), fontWeight: FontWeight.w500),
                        border: InputBorder.none,
                        isDense: true,
                      ),
                    ),
                    Expanded(
                      child: TextField(
                        controller: _body,
                        cursorColor: CPalette.fab,
                        expands: true,
                        maxLines: null,
                        textAlignVertical: TextAlignVertical.top,
                        decoration: const InputDecoration(
                          hintText: '여기에 다짐을 적으세요',
                          hintStyle: TextStyle(color: Color(0xFFB0B0B0)),
                          border: InputBorder.none,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const _ComposeTools(),
          ],
        ),
      ),
    );
  }

  String _clock(DateTime day) {
    final hour = day.hour % 12 == 0 ? 12 : day.hour % 12;
    final minute = day.minute.toString().padLeft(2, '0');
    final period = day.hour < 12 ? '오전' : '오후';
    return '$period $hour:$minute';
  }
}

class _ComposeTools extends StatelessWidget {
  const _ComposeTools();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
            decoration: BoxDecoration(
              color: CPalette.greenBright,
              borderRadius: BorderRadius.circular(24),
            ),
            child: const Row(
              children: [
                Icon(Icons.image_outlined, color: Colors.white, size: 22),
                SizedBox(width: 8),
                Icon(Icons.sell_outlined, color: Colors.white, size: 22),
              ],
            ),
          ),
          const SizedBox(width: 12),
          const Icon(Icons.mic_none, color: CPalette.muted),
        ],
      ),
    );
  }
}
