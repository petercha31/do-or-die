import 'dart:async';

import 'package:flutter/material.dart';

import 'calendar_screen.dart';
import 'gemini_response_screen.dart';
import 'login_screen.dart';
import 'permission_settings_screen.dart';
import 'goal_detail_screen.dart';
import 'goal_time_label.dart';
import 'goal_register_screen.dart';
import '../../services/api/goal_sync.dart';
import '../../services/api/sync_log.dart';
import '../../services/goals/goal_store.dart';
import '../../services/notifications/goal_reminders.dart';
import '../../widgets/reminder_delay_notice.dart';
import 'widgets/app_button.dart';
import 'widgets/section_label.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  static const inputCollapsedHeight = 48.0;
  static const inputExpandedHeight = 148.0;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with WidgetsBindingObserver {
  final _controller = TextEditingController();
  final _inputFocus = FocusNode();
  final _goals = <StoredGoal>[];
  Future<void> _goalActions = Future<void>.value();
  var _refreshingAccount = false;
  var _keyboardInset = 0.0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _inputFocus.addListener(() {
      if (mounted) {
        setState(() {});
      }
    });
    _queueGoalAction(_loadGoals);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _inputFocus.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  void didChangeMetrics() {
    final views = WidgetsBinding.instance.platformDispatcher.views;
    final inset = views.isEmpty ? 0.0 : views.first.viewInsets.bottom;
    if (_keyboardInset > 0 && inset == 0 && _inputFocus.hasFocus) {
      _inputFocus.unfocus();
    }
    _keyboardInset = inset;
  }

  void _queueGoalAction(Future<void> Function() action) {
    _goalActions = _goalActions.then((_) => action()).catchError((
      Object error,
      StackTrace stackTrace,
    ) {
      logSyncError('queued goal action', error, stackTrace);
    });
  }

  Future<void> _loadGoals() async {
    try {
      await GoalSyncService.syncIfSignedIn();
    } catch (error, stackTrace) {
      logSyncError('_loadGoals syncIfSignedIn', error, stackTrace);
    }
    try {
      final goals = await GoalStore.instance.list();
      if (!mounted) {
        return;
      }
      setState(() {
        _goals
          ..clear()
          ..addAll(goals);
      });
    } catch (error, stackTrace) {
      logSyncError('_loadGoals list', error, stackTrace);
      _showMessage('목표를 불러오지 못했습니다');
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

  void _openSettings() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (context) => const PermissionSettingsScreen(),
      ),
    );
  }

  Future<void> _openLogin() async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(builder: (context) => const LoginScreen()),
    );
    if (!mounted) {
      return;
    }
    _queueGoalAction(_loadGoals);
  }

  Future<void> _openResponseScreen() async {
    final registered = await Navigator.of(context).push<RegisteredGoal>(
      MaterialPageRoute<RegisteredGoal>(
        builder: (context) =>
            GeminiResponseScreen(sentence: _controller.text.trim()),
      ),
    );
    if (!mounted || registered == null) {
      return;
    }
    _queueGoalAction(
      () => _saveGoal(
        registered.text,
        registered.verificationTitle,
        registered.responseJson,
        registered.penalty,
        startAt: registered.startAt,
        endAt: registered.endAt,
      ),
    );
  }

  Future<void> _saveGoal(
    String text,
    String verification,
    String responseJson,
    String penalty, {
    required DateTime startAt,
    required DateTime endAt,
  }) async {
    late final StoredGoal goal;
    try {
      goal = await GoalSyncService.createGoal(
        text: text,
        verification: verification,
        responseJson: responseJson,
        penalty: penalty,
        startAt: startAt,
        endAt: endAt,
      );
      if (!mounted) {
        return;
      }
      setState(() {
        _goals.insert(0, goal);
        _controller.clear();
      });
      _inputFocus.unfocus();
    } catch (error) {
      _showMessage('목표를 저장하지 못했습니다: $error');
      return;
    }
    try {
      await GoalReminders.instance.scheduleStart(
        id: goal.id,
        text: text,
        startAt: startAt,
      );
    } catch (_) {
      _showMessage('시작 알림을 예약하지 못했습니다');
    }
  }

  Future<void> _openGoal(StoredGoal goal) async {
    await openGoalDetail(context, goal);
    if (!mounted) {
      return;
    }
    _queueGoalAction(_loadGoals);
  }

  void _onRefreshAccountGoals() {
    if (_refreshingAccount) {
      return;
    }
    setState(() => _refreshingAccount = true);
    _queueGoalAction(_refreshAccountGoals);
  }

  Future<void> _refreshAccountGoals() async {
    try {
      await GoalSyncService.refreshAccountGoals();
      if (!mounted) {
        return;
      }
      await _loadGoalsSkippingServer();
      _showMessage('목록을 가져왔습니다');
    } catch (error, stackTrace) {
      logSyncError('_refreshAccountGoals', error, stackTrace);
      _showMessage('목록을 가져오지 못했습니다: $error');
    } finally {
      if (mounted) {
        setState(() => _refreshingAccount = false);
      }
    }
  }

  Future<void> _fetchTestGoals() async {
    try {
      await GoalSyncService.fetchGoalsNow();
      if (!mounted) {
        return;
      }
      await _loadGoalsSkippingServer();
      _showMessage('테스트 목록을 가져왔습니다');
    } catch (error, stackTrace) {
      logSyncError('_fetchTestGoals', error, stackTrace);
      _showMessage('가져오지 못했습니다: $error');
    }
  }

  /// 서버를 다시 호출하지 않고 로컬 DB만 읽는다(방금 가져온 뒤 중복 요청 방지).
  Future<void> _loadGoalsSkippingServer() async {
    try {
      final goals = await GoalStore.instance.list();
      if (!mounted) {
        return;
      }
      setState(() {
        _goals
          ..clear()
          ..addAll(goals);
      });
    } catch (error, stackTrace) {
      logSyncError('_loadGoalsSkippingServer list', error, stackTrace);
      _showMessage('목표를 불러오지 못했습니다');
    }
  }

  Future<void> _clearGoals() async {
    try {
      await GoalStore.instance.deleteAll();
      if (!mounted) {
        return;
      }
      setState(_goals.clear);
    } catch (_) {
      _showMessage('목표를 지우지 못했습니다');
      return;
    }
    try {
      await GoalReminders.instance.cancelAll();
    } catch (_) {
      _showMessage('시작 알림을 취소하지 못했습니다');
    }
  }

  Widget _listAction(String label, VoidCallback? onPressed) {
    return TextButton(
      onPressed: onPressed,
      style: TextButton.styleFrom(
        foregroundColor: Theme.of(context).colorScheme.primary,
        minimumSize: Size.zero,
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      ),
      child: Text(label),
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
    final expanded = _inputFocus.hasFocus;
    final today = DateTime.now().day;

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 20, 24, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _HomeHeader(
                day: today,
                onCalendarTap: _openCalendar,
                onLoginTap: _openLogin,
                onSettingsTap: _openSettings,
              ),
              const SizedBox(height: 16),
              const ReminderDelayNotice(),
              const SizedBox(height: 16),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SectionLabel('목록'),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Wrap(
                      alignment: WrapAlignment.end,
                      children: [
                        _listAction(
                          _refreshingAccount ? '업데이트 중' : '목록 업데이트',
                          _refreshingAccount ? null : _onRefreshAccountGoals,
                        ),
                        _listAction(
                          '테스트 목록 가져오기',
                          () => _queueGoalAction(_fetchTestGoals),
                        ),
                        _listAction(
                          '전체 지우기',
                          () => _queueGoalAction(_clearGoals),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              const _IndicatorLegend(),
              const SizedBox(height: 12),
              Expanded(
                child: _GoalList(goals: _goals, onTap: _openGoal),
              ),
              const SizedBox(height: 12),
              AnimatedContainer(
                key: const Key('goal-input'),
                duration: const Duration(milliseconds: 200),
                curve: Curves.easeOut,
                height: expanded
                    ? HomeScreen.inputExpandedHeight
                    : HomeScreen.inputCollapsedHeight,
                child: TextField(
                  controller: _controller,
                  focusNode: _inputFocus,
                  expands: expanded,
                  minLines: expanded ? null : 1,
                  maxLines: expanded ? null : 1,
                  keyboardType: TextInputType.multiline,
                  textAlignVertical: TextAlignVertical.top,
                  onTapOutside: (_) => _inputFocus.unfocus(),
                  decoration: const InputDecoration(
                    hintText: '해야 할 일을 입력',
                    alignLabelWithHint: true,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              AppButton(label: '응답 화면', onPressed: _openResponseScreen),
            ],
          ),
        ),
      ),
    );
  }
}

class _HomeHeader extends StatelessWidget {
  const _HomeHeader({
    required this.day,
    required this.onCalendarTap,
    required this.onLoginTap,
    required this.onSettingsTap,
  });

  final int day;
  final VoidCallback onCalendarTap;
  final VoidCallback onLoginTap;
  final VoidCallback onSettingsTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Row(
      children: [
        _DateBox(day: day, onTap: onCalendarTap),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'To Do',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 28,
                  fontWeight: FontWeight.w800,
                  height: 1.1,
                ),
              ),
              Text.rich(
                TextSpan(
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 28,
                    fontWeight: FontWeight.w800,
                    height: 1.1,
                  ),
                  children: [
                    const TextSpan(text: 'or '),
                    TextSpan(
                      text: 'DIE',
                      style: TextStyle(color: scheme.primary),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        _SettingsMark(onTap: onSettingsTap),
        const SizedBox(width: 8),
        _ProfileMark(onTap: onLoginTap),
      ],
    );
  }
}

class _DateBox extends StatelessWidget {
  const _DateBox({required this.day, required this.onTap});

  final int day;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Tooltip(
      message: '캘린더',
      child: Material(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(12),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: SizedBox(
            width: 64,
            height: 72,
            child: Column(
              children: [
                Container(height: 16, color: scheme.primary),
                Expanded(
                  child: Center(
                    child: Text(
                      '$day',
                      style: const TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SettingsMark extends StatelessWidget {
  const _SettingsMark({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: '설정',
      child: Material(
        color: Colors.transparent,
        shape: const CircleBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white24, width: 2),
            ),
            child: const Icon(Icons.settings_outlined, size: 32),
          ),
        ),
      ),
    );
  }
}

class _ProfileMark extends StatelessWidget {
  const _ProfileMark({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: '로그인',
      child: Material(
        color: Colors.transparent,
        shape: const CircleBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white24, width: 2),
            ),
            child: const Icon(Icons.person_outline, size: 36),
          ),
        ),
      ),
    );
  }
}

class _GoalList extends StatefulWidget {
  const _GoalList({required this.goals, required this.onTap});

  final List<StoredGoal> goals;
  final ValueChanged<StoredGoal> onTap;

  @override
  State<_GoalList> createState() => _GoalListState();
}

class _GoalListState extends State<_GoalList> {
  DateTime _now = DateTime.now();
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _syncTimer();
  }

  @override
  void didUpdateWidget(covariant _GoalList oldWidget) {
    super.didUpdateWidget(oldWidget);
    _syncTimer();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _syncTimer() {
    final ticking = widget.goals.any((goal) => goal.startAt != null);
    if (!ticking) {
      _timer?.cancel();
      _timer = null;
      return;
    }
    _timer ??= Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) {
        return;
      }
      setState(() => _now = DateTime.now());
    });
  }

  @override
  Widget build(BuildContext context) {
    final goals = widget.goals;
    if (goals.isEmpty) {
      return const Align(
        alignment: Alignment.topLeft,
        child: Text('아직 목표가 없습니다', style: TextStyle(color: Colors.white38)),
      );
    }

    return ListView.separated(
      itemCount: goals.length,
      separatorBuilder: (context, index) => const SizedBox(height: 4),
      itemBuilder: (context, index) {
        final goal = goals[index];
        final indicator = verificationIndicator(goal, _now);
        return _GoalLine(
          text: goal.text,
          remaining: goal.startAt == null
              ? null
              : remainingMinutesSeconds(goal.startAt!, _now),
          color: _indicatorColor(indicator, Theme.of(context).colorScheme),
          status: indicator?.label,
          onTap: () => widget.onTap(goal),
        );
      },
    );
  }
}

class _IndicatorLegend extends StatelessWidget {
  const _IndicatorLegend();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Wrap(
      spacing: 16,
      runSpacing: 8,
      children: [
        for (final indicator in VerificationIndicator.values)
          _LegendItem(
            color: _indicatorColor(indicator, scheme),
            label: indicator.label,
          ),
      ],
    );
  }
}

class _LegendItem extends StatelessWidget {
  const _LegendItem({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _IndicatorDot(color: color),
        const SizedBox(width: 6),
        Text(
          label,
          style: const TextStyle(color: Colors.white70, fontSize: 13),
        ),
      ],
    );
  }
}

class _IndicatorDot extends StatelessWidget {
  const _IndicatorDot({required this.color, this.label});

  final Color color;
  final String? label;

  @override
  Widget build(BuildContext context) {
    final dot = Container(
      width: 8,
      height: 8,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
    );
    final name = label;
    if (name == null) {
      return dot;
    }
    return Semantics(label: name, child: dot);
  }
}

Color _indicatorColor(VerificationIndicator? indicator, ColorScheme scheme) {
  switch (indicator) {
    case VerificationIndicator.before:
      return const Color(0xFFF5C14A);
    case VerificationIndicator.during:
      return const Color(0xFF7EB6FF);
    case VerificationIndicator.passed:
      return const Color(0xFF3DDC84);
    case VerificationIndicator.failed:
      return scheme.primary;
    case null:
      return Colors.white70;
  }
}

class _GoalLine extends StatelessWidget {
  const _GoalLine({
    required this.text,
    required this.remaining,
    required this.color,
    required this.status,
    required this.onTap,
  });

  final String text;
  final String? remaining;
  final Color color;
  final String? status;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Row(
          children: [
            _IndicatorDot(color: color, label: status),
            const SizedBox(width: 12),
            Expanded(
              child: Text(text, maxLines: 1, overflow: TextOverflow.ellipsis),
            ),
            if (remaining != null) ...[
              const SizedBox(width: 12),
              Text(
                remaining!,
                style: const TextStyle(
                  color: Colors.white70,
                  fontFeatures: [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
