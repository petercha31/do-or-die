import 'package:flutter/material.dart';

import '../../services/api/account_score.dart';
import '../../services/api/goal_sync.dart';
import '../../services/api/sync_log.dart';
import '../../services/goals/goal_store.dart';
import '../../services/notifications/goal_reminders.dart';
import 'account_screen.dart';
import 'first_quest_screen.dart';
import 'calendar_screen.dart';
import 'detail_screen.dart';
import 'goal_status.dart';
import 'registered_goal.dart';
import 'settings_screen.dart';
import 'verify_screen.dart';
import '../../widgets/reminder_delay_notice.dart';
import 'widgets/b_button.dart';
import 'widgets/b_card.dart';
import 'widgets/b_palette.dart';
import 'widgets/schedule_row.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, this.schedules});

  static const pledgeFieldCollapsedHeight = 48.0;
  static const pledgeFieldExpandedHeight = 148.0;

  /// 테스트를 위해 저장소 대신 이 목록을 보여 준다. 없으면 저장된 일정을 불러온다.
  final List<StoredGoal>? schedules;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with WidgetsBindingObserver {
  final _goals = <StoredGoal>[];
  final _pledgeController = TextEditingController();
  final _pledgeFocus = FocusNode();
  Future<void> _goalActions = Future<void>.value();
  var _refreshing = false;
  var _keyboardInset = 0.0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _pledgeFocus.addListener(_onPledgeFocus);
    final schedules = widget.schedules;
    if (schedules != null) {
      _goals.addAll(schedules);
      return;
    }
    _queue(_open);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _pledgeFocus.removeListener(_onPledgeFocus);
    _pledgeController.dispose();
    _pledgeFocus.dispose();
    super.dispose();
  }

  @override
  void didChangeMetrics() {
    final views = WidgetsBinding.instance.platformDispatcher.views;
    final inset = views.isEmpty ? 0.0 : views.first.viewInsets.bottom;
    if (_keyboardInset > 0 && inset == 0 && _pledgeFocus.hasFocus) {
      _pledgeFocus.unfocus();
    }
    _keyboardInset = inset;
  }

  void _onPledgeFocus() {
    if (mounted) {
      setState(() {});
    }
  }

  void _queue(Future<void> Function() action) {
    _goalActions = _goalActions.then((_) => action()).catchError((
      Object error,
      StackTrace stack,
    ) {
      logSyncError('b home queued goal action', error, stack);
    });
  }

  Future<void> _open() async {
    await FirstQuest.load();
    if (mounted) {
      setState(() {});
    }
    await _loadGoals();
  }

  Future<void> _loadGoals() async {
    await _readLocal();
    try {
      await GoalSyncService.syncIfSignedIn();
    } catch (error, stackTrace) {
      logSyncError('b home syncIfSignedIn', error, stackTrace);
      return;
    }
    await _readLocal();
  }

  Future<void> _readLocal() async {
    try {
      final goals = await GoalStore.instance.listChronological();
      if (!mounted) {
        return;
      }
      setState(() {
        _goals
          ..clear()
          ..addAll(goals);
      });
    } catch (error, stackTrace) {
      logSyncError('b home list', error, stackTrace);
      _showMessage('일정을 불러오지 못했습니다');
    }
  }

  Future<void> _refresh() async {
    if (_refreshing) {
      return;
    }
    setState(() => _refreshing = true);
    try {
      await GoalSyncService.refreshAccountGoals();
      if (!mounted) {
        return;
      }
      await _readLocal();
      _showMessage('목록을 가져왔습니다');
    } catch (error, stackTrace) {
      logSyncError('b home refresh', error, stackTrace);
      _showMessage('목록을 가져오지 못했습니다: $error');
    } finally {
      if (mounted) {
        setState(() => _refreshing = false);
      }
    }
  }

  Future<void> _register() async {
    final sentence = _pledgeController.text.trim();
    if (sentence.isEmpty) {
      _showMessage('다짐을 입력해 주세요');
      return;
    }
    final registered = await Navigator.of(context).push<RegisteredGoal>(
      MaterialPageRoute<RegisteredGoal>(
        builder: (context) => VerifyScreen(sentence: sentence),
      ),
    );
    if (!mounted || registered == null) {
      return;
    }
    _queue(() => _save(registered));
  }

  Future<void> _save(RegisteredGoal registered) async {
    try {
      final goal = await GoalSyncService.createGoal(
        text: registered.text,
        verification: registered.verificationTitle,
        responseJson: registered.responseJson,
        penalty: registered.penalty,
        startAt: registered.startAt,
        endAt: registered.endAt,
      );
      if (!mounted) {
        return;
      }
      setState(_pledgeController.clear);
      _pledgeFocus.unfocus();
      await _readLocal();
      try {
        await GoalReminders.instance.scheduleStart(
          id: goal.id,
          text: registered.text,
          startAt: registered.startAt,
        );
      } catch (_) {
        _showMessage('시작 알림을 예약하지 못했습니다');
      }
      if (!FirstQuest.pledgePending || !mounted) {
        return;
      }
      await FirstQuest.markDone();
      if (!mounted) {
        return;
      }
      setState(() {});
      await Navigator.of(context).push<void>(
        MaterialPageRoute<void>(
          builder: (context) => PledgeQuestReward(sentence: registered.text),
        ),
      );
    } catch (error) {
      _showMessage('목표를 저장하지 못했습니다: $error');
    }
  }

  Future<void> _openGoal(StoredGoal goal) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(builder: (context) => DetailScreen(goal: goal)),
    );
    if (mounted && widget.schedules == null) {
      _queue(_loadGoals);
    }
  }

  void _openCalendar() {
    final today = DateTime.now();
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (context) => CalendarScreen(
          initialDate: DateTime(today.year, today.month, today.day),
        ),
      ),
    );
  }

  Widget _pledgeField() {
    return TextField(
      controller: _pledgeController,
      focusNode: _pledgeFocus,
      expands: true,
      maxLines: null,
      keyboardType: TextInputType.multiline,
      textAlignVertical: TextAlignVertical.top,
      onTapOutside: (_) => _pledgeFocus.unfocus(),
      style: const TextStyle(color: BPalette.ink),
      decoration: InputDecoration(
        hintText: '당신의 다짐은?',
        hintStyle: const TextStyle(color: BPalette.muted),
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 14,
        ),
        filled: true,
        fillColor: BPalette.background,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: BPalette.line),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: BPalette.line),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: BPalette.accent),
        ),
      ),
    );
  }

  void _showMessage(String message) {
    if (!mounted) {
      return;
    }
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    return Scaffold(
      backgroundColor: BPalette.background,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          children: [
            Row(
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'do or die',
                      style: TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.w700,
                        color: BPalette.ink,
                      ),
                    ),
                    ValueListenableBuilder<int>(
                      valueListenable: AccountScore.score,
                      builder: (context, score, child) {
                        return Text(
                          '$score점',
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                            color: BPalette.accent,
                          ),
                        );
                      },
                    ),
                  ],
                ),
                const Spacer(),
                IconButton(
                  tooltip: '캘린더',
                  onPressed: _openCalendar,
                  icon: const Icon(
                    Icons.calendar_today_outlined,
                    color: BPalette.ink,
                  ),
                ),
                IconButton(
                  tooltip: '설정',
                  onPressed: () {
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (context) => const SettingsScreen(),
                      ),
                    );
                  },
                  icon: const Icon(
                    Icons.settings_outlined,
                    color: BPalette.ink,
                  ),
                ),
                IconButton(
                  tooltip: '로그인',
                  onPressed: () async {
                    await Navigator.of(context).push<void>(
                      MaterialPageRoute<void>(
                        builder: (context) => const AccountScreen(),
                      ),
                    );
                    if (mounted && widget.schedules == null) {
                      _queue(_loadGoals);
                    }
                  },
                  icon: const Icon(Icons.person_outline, color: BPalette.ink),
                ),
              ],
            ),
            const SizedBox(height: 8),
            const ReminderDelayNotice(bottom: 12),
            if (FirstQuest.pledgePending) ...[
              const PledgeQuestCard(),
              const SizedBox(height: 12),
            ],
            BCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    '오늘의 다짐',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: BPalette.ink,
                    ),
                  ),
                  const SizedBox(height: 10),
                  _PledgeEntry(
                    expanded: _pledgeFocus.hasFocus,
                    field: _pledgeField(),
                    button: BButton(
                      label: '등록',
                      expand: false,
                      onPressed: _register,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            BCard(
              padding: const EdgeInsets.symmetric(vertical: 14),
              child: Row(
                children: [
                  _Count(
                    label: '진행 중',
                    value: countStatus(_goals, GoalStatus.during, now),
                  ),
                  const _CountDivider(),
                  _Count(
                    label: '인증 완료',
                    value: countStatus(_goals, GoalStatus.passed, now),
                  ),
                  const _CountDivider(),
                  _Count(
                    label: '실패',
                    value: countStatus(_goals, GoalStatus.failed, now),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                const Text(
                  '등록된 일정',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: BPalette.ink,
                  ),
                ),
                const Spacer(),
                TextButton(
                  onPressed: _refreshing ? null : () => _queue(_refresh),
                  style: TextButton.styleFrom(foregroundColor: BPalette.muted),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(_refreshing ? '가져오는 중' : '새로고침'),
                      const SizedBox(width: 4),
                      const Icon(Icons.refresh, size: 16),
                    ],
                  ),
                ),
              ],
            ),
            BCard(
              padding: EdgeInsets.zero,
              child: _goals.isEmpty
                  ? const Padding(
                      padding: EdgeInsets.all(16),
                      child: Text(
                        '등록된 일정이 없습니다',
                        style: TextStyle(color: BPalette.muted),
                      ),
                    )
                  : BDivided(
                      children: [
                        for (final goal in _goals)
                          ScheduleRow(
                            goal: goal,
                            now: now,
                            onTap: () => _openGoal(goal),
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

class _PledgeEntry extends StatelessWidget {
  const _PledgeEntry({
    required this.expanded,
    required this.field,
    required this.button,
  });

  final bool expanded;
  final Widget field;
  final Widget button;

  static const _duration = Duration(milliseconds: 220);
  static const _curve = Curves.easeOutCubic;
  static const _gap = 8.0;
  static const _buttonWidth = 72.0;
  static const _buttonHeight = 48.0;

  @override
  Widget build(BuildContext context) {
    final fieldHeight = expanded
        ? HomeScreen.pledgeFieldExpandedHeight
        : HomeScreen.pledgeFieldCollapsedHeight;
    return AnimatedContainer(
      duration: _duration,
      curve: _curve,
      height: expanded ? fieldHeight + _gap + _buttonHeight : fieldHeight,
      child: Stack(
        children: [
          AnimatedPositioned(
            key: const Key('pledge-field'),
            duration: _duration,
            curve: _curve,
            left: 0,
            right: expanded ? 0 : _buttonWidth + _gap,
            top: 0,
            height: fieldHeight,
            child: field,
          ),
          AnimatedPositioned(
            duration: _duration,
            curve: _curve,
            right: 0,
            bottom: 0,
            width: _buttonWidth,
            height: _buttonHeight,
            child: button,
          ),
        ],
      ),
    );
  }
}

class _CountDivider extends StatelessWidget {
  const _CountDivider();

  @override
  Widget build(BuildContext context) {
    return Container(width: 1, height: 36, color: BPalette.line);
  }
}

class _Count extends StatelessWidget {
  const _Count({required this.label, required this.value});

  final String label;
  final int value;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: [
          Text(
            label,
            style: const TextStyle(fontSize: 12, color: BPalette.muted),
          ),
          const SizedBox(height: 4),
          Text(
            '$value',
            style: const TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w800,
              color: BPalette.ink,
            ),
          ),
        ],
      ),
    );
  }
}
