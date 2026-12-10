import 'dart:typed_data';

import 'package:do_or_die/main.dart';
import 'package:do_or_die/ui/a/home_screen.dart' as ui_a;
import 'package:do_or_die/ui/a/theme.dart';
import 'package:do_or_die/ui/a/calendar_screen.dart';
import 'package:do_or_die/ui/a/control_screen.dart';
import 'package:do_or_die/ui/a/penalty_status_screen.dart';
import 'package:do_or_die/ui/a/permission_settings_screen.dart';
import 'package:do_or_die/services/gemini/object_sighting.dart';
import 'package:do_or_die/ui/b/entry_screen.dart';
import 'package:do_or_die/ui/b/first_quest_screen.dart';
import 'package:do_or_die/ui/b/home_screen.dart' as ui_b;
import 'package:do_or_die/ui/b/onboarding_screen.dart';
import 'package:do_or_die/ui/b/settings_screen.dart';
import 'package:do_or_die/ui/b/theme.dart';
import 'package:do_or_die/ui/c/home_screen.dart' as ui_c;
import 'package:do_or_die/ui/c/theme.dart';
import 'package:do_or_die/services/notifications/goal_reminders.dart';
import 'package:do_or_die/services/api/account_score.dart';
import 'package:do_or_die/services/api/goal_sync.dart';
import 'package:do_or_die/services/api/server_login.dart';
import 'package:do_or_die/services/goals/goal_store.dart';
import 'package:do_or_die/services/permissions/device_permissions.dart';
import 'package:do_or_die/widgets/reminder_delay_notice.dart';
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
    OnboardingGate.remember = false;
    OnboardingGate.seen = false;
    FirstQuest.remember = false;
    FirstQuest.step = FirstQuestStep.photo;
    AccountScore.remember = false;
    AccountScore.score.value = 0;
    GoalSyncService.allowSync = false;
    ServerLogin.allowLogin = false;
    GoalReminders.allowSystemPrompt = false;
    GoalStore.instance.dropConnection();
    PenaltyTestSelection.code = null;
    PenaltyTestSelection.appliedCode = null;
  });

  tearDown(() {
    OnboardingGate.remember = true;
    OnboardingGate.seen = false;
    FirstQuest.remember = true;
    FirstQuest.step = FirstQuestStep.photo;
    AccountScore.remember = true;
    AccountScore.score.value = 0;
    GoalSyncService.allowSync = true;
    ServerLogin.allowLogin = true;
    GoalReminders.allowSystemPrompt = true;
  });

  Future<void> pumpScreenA(WidgetTester tester) {
    return tester.pumpWidget(
      MaterialApp(
        theme: themeA(),
        locale: const Locale('ko'),
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: const [Locale('ko')],
        home: const ui_a.HomeScreen(),
      ),
    );
  }

  Future<void> settleDatabase(WidgetTester tester) async {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 500)),
    );
    await tester.pump();
  }

  testWidgets('응답 화면 버튼을 누르면 입력한 문장으로 응답 화면이 열린다', (WidgetTester tester) async {
    await pumpScreenA(tester);

    expect(find.text('To Do'), findsOneWidget);
    expect(find.text('목록'), findsOneWidget);
    final input = find.byKey(const Key('goal-input'));
    expect(tester.getSize(input).height, ui_a.HomeScreen.inputCollapsedHeight);

    await tester.tap(find.byType(TextField));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));
    expect(tester.getSize(input).height, ui_a.HomeScreen.inputExpandedHeight);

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
    await pumpScreenA(tester);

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
    await pumpScreenA(tester);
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
    await tester.pumpWidget(const MaterialApp(home: PenaltyStatusScreen()));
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
    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: PermissionSettingsPage())),
    );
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
    await pumpScreenA(tester);
    await tester.tap(find.byTooltip('설정'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.widgetWithText(AppBar, '설정'), findsOneWidget);
    expect(find.text('사용 정보 접근'), findsOneWidget);
    await settleDatabase(tester);
  });

  testWidgets('프로필 아이콘을 누르면 로그인 화면이 열린다', (WidgetTester tester) async {
    await pumpScreenA(tester);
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

  testWidgets('앱은 B 진입 화면으로 열리고 UI A 전환은 없다', (WidgetTester tester) async {
    await tester.pumpWidget(const DoOrDieApp());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 2000));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('다짐을 적고\n시간 안에 지키세요'), findsOneWidget);

    await tester.tap(find.text('다음'));
    await tester.pumpAndSettle();
    expect(find.text('한 줄로 다짐'), findsOneWidget);

    await tester.tap(find.text('다음'));
    await tester.pumpAndSettle();
    expect(find.text('알림을\n허용해 주세요'), findsOneWidget);
    expect(find.text('곧 나타나는 화면에서 허용을 눌러주세요'), findsOneWidget);

    await tester.tap(find.text('확인'));
    await tester.pumpAndSettle();

    expect(find.text('바로 앞에 있는\n물건을 찍어 주세요'), findsOneWidget);
    expect(find.text('UI A'), findsNothing);
    expect(find.text('UI B'), findsNothing);

    await tester.pumpWidget(
      MaterialApp(theme: themeB(), home: const EntryScreen()),
    );
    expect(find.text('카카오로 계속'), findsOneWidget);
    expect(find.text('휴대폰 번호로 계속'), findsNothing);
    await settleDatabase(tester);
  });

  testWidgets('C 홈은 Daybook형 탭과 빈 다짐 카드를 보여 준다', (WidgetTester tester) async {
    await tester.pumpWidget(MaterialApp(theme: themeC(), home: const ui_c.HomeScreen()));
    await tester.pumpAndSettle();

    expect(find.text('do or die'), findsOneWidget);
    expect(find.text('다짐'), findsOneWidget);
    expect(find.text('달력'), findsOneWidget);
    expect(find.text('안내'), findsOneWidget);
    expect(find.text('더보기'), findsOneWidget);
    expect(find.text('다짐은 적는 순간부터\n시간 안에 남습니다.'), findsOneWidget);

    await tester.tap(find.text('달력'));
    await tester.pumpAndSettle();
    expect(find.textContaining('일의 다짐이 없습니다'), findsOneWidget);

    await tester.tap(find.byType(FloatingActionButton));
    await tester.pumpAndSettle();
    expect(find.text('여기에 다짐을 적으세요'), findsOneWidget);
    await settleDatabase(tester);
  });

  testWidgets('첫 퀘스트는 찍은 물건을 설명하고 칭찬한 뒤 로그인을 연다', (WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: FirstQuestScreen(
          signedIn: false,
          takePhoto: () async => QuestPhoto(
            bytes: Uint8List.fromList([1]),
            mimeType: 'image/jpeg',
          ),
          describePhoto: (photo) async => const ObjectSighting(
            name: '머그컵',
            explain: '손잡이가 있는 잔입니다.',
            praise: '바로 앞에서 또렷하게 찍었어요.',
          ),
        ),
      ),
    );

    await tester.tap(find.text('사진 찍기'));
    await tester.pumpAndSettle();

    expect(find.text('머그컵'), findsOneWidget);
    expect(find.text('손잡이가 있는 잔입니다.'), findsOneWidget);
    expect(find.text('바로 앞에서 또렷하게 찍었어요.'), findsOneWidget);

    await tester.tap(find.text('로그인하고 다짐하기'));
    await tester.pumpAndSettle();

    expect(FirstQuest.step, FirstQuestStep.pledge);
    expect(find.text('카카오로 계속'), findsOneWidget);
  });

  testWidgets('다짐 퀘스트는 홈에서 무엇이든 등록하라고 알려 준다', (WidgetTester tester) async {
    FirstQuest.step = FirstQuestStep.pledge;
    await tester.pumpWidget(
      MaterialApp(
        theme: themeB(),
        home: const ui_b.HomeScreen(schedules: []),
      ),
    );

    expect(find.text('다짐을 한 줄 등록하세요'), findsOneWidget);
    expect(find.text('무엇이든 가능합니다. 등록하면 보상을 드립니다.'), findsOneWidget);
    expect(find.text('당신의 다짐은?'), findsOneWidget);
  });

  testWidgets('다짐 등록 보상은 적은 문장을 보여 준다', (WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: PledgeQuestReward(sentence: '물 한 잔 마시기')),
    );

    expect(find.text('다짐을 등록했어요'), findsOneWidget);
    expect(find.text('물 한 잔 마시기'), findsOneWidget);
    expect(
      find.text('한 줄을 적은 것만으로 시작입니다. 이제 그 시간 안에 지키면 됩니다.'),
      findsOneWidget,
    );
  });

  testWidgets('B 홈은 계정 점수를 보여 준다', (WidgetTester tester) async {
    AccountScore.score.value = 12;
    await tester.pumpWidget(
      MaterialApp(
        theme: themeB(),
        home: const ui_b.HomeScreen(schedules: []),
      ),
    );

    expect(find.text('12점'), findsOneWidget);
  });

  testWidgets('B 홈 다짐 칸은 누르면 커지고 글자를 넣으면 안내가 사라진다', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(theme: themeB(), home: const ui_b.HomeScreen()),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('등록된 일정이 없습니다'), findsOneWidget);
    expect(find.text('당신의 다짐은?'), findsOneWidget);
    expect(find.text('등록'), findsOneWidget);

    final box = find.byKey(const Key('pledge-field'));
    expect(
      tester.getSize(box).height,
      ui_b.HomeScreen.pledgeFieldCollapsedHeight,
    );

    await tester.tap(find.byType(TextField));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));
    expect(
      tester.getSize(box).height,
      ui_b.HomeScreen.pledgeFieldExpandedHeight,
    );
    final fieldRect = tester.getRect(box);
    final buttonRect = tester.getRect(find.widgetWithText(TextButton, '등록'));
    expect(buttonRect.top, greaterThanOrEqualTo(fieldRect.bottom - 1));
    expect(buttonRect.right, closeTo(fieldRect.right, 1));

    await tester.tap(find.text('등록된 일정'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    final shrinking = tester.getSize(box).height;
    expect(shrinking, greaterThan(ui_b.HomeScreen.pledgeFieldCollapsedHeight));
    expect(shrinking, lessThan(ui_b.HomeScreen.pledgeFieldExpandedHeight));
    await tester.pump(const Duration(milliseconds: 200));
    expect(
      tester.getSize(box).height,
      ui_b.HomeScreen.pledgeFieldCollapsedHeight,
    );

    await tester.enterText(find.byType(TextField), '아침 6시에 일어난다');
    await tester.pump();
    final hintOpacity = tester.widget<AnimatedOpacity>(
      find.ancestor(
        of: find.text('당신의 다짐은?'),
        matching: find.byType(AnimatedOpacity),
      ),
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
    await tester.pumpWidget(
      MaterialApp(theme: themeB(), home: const ui_b.HomeScreen()),
    );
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

  testWidgets('알림이 늦어질 수 있으면 홈에 지연 안내를 보여주고 닫을 수 있다', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: ReminderDelayNotice(
            permissions: DevicePermissionState(
              usageAccess: false,
              overlay: true,
              camera: true,
              exactAlarm: true,
              batteryUnrestricted: true,
            ),
          ),
        ),
      ),
    );

    expect(find.textContaining('알림이 지연될 수 있습니다'), findsOneWidget);
    expect(find.textContaining('알림 설정을 확인하세요'), findsOneWidget);

    await tester.tap(find.textContaining('알림 설정을 확인하세요'));
    await tester.pumpAndSettle();
    expect(find.text('사용 정보'), findsOneWidget);
    expect(find.text('설정'), findsOneWidget);

    tester.state<NavigatorState>(find.byType(Navigator)).pop();
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('닫기'));
    await tester.pump();
    expect(find.textContaining('알림이 지연될 수 있습니다'), findsNothing);
  });

  testWidgets('B 설정에서 허용된 권한 줄을 누르면 동작이 연결되어 있다', (WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: SettingsScreen(
          permissions: DevicePermissionState(
            usageAccess: true,
            overlay: true,
            camera: true,
            exactAlarm: true,
            batteryUnrestricted: true,
          ),
        ),
      ),
    );

    expect(find.text('허용됨'), findsNWidgets(4));
    expect(find.text('제한 없음'), findsOneWidget);
    for (final title in ['사용 정보', '다른 앱 위에 표시', '카메라', '정확한 알람', '배터리']) {
      final row = find.ancestor(
        of: find.text(title),
        matching: find.byType(InkWell),
      );
      expect(row, findsOneWidget);
      expect(tester.widget<InkWell>(row).onTap, isNotNull);
    }
  });

  testWidgets('권한이 모두 허용되면 알림 지연 안내를 숨긴다', (WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: ReminderDelayNotice(
            permissions: DevicePermissionState(
              usageAccess: true,
              overlay: true,
              camera: true,
              exactAlarm: true,
              batteryUnrestricted: true,
            ),
          ),
        ),
      ),
    );

    expect(find.textContaining('알림이 지연될 수 있습니다'), findsNothing);
  });
}
