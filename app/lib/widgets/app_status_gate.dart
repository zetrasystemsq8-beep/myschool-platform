import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../config.dart';
import '../data/app_status_service.dart';
import '../theme/app_theme.dart';

/// Sits over the whole app. Locked or must-update: blocks everything. Grace period or optional update: a dismissible banner.
/// Re-checks every time the app comes back to the front.
class AppStatusGate extends StatefulWidget {
  const AppStatusGate({super.key, required this.child});

  final Widget child;

  @override
  State<AppStatusGate> createState() => _AppStatusGateState();
}

class _AppStatusGateState extends State<AppStatusGate> with WidgetsBindingObserver {
  AppStatus _status = AppStatus.ok;
  bool _dismissed = false;
  bool _checking = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _check();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _check();
  }

  Future<void> _check() async {
    if (_checking) return;
    setState(() => _checking = true);
    final s = await AppStatusService.instance.check();
    if (mounted) {
      setState(() {
        _status = s;
        _checking = false;
      });
    }
  }

  Future<void> _openStore() async {
    final url = _status.storeUrl;
    if (url.isEmpty) return;
    try {
      final ok = await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
      if (ok) return;
    } catch (_) {}
    await Clipboard.setData(ClipboardData(text: url));
  }

  String _date(DateTime d) => '${d.day}/${d.month}/${d.year}';

  @override
  Widget build(BuildContext context) {
    final kind = _status.kind;
    final blocked = kind == AppStatusKind.locked || kind == AppStatusKind.forced;
    final soft = (kind == AppStatusKind.grace || kind == AppStatusKind.optional) && !_dismissed;

    return Stack(fit: StackFit.expand, children: [
      widget.child,
      if (blocked) Positioned.fill(child: _block()),
      if (soft)
        Positioned(
          left: 12,
          right: 12,
          bottom: 12,
          child: SafeArea(child: _banner()),
        ),
    ]);
  }

  Widget _block() {
    final locked = _status.kind == AppStatusKind.locked;
    final text = (_status.message != null && _status.message!.isNotEmpty)
        ? _status.message!
        : 'A new version of MySchool is needed to keep going. It only takes a minute.';
    return Material(
      color: AppTheme.green,
      child: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Container(
                width: 88,
                height: 88,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(26),
                  border: Border.all(color: AppTheme.gold, width: 2),
                ),
                child: Icon(locked ? Icons.pause_circle_outline : Icons.system_update, size: 46, color: AppTheme.gold),
              ),
              const SizedBox(height: 24),
              Text(locked ? 'MySchool is paused' : 'Please update MySchool',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold)),
              const SizedBox(height: 12),
              Text(text,
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.white.withValues(alpha: 0.9), fontSize: 16, height: 1.4)),
              if (!locked)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text('Your version: ${AppConfig.appVersion}   ·   needed: ${_status.requiredVersion}',
                      style: TextStyle(color: Colors.white.withValues(alpha: 0.7), fontSize: 13)),
                ),
              const SizedBox(height: 28),
              if (!locked && _status.storeUrl.isNotEmpty)
                FilledButton.icon(
                  style: FilledButton.styleFrom(backgroundColor: AppTheme.gold, foregroundColor: Colors.black),
                  onPressed: _openStore,
                  icon: const Icon(Icons.download),
                  label: const Text('Update now'),
                ),
              const SizedBox(height: 10),
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(foregroundColor: Colors.white, side: const BorderSide(color: Colors.white54)),
                onPressed: _checking ? null : _check,
                icon: const Icon(Icons.refresh),
                label: Text(_checking ? 'Checking...' : 'Try again'),
              ),
            ]),
          ),
        ),
      ),
    );
  }

  Widget _banner() {
    final grace = _status.kind == AppStatusKind.grace;
    final text = (_status.message != null && _status.message!.isNotEmpty)
        ? _status.message!
        : grace
            ? 'Please update MySchool before ${_date(_status.graceUntil!)}. After that, this version will stop working.'
            : 'A new version of MySchool is available.';
    return Material(
      elevation: 8,
      borderRadius: BorderRadius.circular(16),
      color: grace ? const Color(0xFFFFF3D6) : Theme.of(context).colorScheme.surface,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 8, 8),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
          Row(children: [
            Icon(grace ? Icons.warning_amber_rounded : Icons.system_update, color: grace ? const Color(0xFFB26A00) : AppTheme.green),
            const SizedBox(width: 10),
            Expanded(child: Text(text, style: TextStyle(color: grace ? Colors.black87 : null))),
          ]),
          Row(mainAxisAlignment: MainAxisAlignment.end, children: [
            TextButton(onPressed: () => setState(() => _dismissed = true), child: const Text('Later')),
            if (_status.storeUrl.isNotEmpty) FilledButton(onPressed: _openStore, child: const Text('Update')),
          ]),
        ]),
      ),
    );
  }
}
