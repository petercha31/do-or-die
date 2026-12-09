import 'package:flutter/material.dart';

import '../../services/permissions/device_permissions.dart';
import 'widgets/b_card.dart';
import 'widgets/b_page.dart';
import 'widgets/b_palette.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key, this.permissions});

  /// 테스트를 위해 기기 권한 대신 이 값을 쓴다. 없으면 기기에서 읽는다.
  final DevicePermissionState? permissions;

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> with WidgetsBindingObserver {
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
      _showMessage('설정을 열지 못했습니다: $error');
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
      await _reload();
    }
  }

  Future<void> _requestCamera() async {
    await _run(() async {
      final result = await DevicePermissions.requestCamera();
      if (!mounted || result != 'denied') {
        return;
      }
      _showMessage('카메라 권한을 허용해 주세요');
    });
  }

  void _showMessage(String message) {
    if (!mounted) {
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    return BPage(
      title: '설정',
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
        children: [
          const Text(
            '패널티와 사진 인증, 시작 알림에 필요한 권한입니다.',
            style: TextStyle(color: BPalette.ink),
          ),
          const SizedBox(height: 12),
          BCard(
            padding: EdgeInsets.zero,
            child: BDivided(
              children: [
                _PermissionRow(
                  title: '사용 정보',
                  description: '패널티가 앞에 나온 앱을 확인합니다.',
                  granted: _state.usageAccess,
                  busy: _busy,
                  onPressed: () => _run(DevicePermissions.openUsageAccessSettings),
                ),
                _PermissionRow(
                  title: '다른 앱 위에 표시',
                  description: '막힌 앱 위에 차단 화면을 띄웁니다.',
                  granted: _state.overlay,
                  busy: _busy,
                  onPressed: () => _run(DevicePermissions.openOverlaySettings),
                ),
                _PermissionRow(
                  title: '카메라',
                  description: '사진 인증에 씁니다.',
                  granted: _state.camera,
                  busy: _busy,
                  actionLabel: '허용',
                  onPressed: _state.camera == true
                      ? () => _run(DevicePermissions.openAppSettings)
                      : _requestCamera,
                ),
                _PermissionRow(
                  title: '정확한 알람',
                  description: '목표 시작 5분 전 알림 시각을 맞춥니다.',
                  granted: _state.exactAlarm,
                  busy: _busy,
                  onPressed: () => _run(DevicePermissions.openExactAlarmSettings),
                ),
                _PermissionRow(
                  title: '배터리',
                  description: '제한을 끄면 앱을 닫아도 통제가 이어집니다.',
                  granted: _state.batteryUnrestricted,
                  busy: _busy,
                  grantedLabel: '제한 없음',
                  onPressed: () => _run(DevicePermissions.openBatterySettings),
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
    required this.title,
    required this.description,
    required this.granted,
    required this.busy,
    required this.onPressed,
    this.actionLabel = '설정 열기',
    this.grantedLabel = '허용됨',
  });

  final String title;
  final String description;
  final bool? granted;
  final bool busy;
  final VoidCallback onPressed;
  final String actionLabel;
  final String grantedLabel;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      child: InkWell(
        onTap: busy ? null : onPressed,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: const TextStyle(fontWeight: FontWeight.w700, color: BPalette.ink)),
                    const SizedBox(height: 2),
                    Text(description, style: const TextStyle(fontSize: 12, color: BPalette.muted)),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              if (granted == true)
                Text(grantedLabel, style: const TextStyle(color: BPalette.green, fontWeight: FontWeight.w600))
              else
                OutlinedButton(
                  onPressed: busy ? null : onPressed,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: BPalette.accent,
                    side: const BorderSide(color: BPalette.accent),
                    visualDensity: VisualDensity.compact,
                  ),
                  child: Text(actionLabel),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
