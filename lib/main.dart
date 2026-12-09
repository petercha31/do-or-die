import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'services/api/account_score.dart';
import 'services/api/server_login.dart';
import 'services/api/session_token.dart';
import 'services/api/sync_log.dart';
import 'services/kakao/kakao_login.dart';
import 'ui/ui_catalog.dart';
import 'ui/ui_version.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await prepareKakaoSdk();
  try {
    if (await kakaoAccessToken() == null) {
      await clearSessionToken();
      await AccountScore.clear();
    } else {
      unawaited(_refreshServerSession());
    }
    await AccountScore.load();
  } catch (error, stackTrace) {
    logSyncError('main server login', error, stackTrace);
  }
  await UiVersion.load();
  runApp(const DoOrDieApp());
}

Future<void> _refreshServerSession() async {
  try {
    await ServerLogin.signIn();
  } catch (error, stackTrace) {
    logSyncError('main server login', error, stackTrace);
  }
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
    UiVersion.load().then((_) {
      if (mounted) {
        setState(() {});
      }
    });
  }

  void _openLaunchRoute() {
    if (_handledLaunchRoute) {
      return;
    }
    _handledLaunchRoute = true;
    if (WidgetsBinding.instance.platformDispatcher.defaultRouteName ==
        controlRouteName) {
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
            settings: const RouteSettings(name: controlRouteName),
            builder: (context) => controlFor(),
          ),
        )
        .whenComplete(() {
          _controlOpen = false;
        });
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'TO DO OR DIE',
      locale: const Locale('ko'),
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: const [Locale('ko')],
      theme: themeFor(),
      navigatorKey: _navigatorKey,
      home: homeFor(),
    );
  }
}
