import 'package:flutter/services.dart';

class PenaltyBlocker {
  const PenaltyBlocker();

  static const _channel = MethodChannel('do_or_die/app_block');

  /// 기기에 그 패널티를 켠다. `none`이면 끈다.
  Future<String> apply(String code) async {
    try {
      final result = await _channel.invokeMethod<String>('applyPenalty', {
        'code': code,
      });
      return result ?? 'unsupported';
    } on MissingPluginException {
      return 'unsupported';
    }
  }

  Future<void> openUsageAccessSettings() async {
    try {
      await _channel.invokeMethod<void>('openUsageAccessSettings');
    } on MissingPluginException {
      return;
    }
  }

  Future<void> openOverlaySettings() async {
    try {
      await _channel.invokeMethod<void>('openOverlaySettings');
    } on MissingPluginException {
      return;
    }
  }
}
