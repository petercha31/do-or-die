import 'package:flutter/services.dart';

class DevicePermissionState {
  const DevicePermissionState({
    this.usageAccess,
    this.overlay,
    this.camera,
    this.exactAlarm,
    this.batteryUnrestricted,
  });

  final bool? usageAccess;
  final bool? overlay;
  final bool? camera;
  final bool? exactAlarm;
  final bool? batteryUnrestricted;

  /// 설정 화면의 권한 중 꺼진 것이 있다. 아직 확인하지 못한 값만으로는 배너를 띄우지 않는다.
  bool get reminderNoticeNeeded {
    return usageAccess == false ||
        overlay == false ||
        camera == false ||
        exactAlarm == false ||
        batteryUnrestricted == false;
  }

  static const unknown = DevicePermissionState();
}

class DevicePermissions {
  DevicePermissions._();

  static const _channel = MethodChannel('do_or_die/app_block');

  static Future<DevicePermissionState> load() async {
    try {
      final raw = await _channel.invokeMapMethod<String, bool>('permissionStatus');
      if (raw == null) {
        return DevicePermissionState.unknown;
      }
      return DevicePermissionState(
        usageAccess: raw['usageAccess'],
        overlay: raw['overlay'],
        camera: raw['camera'],
        exactAlarm: raw['exactAlarm'],
        batteryUnrestricted: raw['batteryUnrestricted'],
      );
    } on MissingPluginException {
      return DevicePermissionState.unknown;
    }
  }

  static Future<void> openUsageAccessSettings() {
    return _invoke('openUsageAccessSettings');
  }

  static Future<void> openOverlaySettings() {
    return _invoke('openOverlaySettings');
  }

  static Future<void> openExactAlarmSettings() {
    return _invoke('openExactAlarmSettings');
  }

  static Future<void> openBatterySettings() {
    return _invoke('openBatterySettings');
  }

  static Future<void> openAppSettings() {
    return _invoke('openAppSettings');
  }

  static Future<String> requestCamera() async {
    try {
      final result = await _channel.invokeMethod<String>('requestCamera');
      return result ?? 'unsupported';
    } on MissingPluginException {
      return 'unsupported';
    }
  }

  static Future<void> _invoke(String method) async {
    try {
      await _channel.invokeMethod<void>(method);
    } on MissingPluginException {
      return;
    }
  }
}
