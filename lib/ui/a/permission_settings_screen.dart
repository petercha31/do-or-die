import 'package:flutter/material.dart';

import '../../services/permissions/device_permissions.dart';
import 'widgets/section_label.dart';

class PermissionSettingsScreen extends StatelessWidget {
  const PermissionSettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('설정')),
      body: const PermissionSettingsPage(),
    );
  }
}

class PermissionSettingsPage extends StatefulWidget {
  const PermissionSettingsPage({super.key});

  @override
  State<PermissionSettingsPage> createState() => _PermissionSettingsPageState();
}

class _PermissionSettingsPageState extends State<PermissionSettingsPage>
    with WidgetsBindingObserver {
  DevicePermissionState _state = DevicePermissionState.unknown;
  var _busy = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _reload();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _reload();
    }
  }

  Future<void> _reload() async {
    final next = await DevicePermissions.load();
    if (!mounted) {
      return;
    }
    setState(() => _state = next);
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
    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        const SectionLabel('권한'),
        const SizedBox(height: 8),
        const Text('패널티와 사진 인증, 시작 알림에 필요한 권한입니다.'),
        _PermissionRow(
          title: '사용 정보 접근',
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
          actionLabel: _state.camera == true ? '설정' : '허용',
          onPressed: _requestCamera,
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
          description: '제한을 끄면 재부팅하거나 앱을 닫아도 통제가 이어집니다.',
          granted: _state.batteryUnrestricted,
          busy: _busy,
          onPressed: () => _run(DevicePermissions.openBatterySettings),
        ),
      ],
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
    this.actionLabel = '설정',
  });

  final String title;
  final String description;
  final bool? granted;
  final bool busy;
  final String actionLabel;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: Material(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
              const SizedBox(height: 4),
              Text(description),
              const SizedBox(height: 12),
              Row(
                children: [
                  Text(_statusLabel(granted), style: const TextStyle(color: Colors.white70)),
                  const Spacer(),
                  TextButton(
                    onPressed: busy ? null : onPressed,
                    child: Text(actionLabel),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

String _statusLabel(bool? granted) {
  if (granted == null) {
    return '확인 못함';
  }
  return granted ? '켜짐' : '꺼짐';
}
