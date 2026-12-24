import 'package:material_ui/material_ui.dart';

enum VaultItemType { password, note, recovery, identity }

VaultItemType vaultTypeFromString(String? value) {
  for (final type in VaultItemType.values) {
    if (type.name == value) return type;
  }
  return VaultItemType.password;
}

extension VaultItemTypeX on VaultItemType {
  String get label => switch (this) {
    VaultItemType.password => 'Password',
    VaultItemType.note => 'Secure Note',
    VaultItemType.recovery => 'Recovery Codes',
    VaultItemType.identity => 'Identity',
  };

  String get shortLabel => switch (this) {
    VaultItemType.password => 'Password',
    VaultItemType.note => 'Note',
    VaultItemType.recovery => 'Recovery',
    VaultItemType.identity => 'Identity',
  };

  String get secretLabel => switch (this) {
    VaultItemType.password => 'Password',
    VaultItemType.note => 'Note Content',
    VaultItemType.recovery => 'Recovery Codes',
    VaultItemType.identity => 'Identity Details',
  };

  String get usernameLabel => switch (this) {
    VaultItemType.password => 'Username / Email',
    VaultItemType.note => 'Reference',
    VaultItemType.recovery => 'Code Set Summary',
    VaultItemType.identity => 'Identifier',
  };

  IconData get icon => switch (this) {
    VaultItemType.password => Icons.key_rounded,
    VaultItemType.note => Icons.description_outlined,
    VaultItemType.recovery => Icons.restore_rounded,
    VaultItemType.identity => Icons.badge_outlined,
  };
}

class VaultItem {
  final String id;
  final VaultItemType type;
  final bool favorite;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? lastAccessedAt;
  final String title;
  final String username;
  final String secret;
  final String url;
  final String totpSecret;
  final String notes;
  final String folder;
  final List<String> tags;

  const VaultItem({
    required this.id,
    required this.type,
    required this.createdAt,
    required this.updatedAt,
    this.favorite = false,
    this.lastAccessedAt,
    this.title = '',
    this.username = '',
    this.secret = '',
    this.url = '',
    this.totpSecret = '',
    this.notes = '',
    this.folder = 'General',
    this.tags = const [],
  });

  String get initials {
    final cleaned = title
        .trim()
        .replaceAll(RegExp(r'[^A-Za-z0-9 ]'), ' ')
        .trim();
    if (cleaned.isEmpty) return '?';
    final words = cleaned
        .split(RegExp(r'\s+'))
        .where((w) => w.isNotEmpty)
        .toList();
    if (words.length >= 2) {
      return (words[0][0] + words[1][0]).toUpperCase();
    }
    final word = words.first;
    return word.substring(0, word.length >= 2 ? 2 : 1).toUpperCase();
  }

  VaultItem copyWith({
    VaultItemType? type,
    bool? favorite,
    DateTime? updatedAt,
    DateTime? lastAccessedAt,
    String? title,
    String? username,
    String? secret,
    String? url,
    String? totpSecret,
    String? notes,
    String? folder,
    List<String>? tags,
  }) {
    return VaultItem(
      id: id,
      type: type ?? this.type,
      favorite: favorite ?? this.favorite,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      lastAccessedAt: lastAccessedAt ?? this.lastAccessedAt,
      title: title ?? this.title,
      username: username ?? this.username,
      secret: secret ?? this.secret,
      url: url ?? this.url,
      totpSecret: totpSecret ?? this.totpSecret,
      notes: notes ?? this.notes,
      folder: folder ?? this.folder,
      tags: tags ?? this.tags,
    );
  }

  /// All sensitive content. This is what gets encrypted before it touches disk.
  Map<String, dynamic> toPayload() => {
    'title': title,
    'username': username,
    'secret': secret,
    'url': url,
    'totpSecret': totpSecret,
    'notes': notes,
    'folder': folder,
    'tags': tags,
  };

  /// Portable form used inside encrypted backups.
  Map<String, dynamic> toBackupJson() => {
    'id': id,
    'type': type.name,
    'favorite': favorite,
    'createdAt': createdAt.millisecondsSinceEpoch,
    'updatedAt': updatedAt.millisecondsSinceEpoch,
    'lastAccessedAt': lastAccessedAt?.millisecondsSinceEpoch,
    ...toPayload(),
  };

  factory VaultItem.fromPayload({
    required String id,
    required VaultItemType type,
    required bool favorite,
    required DateTime createdAt,
    required DateTime updatedAt,
    DateTime? lastAccessedAt,
    required Map<String, dynamic> payload,
  }) {
    return VaultItem(
      id: id,
      type: type,
      favorite: favorite,
      createdAt: createdAt,
      updatedAt: updatedAt,
      lastAccessedAt: lastAccessedAt,
      title: payload['title'] as String? ?? '',
      username: payload['username'] as String? ?? '',
      secret: payload['secret'] as String? ?? '',
      url: payload['url'] as String? ?? '',
      totpSecret: payload['totpSecret'] as String? ?? '',
      notes: payload['notes'] as String? ?? '',
      folder: (payload['folder'] as String? ?? 'General').trim().isEmpty
          ? 'General'
          : (payload['folder'] as String).trim(),
      tags:
          (payload['tags'] as List?)
              ?.map((e) => e.toString())
              .where((e) => e.isNotEmpty)
              .toList() ??
          const [],
    );
  }

  factory VaultItem.fromBackupJson(Map<String, dynamic> json) {
    return VaultItem.fromPayload(
      id: json['id'] as String,
      type: vaultTypeFromString(json['type'] as String?),
      favorite: json['favorite'] as bool? ?? false,
      createdAt: DateTime.fromMillisecondsSinceEpoch(
        (json['createdAt'] as num).toInt(),
      ),
      updatedAt: DateTime.fromMillisecondsSinceEpoch(
        (json['updatedAt'] as num?)?.toInt() ??
            (json['createdAt'] as num).toInt(),
      ),
      lastAccessedAt: json['lastAccessedAt'] == null
          ? null
          : DateTime.fromMillisecondsSinceEpoch(
              (json['lastAccessedAt'] as num).toInt(),
            ),
      payload: json,
    );
  }
}

/// Parses a comma or newline separated tag list into clean unique tags.
List<String> parseTags(String input) {
  final seen = <String>{};
  final out = <String>[];
  for (final raw in input.split(RegExp(r'[,\n]'))) {
    final tag = raw.trim();
    if (tag.isEmpty) continue;
    final key = tag.toLowerCase();
    if (seen.add(key)) out.add(tag);
  }
  return out;
}
