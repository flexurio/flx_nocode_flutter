import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flx_core_flutter/flx_core_flutter.dart';

/// Centralized guard around [Toast] for contexts where the widget may be
/// unmounted or the host app has not mounted a `ToastificationWrapper`.
class SafeToast {
  const SafeToast._();

  static void success(BuildContext context, String message) {
    _run(context, () => Toast(context).success(message));
  }

  static void fail(BuildContext context, String message) {
    _run(context, () => Toast(context).fail(message));
  }

  static void notify(BuildContext context, String message) {
    _run(context, () => Toast(context).notify(message));
  }

  static void _run(BuildContext context, VoidCallback show) {
    if (!context.mounted) return;
    try {
      show();
    } on AssertionError catch (e) {
      debugPrint('SafeToast skipped (overlay unavailable): $e');
    }
  }
}
