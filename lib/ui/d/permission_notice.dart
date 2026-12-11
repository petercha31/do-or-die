import 'package:flutter/material.dart';

import '../../services/permissions/device_permissions.dart';
import 'palette.dart';
import 'settings_screen.dart';

/// 꺼진 권한이 있으면 홈 위에 띄우는 안내. 닫으면 이번 실행 동안 숨긴다.
class PermissionNotice extends StatefulWidget {
  const PermissionNotice({super.key, this.permissions});

  /// 테스트를 위해 기기 권한 대신 이 값을 쓴다. 없으면 기기에서 읽는다.
  final DevicePermissionState? permissions;

  @override
  State<PermissionNotice> createState() => _PermissionNoticeState();
}

class _PermissionNoticeState extends State<PermissionNotice>
    with WidgetsBindingObserver {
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
    if (mounted) {
      setState(() => _state = next);
    }
  }

  Future<void> _open() async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(builder: (context) => const SettingsScreen()),
    );
    await _reload();
  }

  @override
  Widget build(BuildContext context) {
    if (_dismissed || !_state.reminderNoticeNeeded) {
      return const SizedBox.shrink();
    }
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: DPalette.signalSoft,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: _open,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 6, 4, 6),
            child: Row(
              children: [
                const Icon(Icons.warning_amber_rounded, color: DPalette.signal),
                const SizedBox(width: 12),
                const Expanded(
                  child: Text(
                    '꺼진 권한이 있어 알림과 잠금이 늦을 수 있습니다',
                    style: TextStyle(
                      fontSize: 14,
                      height: 1.35,
                      fontWeight: FontWeight.w700,
                      color: DPalette.ink,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: '닫기',
                  onPressed: () => setState(() => _dismissed = true),
                  icon: const Icon(Icons.close, size: 20, color: DPalette.sub),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
