import 'dart:async';
import 'dart:io' show Platform;
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

String formatBytes(int bytes) {
  if (bytes < 1024) return '$bytes B';
  final kb = bytes / 1024;
  if (kb < 1024) return '${kb.toStringAsFixed(kb < 10 ? 1 : 0)} KB';
  final mb = kb / 1024;
  if (mb < 1024) return '${mb.toStringAsFixed(mb < 10 ? 1 : 0)} MB';
  final gb = mb / 1024;
  return '${gb.toStringAsFixed(2)} GB';
}

String formatRelativeTime(DateTime? time, {DateTime? now}) {
  if (time == null) return 'Never';
  final current = now ?? DateTime.now();
  final diff = current.difference(time);
  if (diff.isNegative || diff.inSeconds < 60) return 'Just now';
  if (diff.inMinutes < 60) {
    final n = diff.inMinutes;
    return '$n minute${n == 1 ? '' : 's'} ago';
  }
  if (diff.inHours < 24 && current.day == time.day) {
    final n = diff.inHours;
    return '$n hour${n == 1 ? '' : 's'} ago';
  }
  final today = DateTime(current.year, current.month, current.day);
  final day = DateTime(time.year, time.month, time.day);
  final dayDiff = today.difference(day).inDays;
  if (dayDiff == 1) return 'Yesterday';
  if (dayDiff > 1 && dayDiff < 7) return '$dayDiff days ago';
  return DateFormat('MMM d, y').format(time);
}

String formatDateTime(DateTime time) =>
    DateFormat('MMM d, y • HH:mm').format(time);

String formatTime(DateTime time) => DateFormat('HH:mm').format(time);

String formatDate(DateTime time) => DateFormat('MMM d, y').format(time);

String friendlyPlatform() {
  if (kIsWeb) return 'Web';
  if (Platform.isAndroid) return 'Android';
  if (Platform.isWindows) return 'Windows';
  if (Platform.isLinux) return 'Linux';
  if (Platform.isMacOS) return 'macOS';
  if (Platform.isIOS) return 'iOS';
  return 'Unknown';
}

bool get isDesktopPlatform {
  if (kIsWeb) return false;
  return Platform.isWindows || Platform.isLinux || Platform.isMacOS;
}

bool get isAndroidPlatform => !kIsWeb && Platform.isAndroid;

String platformVersionSummary() {
  try {
    final raw = Platform.operatingSystemVersion.trim();
    if (raw.isEmpty) return friendlyPlatform();
    final singleLine = raw.replaceAll(RegExp(r'\s+'), ' ');
    return singleLine.length > 70
        ? '${singleLine.substring(0, 70)}…'
        : singleLine;
  } catch (_) {
    return friendlyPlatform();
  }
}

String pluralize(int count, String singular, [String? plural]) {
  if (count == 1) return '$count $singular';
  return '$count ${plural ?? '${singular}s'}';
}

/// Copy text to the clipboard and optionally clear it after 30 seconds.
class KnClipboard {
  KnClipboard._();

  static Timer? _clearTimer;

  static Future<void> copy(String text, {bool autoClear = true}) async {
    await Clipboard.setData(ClipboardData(text: text));
    _clearTimer?.cancel();
    if (autoClear && text.isNotEmpty) {
      _clearTimer = Timer(const Duration(seconds: 30), () async {
        try {
          final current = await Clipboard.getData(Clipboard.kTextPlain);
          if (current?.text == text) {
            await Clipboard.setData(const ClipboardData(text: ''));
          }
        } catch (_) {
          // Clipboard access can fail when the app is in the background.
        }
      });
    }
  }

  static void cancelPendingClear() {
    _clearTimer?.cancel();
    _clearTimer = null;
  }
}

double roundTo(double value, int places) {
  final mod = math.pow(10, places);
  return (value * mod).roundToDouble() / mod;
}
