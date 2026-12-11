import 'dart:async';

import 'package:flutter/material.dart';

import '../../penalty_option.dart';
import '../../services/api/account_score.dart';
import '../../services/api/goal_sync.dart';
import '../../services/api/sync_log.dart';
import '../../services/first_run/first_run.dart';
import '../../services/goals/goal_status.dart';
import '../../services/goals/goal_store.dart';
import '../../services/notifications/goal_reminders.dart';
import 'account_screen.dart';
import 'calendar_screen.dart';
import 'first_quest_screen.dart';
import 'format.dart';
import 'goal_screen.dart';
import 'palette.dart';
import 'permission_notice.dart';
import 'pledge_flow_screen.dart';
import 'session.dart';
import 'widgets.dart';

/// 지금 지켜야 할 약속 하나를 크게, 나머지는 다가오는 것과 지난 것으로 나눠 보여 준다.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, this.schedules});

  /// 테스트를 위해 저장소 대신 이 목록을 보여 준다. 없으면 저장된 약속을 불러온다.
  final List<StoredGoal>? schedules;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _goals = <StoredGoal>[];
  final _input = TextEditingController();
  final _focus = FocusNode();
  Future<void> _actions = Future<void>.value();
  var _syncing = false;
  var _now = DateTime.now();
  Timer? _clock;

  @override
  void initState() {
    super.initState();
    _clock = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) {
        setState(() => _now = DateTime.now());
      }
    });
    final schedules = widget.schedules;
    if (schedules != null) {
      _goals.addAll(schedules);
      return;
    }
    _queue(_open);
  }

  @override
  void dispose() {
    _clock?.cancel();
    _input.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _queue(Future<void> Function() action) {
    _actions = _actions.then((_) => action()).catchError((
      Object error,
      StackTrace stack,
    ) {
      logSyncError('d home queued action', error, stack);
    });
  }

  Future<void> _open() async {
    await FirstQuest.load();
    await _readLocal();
    try {
      await GoalSyncService.syncIfSignedIn();
    } catch (error, stackTrace) {
      logSyncError('d home syncIfSignedIn', error, stackTrace);
      return;
    }
    await _readLocal();
  }

  Future<void> _readLocal() async {
    if (widget.schedules != null) {
      return;
    }
    try {
      final goals = await GoalStore.instance.listChronological();
      if (mounted) {
        setState(() {
          _goals
            ..clear()
            ..addAll(goals);
        });
      }
    } catch (error, stackTrace) {
      logSyncError('d home list', error, stackTrace);
      _toast('약속을 불러오지 못했습니다');
    }
  }

  Future<void> _sync() async {
    if (_syncing) {
      return;
    }
    setState(() => _syncing = true);
    try {
      await GoalSyncService.refreshAccountGoals();
      await _readLocal();
      _toast('서버와 맞췄습니다');
    } catch (error, stackTrace) {
      logSyncError('d home refresh', error, stackTrace);
      _toast('서버와 맞추지 못했습니다: ${dErrorText(error)}');
    } finally {
      if (mounted) {
        setState(() => _syncing = false);
      }
    }
  }

  Future<void> _pledge() async {
    final sentence = _input.text.trim();
    if (sentence.isEmpty) {
      _toast('지킬 일을 한 줄 적어 주세요');
      return;
    }
    _focus.unfocus();
    final pledge = await Navigator.of(context).push<DPledge>(
      MaterialPageRoute<DPledge>(
        builder: (context) => PledgeFlowScreen(sentence: sentence),
      ),
    );
    if (mounted && pledge != null) {
      _queue(() => _save(pledge));
    }
  }

  Future<void> _save(DPledge pledge) async {
    try {
      final goal = await GoalSyncService.createGoal(
        text: pledge.text,
        verification: pledge.verificationTitle,
        responseJson: pledge.responseJson,
        penalty: pledge.penalty,
        startAt: pledge.startAt,
        endAt: pledge.endAt,
      );
      if (!mounted) {
        return;
      }
      _input.clear();
      await _readLocal();
      try {
        await GoalReminders.instance.scheduleStart(
          id: goal.id,
          text: pledge.text,
          startAt: pledge.startAt,
        );
      } catch (_) {
        _toast('시작 알림을 예약하지 못했습니다');
      }
      if (!FirstQuest.pledgePending) {
        _toast('약속을 걸었습니다');
        return;
      }
      await FirstQuest.markDone();
      if (!mounted) {
        return;
      }
      setState(() {});
      await Navigator.of(context).push<void>(
        MaterialPageRoute<void>(
          builder: (context) => PledgeQuestReward(sentence: pledge.text),
        ),
      );
    } catch (error) {
      _toast('약속을 저장하지 못했습니다: ${dErrorText(error)}');
    }
  }

  Future<void> _push(Widget screen) async {
    await Navigator.of(
      context,
    ).push<void>(MaterialPageRoute<void>(builder: (context) => screen));
    if (mounted && widget.schedules == null) {
      _queue(_readLocal);
    }
  }

  void _toast(String message) {
    if (mounted) {
      dToast(context, message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final now = _now;
    final during = [
      for (final goal in _goals)
        if (goalStatus(goal, now) == GoalStatus.during) goal,
    ]..sort((a, b) => _endOf(a).compareTo(_endOf(b)));
    final before = [
      for (final goal in _goals)
        if (goalStatus(goal, now) == GoalStatus.before) goal,
    ]..sort((a, b) => _startOf(a).compareTo(_startOf(b)));
    final focus = during.isNotEmpty
        ? during.first
        : before.isNotEmpty
        ? before.first
        : null;
    final upcoming = [
      ...during,
      ...before,
    ].where((goal) => goal != focus).toList();
    final past = [
      for (final goal in _goals)
        if (!during.contains(goal) && !before.contains(goal)) goal,
    ]..sort((a, b) => _startOf(b).compareTo(_startOf(a)));
    final kept = countStatus(_goals, GoalStatus.passed, now);
    final missed = past
        .where((goal) => dLook(goal, now).color == DPalette.fail)
        .length;

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            _Header(
              syncing: _syncing,
              onCalendar: () {
                final today = DateTime.now();
                _push(
                  CalendarScreen(
                    initialDate: DateTime(today.year, today.month, today.day),
                  ),
                );
              },
              onSync: _sync,
              onAccount: () => _push(const AccountScreen()),
            ),
            Expanded(
              child: RefreshIndicator(
                color: DPalette.signal,
                onRefresh: _sync,
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                  children: [
                    const PermissionNotice(),
                    if (FirstQuest.pledgePending) const PledgeQuestCard(),
                    if (focus == null)
                      const _EmptyFocus()
                    else
                      _FocusCard(
                        goal: focus,
                        now: now,
                        onOpen: () => _push(GoalScreen(goal: focus)),
                        onVerify: () =>
                            _push(GoalScreen(goal: focus, verifyNow: true)),
                      ),
                    const SizedBox(height: 16),
                    _Tally(
                      waiting: upcoming.length + (focus == null ? 0 : 1),
                      kept: kept,
                      missed: missed,
                    ),
                    if (upcoming.isNotEmpty) ...[
                      const SizedBox(height: 28),
                      const DLabel('다가오는 약속'),
                      const SizedBox(height: 10),
                      _List(
                        goals: upcoming,
                        now: now,
                        onTap: (goal) => _push(GoalScreen(goal: goal)),
                      ),
                    ],
                    if (past.isNotEmpty) ...[
                      const SizedBox(height: 28),
                      const DLabel('지난 약속'),
                      const SizedBox(height: 10),
                      _List(
                        goals: past,
                        now: now,
                        onTap: (goal) => _push(GoalScreen(goal: goal)),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            _Composer(
              controller: _input,
              focusNode: _focus,
              onSubmit: _pledge,
            ),
          ],
        ),
      ),
    );
  }

  DateTime _startOf(StoredGoal goal) => goal.startAt ?? goal.createdAt;

  DateTime _endOf(StoredGoal goal) => goal.endAt ?? _startOf(goal);
}

class _Header extends StatelessWidget {
  const _Header({
    required this.syncing,
    required this.onCalendar,
    required this.onSync,
    required this.onAccount,
  });

  final bool syncing;
  final VoidCallback onCalendar;
  final VoidCallback onSync;
  final VoidCallback onAccount;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 8, 4),
      child: Row(
        children: [
          const DWordmark(),
          const SizedBox(width: 10),
          ValueListenableBuilder<int>(
            valueListenable: AccountScore.score,
            builder: (context, score, child) => DecoratedBox(
              decoration: BoxDecoration(
                color: DPalette.ink,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                child: Text(
                  '$score점',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
          ),
          const Spacer(),
          IconButton(
            tooltip: '달력',
            onPressed: onCalendar,
            icon: const Icon(Icons.calendar_month_outlined, color: DPalette.ink),
          ),
          IconButton(
            tooltip: '새로고침',
            onPressed: syncing ? null : onSync,
            icon: syncing
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: DPalette.ink,
                    ),
                  )
                : const Icon(Icons.sync, color: DPalette.ink),
          ),
          IconButton(
            tooltip: '내 정보',
            onPressed: onAccount,
            icon: const Icon(Icons.person_outline, color: DPalette.ink),
          ),
        ],
      ),
    );
  }
}

class _EmptyFocus extends StatelessWidget {
  const _EmptyFocus();

  @override
  Widget build(BuildContext context) {
    return const DCard(
      padding: EdgeInsets.fromLTRB(22, 26, 22, 26),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          DLabel('지금'),
          SizedBox(height: 10),
          Text(
            '걸어 둔 약속이 없습니다',
            style: TextStyle(
              fontSize: 26,
              height: 1.25,
              fontWeight: FontWeight.w900,
              color: DPalette.ink,
            ),
          ),
          SizedBox(height: 8),
          Text(
            '아래 칸에 지킬 일을 한 줄 적으면 AI가 인증 방법과 시간을 정합니다.',
            style: TextStyle(fontSize: 15, height: 1.45, color: DPalette.sub),
          ),
        ],
      ),
    );
  }
}

/// 가장 급한 약속. 인증 시간이면 검은 카드에 마감 카운트다운과 인증 버튼을 띄운다.
class _FocusCard extends StatelessWidget {
  const _FocusCard({
    required this.goal,
    required this.now,
    required this.onOpen,
    required this.onVerify,
  });

  final StoredGoal goal;
  final DateTime now;
  final VoidCallback onOpen;
  final VoidCallback onVerify;

  @override
  Widget build(BuildContext context) {
    final during = goalStatus(goal, now) == GoalStatus.during;
    final target = during
        ? goal.endAt
        : goal.startAt?.subtract(verificationLead);
    final foreground = during ? Colors.white : DPalette.ink;
    final muted = during
        ? Colors.white.withValues(alpha: 0.65)
        : DPalette.sub;
    final penalty = penaltyByCode(goal.penalty);
    return DCard(
      color: during ? DPalette.ink : DPalette.surface,
      borderColor: during ? DPalette.ink : DPalette.line,
      padding: const EdgeInsets.fromLTRB(22, 22, 22, 22),
      onTap: onOpen,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              DLabel(
                during ? '지금 인증할 약속' : '다음 약속',
                color: during ? DPalette.signal : DPalette.sub,
              ),
              const Spacer(),
              if (goal.penalty != 'none')
                Row(
                  children: [
                    Icon(Icons.lock_outline, size: 14, color: muted),
                    const SizedBox(width: 4),
                    Text(
                      penalty.title,
                      style: TextStyle(fontSize: 12, color: muted),
                    ),
                  ],
                ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            goal.text,
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 22,
              height: 1.3,
              fontWeight: FontWeight.w900,
              color: foreground,
            ),
          ),
          if (target != null) ...[
            const SizedBox(height: 18),
            Text(
              dCountdown(target.difference(now)),
              style: TextStyle(
                fontSize: 48,
                height: 1,
                fontWeight: FontWeight.w900,
                letterSpacing: -1.5,
                color: during ? DPalette.signal : foreground,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
            const SizedBox(height: 6),
            Text(
              during
                  ? '${dClock(target)} 마감 · ${goal.verification}'
                  : '${dWindow(goal.startAt, goal.endAt)} · 5분 전부터 인증',
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 13, height: 1.4, color: muted),
            ),
          ],
          if (during) ...[
            const SizedBox(height: 20),
            DButton(
              label: '사진으로 인증',
              icon: Icons.photo_camera,
              tone: DTone.signal,
              onPressed: onVerify,
            ),
          ],
        ],
      ),
    );
  }
}

class _Tally extends StatelessWidget {
  const _Tally({
    required this.waiting,
    required this.kept,
    required this.missed,
  });

  final int waiting;
  final int kept;
  final int missed;

  @override
  Widget build(BuildContext context) {
    Widget cell(String label, int value, Color color) {
      return Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '$value',
              style: TextStyle(
                fontSize: 26,
                fontWeight: FontWeight.w900,
                color: color,
              ),
            ),
            Text(label, style: const TextStyle(fontSize: 13, color: DPalette.sub)),
          ],
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Row(
        children: [
          cell('남은 약속', waiting, DPalette.ink),
          cell('지킴', kept, DPalette.pass),
          cell('놓침', missed, DPalette.fail),
        ],
      ),
    );
  }
}

class _List extends StatelessWidget {
  const _List({required this.goals, required this.now, required this.onTap});

  final List<StoredGoal> goals;
  final DateTime now;
  final void Function(StoredGoal goal) onTap;

  @override
  Widget build(BuildContext context) {
    return DCard(
      padding: EdgeInsets.zero,
      child: DDivided(
        children: [
          for (final goal in goals)
            DGoalRow(goal: goal, now: now, onTap: () => onTap(goal)),
        ],
      ),
    );
  }
}

class _Composer extends StatelessWidget {
  const _Composer({
    required this.controller,
    required this.focusNode,
    required this.onSubmit,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final VoidCallback onSubmit;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: DPalette.surface,
        border: Border(top: BorderSide(color: DPalette.line)),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 10, 10, 10),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(
              child: TextField(
                key: const Key('d-pledge-input'),
                controller: controller,
                focusNode: focusNode,
                minLines: 1,
                maxLines: 4,
                textInputAction: TextInputAction.newline,
                onTapOutside: (_) => focusNode.unfocus(),
                style: const TextStyle(fontSize: 16, color: DPalette.ink),
                decoration: InputDecoration(
                  hintText: '오늘 지킬 일을 한 줄로',
                  hintStyle: const TextStyle(color: DPalette.faint),
                  filled: true,
                  fillColor: DPalette.paper,
                  isDense: true,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 14,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(22),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            IconButton.filled(
              tooltip: '약속 만들기',
              onPressed: onSubmit,
              style: IconButton.styleFrom(
                backgroundColor: DPalette.signal,
                foregroundColor: Colors.white,
                fixedSize: const Size(48, 48),
              ),
              icon: const Icon(Icons.arrow_upward),
            ),
          ],
        ),
      ),
    );
  }
}
