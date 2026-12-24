const Object _notSet = Object();

/// Non-sensitive application preferences. Stored outside the encrypted vault.
class AppSettings {
  final int autoLockMinutes;
  final bool lockOnBackground;
  final bool biometricEnabled;
  final bool privacySwitcher;
  final bool clearClipboard;
  final bool reduceMotion;
  final List<String> favoriteTools;
  final List<String> recentTools;
  final DateTime? lastBackupAt;

  const AppSettings({
    this.autoLockMinutes = 5,
    this.lockOnBackground = false,
    this.biometricEnabled = false,
    this.privacySwitcher = true,
    this.clearClipboard = true,
    this.reduceMotion = false,
    this.favoriteTools = const [],
    this.recentTools = const [],
    this.lastBackupAt,
  });

  static const List<int> autoLockChoices = [1, 5, 15, 30];

  AppSettings copyWith({
    int? autoLockMinutes,
    bool? lockOnBackground,
    bool? biometricEnabled,
    bool? privacySwitcher,
    bool? clearClipboard,
    bool? reduceMotion,
    List<String>? favoriteTools,
    List<String>? recentTools,
    Object? lastBackupAt = _notSet,
  }) {
    return AppSettings(
      autoLockMinutes: autoLockMinutes ?? this.autoLockMinutes,
      lockOnBackground: lockOnBackground ?? this.lockOnBackground,
      biometricEnabled: biometricEnabled ?? this.biometricEnabled,
      privacySwitcher: privacySwitcher ?? this.privacySwitcher,
      clearClipboard: clearClipboard ?? this.clearClipboard,
      reduceMotion: reduceMotion ?? this.reduceMotion,
      favoriteTools: favoriteTools ?? this.favoriteTools,
      recentTools: recentTools ?? this.recentTools,
      lastBackupAt: identical(lastBackupAt, _notSet)
          ? this.lastBackupAt
          : lastBackupAt as DateTime?,
    );
  }

  Map<String, dynamic> toJson() => {
    'autoLockMinutes': autoLockMinutes,
    'lockOnBackground': lockOnBackground,
    'biometricEnabled': biometricEnabled,
    'privacySwitcher': privacySwitcher,
    'clearClipboard': clearClipboard,
    'reduceMotion': reduceMotion,
    'favoriteTools': favoriteTools,
    'recentTools': recentTools,
    'lastBackupAt': lastBackupAt?.millisecondsSinceEpoch,
  };

  factory AppSettings.fromJson(Map<String, dynamic> json) {
    final lock = (json['autoLockMinutes'] as num?)?.toInt() ?? 5;
    final lastBackup = (json['lastBackupAt'] as num?)?.toInt();
    return AppSettings(
      autoLockMinutes: autoLockChoices.contains(lock) ? lock : 5,
      lockOnBackground: json['lockOnBackground'] as bool? ?? false,
      biometricEnabled: json['biometricEnabled'] as bool? ?? false,
      privacySwitcher: json['privacySwitcher'] as bool? ?? true,
      clearClipboard: json['clearClipboard'] as bool? ?? true,
      reduceMotion: json['reduceMotion'] as bool? ?? false,
      favoriteTools:
          (json['favoriteTools'] as List?)?.map((e) => e.toString()).toList() ??
          const [],
      recentTools:
          (json['recentTools'] as List?)?.map((e) => e.toString()).toList() ??
          const [],
      lastBackupAt: lastBackup == null
          ? null
          : DateTime.fromMillisecondsSinceEpoch(lastBackup),
    );
  }
}
