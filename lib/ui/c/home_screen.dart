import 'package:flutter/material.dart';

import '../../services/api/goal_sync.dart';
import '../../services/api/sync_log.dart';
import '../../services/goals/goal_store.dart';
import 'calendar_page.dart';
import 'compose_screen.dart';
import 'guide_page.dart';
import 'login_screen.dart';
import 'more_page.dart';
import 'palette.dart';

/// Daybook 홈의 배치를 가져온 다짐 화면.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

enum _Tab { book, calendar, guide, more }

class _HomeScreenState extends State<HomeScreen> {
  final _search = TextEditingController();
  var _tab = _Tab.book;
  var _searching = false;
  var _syncing = false;
  var _goals = <StoredGoal>[];
  late DateTime _day = _dateOnly(DateTime.now());

  @override
  void initState() {
    super.initState();
    _search.addListener(() {
      if (mounted) {
        setState(() {});
      }
    });
    _load();
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final goals = await GoalStore.instance.listChronological();
      if (!mounted) {
        return;
      }
      setState(() => _goals = goals);
    } catch (_) {
      if (!mounted) {
        return;
      }
      setState(() => _goals = []);
    }
  }

  Future<void> _sync() async {
    if (_syncing) {
      return;
    }
    setState(() => _syncing = true);
    try {
      await GoalSyncService.refreshAccountGoals();
      if (!mounted) {
        return;
      }
      await _load();
      _message('목록을 가져왔습니다');
    } catch (error, stackTrace) {
      logSyncError('c home refresh', error, stackTrace);
      _message('목록을 가져오지 못했습니다: $error');
    } finally {
      if (mounted) {
        setState(() => _syncing = false);
      }
    }
  }

  void _message(String text) {
    if (!mounted) {
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> _login() async {
    final signedIn = await Navigator.of(
      context,
    ).push<bool>(MaterialPageRoute<bool>(builder: (context) => const LoginScreen()));
    if (signedIn == true) {
      await _load();
    }
  }

  Future<void> _compose() async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(builder: (context) => ComposeScreen(day: _day)),
    );
  }

  List<StoredGoal> get _visible {
    final query = _search.text.trim();
    if (query.isEmpty) {
      return _goals;
    }
    return [for (final goal in _goals) if (goal.text.contains(query)) goal];
  }

  @override
  Widget build(BuildContext context) {
    final showFab = _tab == _Tab.book || _tab == _Tab.calendar;
    return Scaffold(
      backgroundColor: CPalette.page,
      floatingActionButton: showFab
          ? FloatingActionButton(
              onPressed: _compose,
              child: const Icon(Icons.add, size: 32),
            )
          : null,
      bottomNavigationBar: _BottomNav(
        tab: _tab,
        onSelect: (tab) => setState(() => _tab = tab),
      ),
      body: SafeArea(
        child: Column(
          children: [
            _TopBar(
              searching: _searching,
              search: _search,
              onSearch: () => setState(() => _searching = !_searching),
              onLogin: _login,
              syncing: _syncing,
              onSync: _sync,
            ),
            Expanded(
              child: switch (_tab) {
                _Tab.book => _BookPage(goals: _visible, searching: _search.text.trim().isNotEmpty),
                _Tab.calendar => CalendarPage(
                  goals: _goals,
                  selected: _day,
                  onSelect: (day) => setState(() => _day = day),
                ),
                _Tab.guide => const GuidePage(),
                _Tab.more => MorePage(onLogin: _login),
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _TopBar extends StatelessWidget {
  const _TopBar({
    required this.searching,
    required this.search,
    required this.onSearch,
    required this.onLogin,
    required this.syncing,
    required this.onSync,
  });

  final bool searching;
  final TextEditingController search;
  final VoidCallback onSearch;
  final VoidCallback onLogin;
  final bool syncing;
  final VoidCallback onSync;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 4, 4),
      child: Row(
        children: [
          if (searching)
            Expanded(
              child: TextField(
                controller: search,
                autofocus: true,
                decoration: const InputDecoration(
                  hintText: '다짐 찾기',
                  border: InputBorder.none,
                  isDense: true,
                ),
              ),
            )
          else
            const Expanded(
              child: Text(
                'do or die',
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.6,
                  decoration: TextDecoration.underline,
                  decorationThickness: 2,
                ),
              ),
            ),
          IconButton(tooltip: '검색', onPressed: onSearch, icon: const Icon(Icons.search, size: 28)),
          TextButton(
            onPressed: onLogin,
            child: const Text(
              '로그인',
              style: TextStyle(color: CPalette.ink, fontWeight: FontWeight.w800, fontSize: 15),
            ),
          ),
          IconButton(
            tooltip: '새로고침',
            onPressed: syncing ? null : onSync,
            icon: syncing
                ? const SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(strokeWidth: 2, color: CPalette.green),
                  )
                : const Icon(Icons.refresh),
          ),
        ],
      ),
    );
  }
}

class _BookPage extends StatelessWidget {
  const _BookPage({required this.goals, required this.searching});

  final List<StoredGoal> goals;
  final bool searching;

  @override
  Widget build(BuildContext context) {
    if (goals.isEmpty) {
      return ListView(
        padding: const EdgeInsets.fromLTRB(28, 28, 28, 96),
        children: [
          DecoratedBox(
            decoration: BoxDecoration(
              border: Border.all(color: CPalette.cardLine),
              borderRadius: BorderRadius.circular(2),
            ),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 36, 24, 36),
              child: Column(
                children: [
                  Container(
                    width: 168,
                    height: 168,
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [Color(0xFFC084FC), Color(0xFF7C3AED)],
                      ),
                    ),
                    child: const Icon(Icons.menu_book_outlined, color: Colors.white, size: 64),
                  ),
                  const SizedBox(height: 28),
                  Text(
                    searching ? '찾는 다짐이 없습니다.' : '다짐은 적는 순간부터\n시간 안에 남습니다.',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontFamily: 'serif',
                      fontSize: 18,
                      height: 1.45,
                      color: Color(0xFF333333),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      );
    }
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 96),
      itemCount: goals.length,
      separatorBuilder: (context, index) => const Divider(height: 1, color: CPalette.line),
      itemBuilder: (context, index) {
        final goal = goals[index];
        final when = goal.startAt ?? goal.createdAt;
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: 56,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${when.day}',
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        color: CPalette.green,
                        height: 1,
                      ),
                    ),
                    Text('${when.month}월', style: const TextStyle(color: CPalette.muted)),
                  ],
                ),
              ),
              Expanded(
                child: Text(goal.text, style: const TextStyle(fontSize: 16, height: 1.35)),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _BottomNav extends StatelessWidget {
  const _BottomNav({required this.tab, required this.onSelect});

  final _Tab tab;
  final ValueChanged<_Tab> onSelect;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: CPalette.nav,
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 64,
          child: Row(
            children: [
              _item(_Tab.book, Icons.menu_book_outlined, '다짐'),
              _item(_Tab.calendar, Icons.calendar_today_outlined, '달력'),
              _item(_Tab.guide, Icons.explore_outlined, '안내'),
              _item(_Tab.more, Icons.more_horiz, '더보기'),
            ],
          ),
        ),
      ),
    );
  }

  Widget _item(_Tab value, IconData icon, String label) {
    final selected = tab == value;
    return Expanded(
      child: InkWell(
        onTap: () => onSelect(value),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 56,
              height: 32,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: selected ? CPalette.pill : Colors.transparent,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Icon(icon, color: selected ? CPalette.ink : CPalette.muted, size: 22),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: selected ? FontWeight.w800 : FontWeight.w500,
                color: CPalette.ink,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

DateTime _dateOnly(DateTime time) => DateTime(time.year, time.month, time.day);
