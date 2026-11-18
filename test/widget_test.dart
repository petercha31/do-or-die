import 'package:do_or_die/main.dart';
import 'package:do_or_die/ui/a/calendar_screen.dart';
import 'package:do_or_die/ui/a/control_screen.dart';
import 'package:do_or_die/ui/a/penalty_status_screen.dart';
import 'package:do_or_die/ui/a/permission_settings_screen.dart';
import 'package:do_or_die/ui/b/home_screen.dart' as ui_b;
import 'package:do_or_die/ui/b/theme.dart';
import 'package:do_or_die/ui/ui_version.dart';
import 'package:do_or_die/services/api/goal_sync.dart';
import 'package:do_or_die/services/api/server_login.dart';
import 'package:do_or_die/services/goals/goal_store.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    GoalStore.path = inMemoryDatabasePath;
  });

  setUp(() {
    UiVersion.remember = false;
    UiVersion.current = AppUi.a;
    GoalSyncService.allowSync = false;
    ServerLogin.allowLogin = false;
    GoalStore.instance.dropConnection();
    PenaltyTestSelection.code = null;
    PenaltyTestSelection.appliedCode = null;
  });

  tearDown(() {
    UiVersion.remember = true;
    UiVersion.current = AppUi.a;
    GoalSyncService.allowSync = true;
    ServerLogin.allowLogin = true;
  });

  Future<void> settleDatabase(WidgetTester tester) async {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 500)),
    );
    await tester.pump();
  }

  testWidgets('응답 화면 버튼을 누르면 입력한 문장으로 응답 화면이 열린다', (WidgetTester tester) async {
    await tester.pumpWidget(const DoOrDieApp());

    expect(find.text('To Do'), findsOneWidget);
    expect(find.text('목록'), findsOneWidget);
    expect(tester.widget<TextField>(find.byType(TextField)).minLines, 1);

    await tester.tap(find.byType(TextField));
    await tester.pump();
    expect(tester.widget<TextField>(find.byType(TextField)).minLines, 5);

    await tester.enterText(find.byType(TextField), '  8시에 샤워한다  ');
    await tester.tap(find.widgetWithText(FilledButton, '응답 화면'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text('Gemini 응답'), findsOneWidget);
    expect(find.text('8시에 샤워한다'), findsOneWidget);
    await settleDatabase(tester);
  });

  testWidgets('캘린더의 목표를 누르면 상세 화면으로 들어간다', (WidgetTester tester) async {
    final now = DateTime.now();
    await tester.runAsync(
      () => GoalStore.instance.insert(
        text: '마트에서 장보기',
        verification: '영수증',
        responseJson: '{"title":"영수증"}',
        startAt: DateTime(now.year, now.month, now.day, 17),
        endAt: DateTime(now.year, now.month, now.day, 18),
      ),
    );
    await tester.pumpWidget(const DoOrDieApp());

    await tester.tap(find.byTooltip('캘린더'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await settleDatabase(tester);

    expect(find.text('캘린더'), findsOneWidget);
    expect(find.byType(CalendarDatePicker), findsOneWidget);

    final goalText = find.descendant(
      of: find.byType(CalendarScreen),
      matching: find.text('마트에서 장보기'),
    );
    await tester.ensureVisible(goalText);
    await tester.pump();
    await tester.tap(goalText);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text('상세'), findsOneWidget);
  });

  testWidgets('전체 지우기를 누르면 목록의 목표가 사라진다', (WidgetTester tester) async {
    await tester.runAsync(
      () => GoalStore.instance.insert(
        text: '마트에서 장보기',
        verification: '영수증',
        responseJson: '{"title":"영수증"}',
        startAt: DateTime(2026, 10, 26, 17),
        endAt: DateTime(2026, 10, 26, 18),
      ),
    );
    await tester.pumpWidget(const DoOrDieApp());
    await settleDatabase(tester);

    expect(find.text('마트에서 장보기'), findsOneWidget);

    await tester.tap(find.text('전체 지우기'));
    await settleDatabase(tester);

    expect(find.text('마트에서 장보기'), findsNothing);
    expect(find.text('아직 목표가 없습니다'), findsOneWidget);
  });

  testWidgets('패널티 현황에서 테스트 패널티를 고른다', (WidgetTester tester) async {
    final now = DateTime.now();
    await tester.runAsync(
      () => GoalStore.instance.insert(
        text: '집중하기',
        verification: '',
        responseJson: '',
        penalty: 'youtube',
        startAt: now.subtract(const Duration(minutes: 5)),
        endAt: now.add(const Duration(hours: 1)),
      ),
    );
    await tester.pumpWidget(
      const MaterialApp(home: PenaltyStatusScreen()),
    );
    await settleDatabase(tester);

    expect(find.text('패널티 현황'), findsOneWidget);
    expect(find.text('현황'), findsOneWidget);
    expect(find.text('적용 중인 목표'), findsNothing);
    expect(find.text('유튜브만 막습니다'), findsNWidgets(2));
    expect(find.text('아직 고르지 않았습니다'), findsOneWidget);

    await tester.tap(find.text('SNS 금지'));
    await tester.pump();

    expect(find.text('테스트: SNS 금지'), findsOneWidget);
    expect(find.text('유튜브만 막습니다'), findsNWidgets(2));
    expect(PenaltyTestSelection.code, 'sns');

    await tester.tap(find.text('적용'));
    await tester.pump();

    expect(find.text('유튜브, 인스타그램, 페이스북을 막습니다'), findsNWidgets(2));
  });

  testWidgets('설정 화면에 권한 항목이 있다', (WidgetTester tester) async {
    await tester.pumpWidget(const MaterialApp(home: Scaffold(body: PermissionSettingsPage())));
    await tester.pump();

    expect(find.text('사용 정보 접근'), findsOneWidget);
    expect(find.text('다른 앱 위에 표시'), findsOneWidget);
    expect(find.text('카메라'), findsOneWidget);
    expect(find.text('정확한 알람'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('배터리'), 200);
    expect(find.text('배터리'), findsOneWidget);
    expect(find.text('알림'), findsNothing);
  });

  testWidgets('홈의 설정 아이콘을 누르면 권한 설정이 열린다', (WidgetTester tester) async {
    await tester.pumpWidget(const DoOrDieApp());
    await tester.tap(find.byTooltip('설정'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.widgetWithText(AppBar, '설정'), findsOneWidget);
    expect(find.text('사용 정보 접근'), findsOneWidget);
    await settleDatabase(tester);
  });

  testWidgets('프로필 아이콘을 누르면 로그인 화면이 열린다', (WidgetTester tester) async {
    await tester.pumpWidget(const DoOrDieApp());
    await tester.tap(find.byTooltip('로그인'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text('로그인'), findsOneWidget);
    expect(find.widgetWithText(FilledButton, '카카오로 로그인'), findsOneWidget);
    await settleDatabase(tester);
  });

  testWidgets('통제 화면의 홈 화면 버튼은 홈으로 돌아간다', (WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) {
            return Scaffold(
              body: TextButton(
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (context) => const ControlScreen(),
                    ),
                  );
                },
                child: const Text('열기'),
              ),
            );
          },
        ),
      ),
    );

    await tester.tap(find.text('열기'));
    await tester.pumpAndSettle();

    expect(find.text('통제중입니다'), findsOneWidget);
    expect(find.widgetWithText(FilledButton, '홈 화면'), findsOneWidget);
    expect(find.byType(AppBar), findsNothing);

    await tester.tap(find.text('홈 화면'));
    await tester.pumpAndSettle();

    expect(find.text('통제중입니다'), findsNothing);
    expect(find.text('열기'), findsOneWidget);
  });

  testWidgets('디버그 스위치는 B 화면으로 바꾼다', (WidgetTester tester) async {
    await tester.pumpWidget(const DoOrDieApp());
    await tester.pump();

    expect(find.text('To Do'), findsOneWidget);
    expect(find.text('UI A'), findsOneWidget);

    await tester.tap(find.text('UI A'));
    await tester.pump();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 2000));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('무엇을 다짐하시나요?'), findsNothing);
    expect(find.text('당신의 다짐은?'), findsOneWidget);
    expect(find.text('등록된 일정'), findsOneWidget);
    expect(find.text('홈'), findsNothing);
    expect(find.text('UI B'), findsOneWidget);
    await settleDatabase(tester);
  });

  testWidgets('B 홈 다짐 칸은 글자를 넣으면 안내가 사라진다', (WidgetTester tester) async {
    await tester.pumpWidget(MaterialApp(theme: themeB(), home: const ui_b.HomeScreen()));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('등록된 일정이 없습니다'), findsOneWidget);
    expect(find.text('당신의 다짐은?'), findsOneWidget);
    expect(find.text('등록'), findsOneWidget);

    await tester.enterText(find.byType(TextField), '아침 6시에 일어난다');
    await tester.pump();
    final hintOpacity = tester.widget<AnimatedOpacity>(
      find.ancestor(of: find.text('당신의 다짐은?'), matching: find.byType(AnimatedOpacity)),
    );
    expect(hintOpacity.opacity, 0);
    expect(find.text('아침 6시에 일어난다'), findsOneWidget);
  });

  testWidgets('B 홈은 등록된 일정을 시간순으로 보여 준다', (WidgetTester tester) async {
    final morning = DateTime(2026, 11, 18, 9);
    final evening = DateTime(2026, 11, 18, 21);
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('ko'),
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: const [Locale('ko')],
        theme: themeB(),
        home: ui_b.HomeScreen(
          schedules: [
            StoredGoal(
              id: 1,
              text: '아침 운동',
              verification: '사진',
              responseJson: '{}',
              createdAt: morning,
              startAt: morning,
              endAt: morning.add(const Duration(hours: 1)),
            ),
            StoredGoal(
              id: 2,
              text: '저녁 정리',
              verification: '사진',
              responseJson: '{}',
              createdAt: evening,
              startAt: evening,
              endAt: evening.add(const Duration(hours: 1)),
            ),
          ],
        ),
      ),
    );
    await tester.pump();

    expect(find.text('등록된 일정이 없습니다'), findsNothing);
    expect(find.text('아침 운동'), findsOneWidget);
    expect(find.text('저녁 정리'), findsOneWidget);
    expect(
      tester.getTopLeft(find.text('아침 운동')).dy,
      lessThan(tester.getTopLeft(find.text('저녁 정리')).dy),
    );
    expect(find.textContaining('09:00'), findsOneWidget);
    expect(find.textContaining('10:00'), findsOneWidget);

    await tester.tap(find.text('아침 운동'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('상세'), findsOneWidget);
    tester.state<NavigatorState>(find.byType(Navigator)).pop();
    await tester.pump();
  });

  testWidgets('B 홈은 로그인, 캘린더, 설정, 등록을 연다', (WidgetTester tester) async {
    await tester.pumpWidget(MaterialApp(theme: themeB(), home: const ui_b.HomeScreen()));
    await tester.pump();

    await tester.tap(find.byIcon(Icons.person_outline));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('카카오 계정으로 로그인합니다'), findsOneWidget);

    tester.state<NavigatorState>(find.byType(Navigator)).pop();
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.calendar_today_outlined));
    await tester.pumpAndSettle();
    expect(find.text('캘린더'), findsOneWidget);

    tester.state<NavigatorState>(find.byType(Navigator)).pop();
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.settings_outlined));
    await tester.pumpAndSettle();
    expect(find.text('설정'), findsWidgets);

    tester.state<NavigatorState>(find.byType(Navigator)).pop();
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), '아침 6시에 일어난다');
    await tester.tap(find.text('등록'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('인증 방법'), findsOneWidget);
    expect(find.text('아침 6시에 일어난다'), findsWidgets);
    await settleDatabase(tester);
  });
}
