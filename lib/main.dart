import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'control_screen.dart';
import 'home_screen.dart';
import 'services/api/goal_sync.dart';
import 'services/api/server_login.dart';
import 'services/api/session_token.dart';
import 'services/api/sync_log.dart';
import 'services/kakao/kakao_login.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await prepareKakaoSdk();
  try {
    if (await kakaoAccessToken() == null) {
      await clearSessionToken();
    } else if (await ServerLogin.signIn()) {
      try {
        await GoalSyncService.syncIfSignedIn();
      } catch (error, stackTrace) {
        logSyncError('main syncIfSignedIn', error, stackTrace);
      }
    }
  } catch (error, stackTrace) {
    logSyncError('main server login', error, stackTrace);
  }
  runApp(const DoOrDieApp());
}

class DoOrDieApp extends StatefulWidget {
  const DoOrDieApp({super.key});

  @override
  State<DoOrDieApp> createState() => _DoOrDieAppState();
}

class _DoOrDieAppState extends State<DoOrDieApp> with WidgetsBindingObserver {
  static const _channel = MethodChannel('do_or_die/app_block');

  final _navigatorKey = GlobalKey<NavigatorState>();
  var _handledLaunchRoute = false;
  var _controlOpen = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _channel.setMethodCallHandler((call) async {
      if (call.method == 'openControl') {
        _openControl();
      }
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _openLaunchRoute();
      _consumePendingControl();
    });
  }

  void _openLaunchRoute() {
    if (_handledLaunchRoute) {
      return;
    }
    _handledLaunchRoute = true;
    if (WidgetsBinding.instance.platformDispatcher.defaultRouteName ==
        ControlScreen.routeName) {
      _openControl();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _channel.setMethodCallHandler(null);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _consumePendingControl();
    }
  }

  Future<void> _consumePendingControl() async {
    try {
      final pending = await _channel.invokeMethod<bool>('consumeOpenControl');
      if (pending == true) {
        _openControl();
      }
    } on MissingPluginException {
      return;
    } on PlatformException {
      return;
    }
  }

  void _openControl() {
    if (_controlOpen) {
      return;
    }
    final navigator = _navigatorKey.currentState;
    if (navigator == null) {
      return;
    }
    _controlOpen = true;
    navigator
        .push<void>(
          MaterialPageRoute<void>(
            settings: const RouteSettings(name: ControlScreen.routeName),
            builder: (context) => const ControlScreen(),
          ),
        )
        .whenComplete(() {
          _controlOpen = false;
        });
  }

  @override
  Widget build(BuildContext context) {
    const background = Color(0xFF101218);
    const surface = Color(0xFF1B1E27);
    const red = Color(0xFFE23B3B);

    return MaterialApp(
      title: 'TO DO OR DIE',
      locale: const Locale('ko'),
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: const [Locale('ko')],
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: background,
        colorScheme: const ColorScheme.dark(
          primary: red,
          onPrimary: Colors.white,
          surface: surface,
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: surface,
          hintStyle: const TextStyle(color: Colors.white38),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: BorderSide.none,
          ),
        ),
        filledButtonTheme: FilledButtonThemeData(
          style: FilledButton.styleFrom(
            backgroundColor: red,
            foregroundColor: Colors.white,
            disabledBackgroundColor: const Color(0xFF3A2A2A),
            disabledForegroundColor: Colors.white38,
            minimumSize: const Size.fromHeight(52),
            textStyle: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
          ),
        ),
      ),
      navigatorKey: _navigatorKey,
      home: const HomeScreen(),
    );
  }
}
