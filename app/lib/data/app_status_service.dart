import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../config.dart';

enum AppStatusKind { ok, optional, grace, forced, locked }

class AppStatus {
  const AppStatus(this.kind, {this.message, this.storeUrl = '', this.graceUntil, this.requiredVersion = ''});

  final AppStatusKind kind;
  final String? message;
  final String storeUrl;
  final DateTime? graceUntil;
  final String requiredVersion;

  static const ok = AppStatus(AppStatusKind.ok);
}

/// Reads the update / lock rules you set in Supabase and decides what this phone should see.
class AppStatusService {
  AppStatusService._();
  static final instance = AppStatusService._();

  /// -1 if a < b, 0 if equal, 1 if a > b. "1.10.0" > "1.9.0".
  static int compare(String a, String b) {
    List<int> parts(String v) => v.split('+').first.split('.').map((p) => int.tryParse(p.trim()) ?? 0).toList();
    final x = parts(a), y = parts(b);
    for (var i = 0; i < 3; i++) {
      final p = i < x.length ? x[i] : 0, q = i < y.length ? y[i] : 0;
      if (p != q) return p < q ? -1 : 1;
    }
    return 0;
  }

  /// Fails open: if the rules cannot be read (no internet), the app simply works.
  Future<AppStatus> check() async {
    try {
      final rows = await Supabase.instance.client
          .schema(AppConfig.schema)
          .rpc('get_app_config')
          .timeout(const Duration(seconds: 8));
      final list = rows as List;
      if (list.isEmpty) return AppStatus.ok;
      final m = Map<String, dynamic>.from(list.first as Map);

      final store = (m['store_url'] as String?) ?? '';
      final updateMessage = (m['update_message'] as String?)?.trim();
      final min = (m['min_version'] as String?) ?? '0.0.0';
      final latest = (m['latest_version'] as String?) ?? '0.0.0';
      final now = DateTime.tryParse((m['server_time'] as String?) ?? '') ?? DateTime.now();
      final graceUntil = DateTime.tryParse((m['grace_until'] as String?) ?? '');
      final current = AppConfig.appVersion;

      if (m['locked'] == true) {
        final lock = (m['lock_message'] as String?)?.trim();
        return AppStatus(AppStatusKind.locked,
            message: (lock == null || lock.isEmpty) ? 'MySchool is paused for a short while. Please try again soon.' : lock);
      }
      if (compare(current, min) < 0) {
        if (graceUntil != null && now.isBefore(graceUntil)) {
          return AppStatus(AppStatusKind.grace,
              message: updateMessage, storeUrl: store, graceUntil: graceUntil.toLocal(), requiredVersion: min);
        }
        return AppStatus(AppStatusKind.forced, message: updateMessage, storeUrl: store, requiredVersion: min);
      }
      if (compare(current, latest) < 0) {
        return AppStatus(AppStatusKind.optional, message: updateMessage, storeUrl: store, requiredVersion: latest);
      }
      return AppStatus.ok;
    } catch (e) {
      debugPrint('App status check skipped: $e');
      return AppStatus.ok;
    }
  }
}
