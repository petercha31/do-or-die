import 'package:flutter/material.dart';

import '../../services/permissions/device_permissions.dart';
import 'format.dart';
import 'palette.dart';
import 'session.dart';
import 'widgets.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key, this.permissions});

  /// 테스트를 위해 기기 권한 대신 이 값을 쓴다. 없으면 기기에서 읽는다.
  final DevicePermissionState? permissions;

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen>
    with WidgetsBindingObserver {
  DevicePermissionState _state = DevicePermissionState.unknown;
  var _busy = false;

  @override
  void initState() {
    super.initState();
    final preview = widget.permissions;
    if (preview != null) {
      _state = preview;
      return;
    }
    WidgetsBinding.instance.addObserver(this);
    _reload();
  }

  @override
  void dispose() {
    if (widget.permissions == null) {
      WidgetsBinding.instance.removeObserver(this);
    }
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _reload();
    }
  }

  Future<void> _reload() async {
    if (widget.permissions != null) {
      return;
    }
    final next = await DevicePermissions.load();
    if (mounted) {
      setState(() => _state = next);
    }
  }

  Future<void> _run(Future<void> Function() action) async {
    if (_busy) {
      return;
    }
    setState(() => _busy = true);
    try {
      await action();
    } catch (error) {
      if (mounted) {
        dToast(context, '설정을 열지 못했습니다: ${dErrorText(error)}');
      }
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
      await _reload();
    }
  }

  Future<void> _camera() async {
    if (_state.camera == true) {
      await _run(DevicePermissions.openAppSettings);
      return;
    }
    await _run(() async {
      final result = await DevicePermissions.requestCamera();
      if (mounted && result == 'denied') {
        dToast(context, '카메라 권한을 허용해 주세요');
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final rows = [
      (
        Icons.query_stats,
        '사용 정보',
        '지금 열린 앱이 막을 앱인지 확인합니다.',
        _state.usageAccess,
        () => _run(DevicePermissions.openUsageAccessSettings),
      ),
      (
        Icons.layers_outlined,
        '다른 앱 위에 표시',
        '막힌 앱 위에 잠금 화면을 띄웁니다.',
        _state.overlay,
        () => _run(DevicePermissions.openOverlaySettings),
      ),
      (
        Icons.photo_camera_outlined,
        '카메라',
        '사진으로 약속을 증명합니다.',
        _state.camera,
        _camera,
      ),
      (
        Icons.alarm,
        '정확한 알람',
        '시작 5분 전 알림을 제때 울립니다.',
        _state.exactAlarm,
        () => _run(DevicePermissions.openExactAlarmSettings),
      ),
      (
        Icons.battery_charging_full,
        '배터리 제한 없음',
        '앱을 닫아도 잠금이 이어집니다.',
        _state.batteryUnrestricted,
        () => _run(DevicePermissions.openBatterySettings),
      ),
    ];
    final missing = rows.where((row) => row.$4 == false).length;
    return DPage(
      title: '권한',
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        children: [
          Text(
            missing == 0 ? '약속을 지킬 준비가\n됐습니다' : '꺼진 권한이\n$missing개 있습니다',
            style: const TextStyle(
              fontSize: 28,
              height: 1.25,
              fontWeight: FontWeight.w900,
              color: DPalette.ink,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            '알림, 사진 인증, 앱 잠금이 제대로 동작하려면 모두 켜 두세요.',
            style: TextStyle(fontSize: 15, height: 1.45, color: DPalette.sub),
          ),
          const SizedBox(height: 20),
          DCard(
            padding: EdgeInsets.zero,
            child: DDivided(
              children: [
                for (final row in rows)
                  _PermissionRow(
                    icon: row.$1,
                    title: row.$2,
                    description: row.$3,
                    granted: row.$4,
                    onTap: _busy ? null : row.$5,
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PermissionRow extends StatelessWidget {
  const _PermissionRow({
    required this.icon,
    required this.title,
    required this.description,
    required this.granted,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String description;
  final bool? granted;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final on = granted == true;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        child: Row(
          children: [
            Icon(icon, color: on ? DPalette.pass : DPalette.ink),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: DPalette.ink,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    description,
                    style: const TextStyle(fontSize: 13, color: DPalette.sub),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Text(
              on ? '켜짐' : '켜기',
              style: TextStyle(
                fontWeight: FontWeight.w800,
                color: on ? DPalette.pass : DPalette.signal,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
