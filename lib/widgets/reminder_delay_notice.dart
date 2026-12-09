import 'package:flutter/material.dart';

import '../services/permissions/device_permissions.dart';
import '../ui/b/settings_screen.dart';

/// 홈 상단의 알림 지연 안내. 설정 권한이 모두 허용되면 숨긴다.
class ReminderDelayNotice extends StatefulWidget {
  const ReminderDelayNotice({super.key, this.bottom = 0, this.permissions});

  final double bottom;

  /// 테스트를 위해 기기 권한 대신 이 값을 쓴다. 없으면 기기에서 읽는다.
  final DevicePermissionState? permissions;

  @override
  State<ReminderDelayNotice> createState() => _ReminderDelayNoticeState();
}

class _ReminderDelayNoticeState extends State<ReminderDelayNotice> with WidgetsBindingObserver {
  DevicePermissionState _state = DevicePermissionState.unknown;
  var _dismissed = false;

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
    if (!mounted || _same(next)) {
      return;
    }
    setState(() => _state = next);
  }

  bool _same(DevicePermissionState next) {
    return next.usageAccess == _state.usageAccess &&
        next.overlay == _state.overlay &&
        next.camera == _state.camera &&
        next.exactAlarm == _state.exactAlarm &&
        next.batteryUnrestricted == _state.batteryUnrestricted;
  }

  Future<void> _openSettings() async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (context) => const SettingsScreen(),
      ),
    );
    if (mounted) {
      await _reload();
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_dismissed || !_state.reminderNoticeNeeded) {
      return const SizedBox.shrink();
    }
    return Padding(
      padding: EdgeInsets.only(bottom: widget.bottom),
      child: _ReminderDelayBanner(
        onOpenSettings: _openSettings,
        onClose: () => setState(() => _dismissed = true),
      ),
    );
  }
}

class _ReminderDelayBanner extends StatelessWidget {
  const _ReminderDelayBanner({required this.onOpenSettings, required this.onClose});

  static const color = Color(0xFF0091FF);

  final VoidCallback onOpenSettings;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: color,
      child: InkWell(
        onTap: onOpenSettings,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 4, 4),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Expanded(
                child: Padding(
                  padding: EdgeInsets.symmetric(vertical: 8),
                  child: Text.rich(
                    TextSpan(
                      style: TextStyle(color: Colors.white, fontSize: 15, height: 1.35),
                      children: [
                        TextSpan(text: '알림이 지연될 수 있습니다. '),
                        TextSpan(
                          text: '알림 설정을 확인하세요.',
                          style: TextStyle(
                            decoration: TextDecoration.underline,
                            decorationColor: Colors.white,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              IconButton(
                tooltip: '닫기',
                onPressed: onClose,
                icon: const Icon(Icons.close, color: Colors.white),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
