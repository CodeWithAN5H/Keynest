enum IdentityCategory {
  email,
  social,
  finance,
  work,
  developer,
  shopping,
  entertainment,
  other,
}

extension IdentityCategoryX on IdentityCategory {
  String get label => switch (this) {
    IdentityCategory.email => 'Email',
    IdentityCategory.social => 'Social',
    IdentityCategory.finance => 'Finance',
    IdentityCategory.work => 'Work',
    IdentityCategory.developer => 'Developer',
    IdentityCategory.shopping => 'Shopping',
    IdentityCategory.entertainment => 'Entertainment',
    IdentityCategory.other => 'Other',
  };
}

IdentityCategory identityCategoryFromString(String? value) {
  for (final c in IdentityCategory.values) {
    if (c.name == value) return c;
  }
  return IdentityCategory.other;
}

enum AccountStatus { active, dormant, needsReview, closed }

extension AccountStatusX on AccountStatus {
  String get label => switch (this) {
    AccountStatus.active => 'Active',
    AccountStatus.dormant => 'Dormant',
    AccountStatus.needsReview => 'Needs review',
    AccountStatus.closed => 'Closed',
  };
}

AccountStatus accountStatusFromString(String? value) {
  for (final s in AccountStatus.values) {
    if (s.name == value) return s;
  }
  return AccountStatus.active;
}

class IdentityAccount {
  final String id;
  final DateTime createdAt;
  final DateTime updatedAt;
  final String serviceName;
  final String username;
  final IdentityCategory category;
  final AccountStatus status;

  /// Linked Vault item ids (typically one credential).
  final List<String> linkedVaultIds;
  final List<String> emails;
  final List<String> phones;
  final bool twoFactorEnabled;
  final String twoFactorMethod;
  final String recoveryEmail;
  final String recoveryPhone;
  final List<String> recoveryMethods;
  final String backupCodes;
  final String subscription;
  final String notes;
  final List<String> connectedServices;

  const IdentityAccount({
    required this.id,
    required this.createdAt,
    required this.updatedAt,
    this.serviceName = '',
    this.username = '',
    this.category = IdentityCategory.other,
    this.status = AccountStatus.active,
    this.linkedVaultIds = const [],
    this.emails = const [],
    this.phones = const [],
    this.twoFactorEnabled = false,
    this.twoFactorMethod = '',
    this.recoveryEmail = '',
    this.recoveryPhone = '',
    this.recoveryMethods = const [],
    this.backupCodes = '',
    this.subscription = '',
    this.notes = '',
    this.connectedServices = const [],
  });

  bool get hasRecoveryInfo =>
      recoveryEmail.trim().isNotEmpty ||
      recoveryPhone.trim().isNotEmpty ||
      recoveryMethods.isNotEmpty;

  bool get hasBackupCodes => backupCodes.trim().isNotEmpty;

  int get backupCodeCount {
    final lines = backupCodes
        .split(RegExp(r'[\s,]+'))
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .length;
    return lines;
  }

  String get initials {
    final cleaned = serviceName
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

  IdentityAccount copyWith({
    DateTime? updatedAt,
    String? serviceName,
    String? username,
    IdentityCategory? category,
    AccountStatus? status,
    List<String>? linkedVaultIds,
    List<String>? emails,
    List<String>? phones,
    bool? twoFactorEnabled,
    String? twoFactorMethod,
    String? recoveryEmail,
    String? recoveryPhone,
    List<String>? recoveryMethods,
    String? backupCodes,
    String? subscription,
    String? notes,
    List<String>? connectedServices,
  }) {
    return IdentityAccount(
      id: id,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      serviceName: serviceName ?? this.serviceName,
      username: username ?? this.username,
      category: category ?? this.category,
      status: status ?? this.status,
      linkedVaultIds: linkedVaultIds ?? this.linkedVaultIds,
      emails: emails ?? this.emails,
      phones: phones ?? this.phones,
      twoFactorEnabled: twoFactorEnabled ?? this.twoFactorEnabled,
      twoFactorMethod: twoFactorMethod ?? this.twoFactorMethod,
      recoveryEmail: recoveryEmail ?? this.recoveryEmail,
      recoveryPhone: recoveryPhone ?? this.recoveryPhone,
      recoveryMethods: recoveryMethods ?? this.recoveryMethods,
      backupCodes: backupCodes ?? this.backupCodes,
      subscription: subscription ?? this.subscription,
      notes: notes ?? this.notes,
      connectedServices: connectedServices ?? this.connectedServices,
    );
  }

  Map<String, dynamic> toPayload() => {
    'serviceName': serviceName,
    'username': username,
    'category': category.name,
    'status': status.name,
    'linkedVaultIds': linkedVaultIds,
    'emails': emails,
    'phones': phones,
    'twoFactorEnabled': twoFactorEnabled,
    'twoFactorMethod': twoFactorMethod,
    'recoveryEmail': recoveryEmail,
    'recoveryPhone': recoveryPhone,
    'recoveryMethods': recoveryMethods,
    'backupCodes': backupCodes,
    'subscription': subscription,
    'notes': notes,
    'connectedServices': connectedServices,
  };

  Map<String, dynamic> toBackupJson() => {
    'id': id,
    'createdAt': createdAt.millisecondsSinceEpoch,
    'updatedAt': updatedAt.millisecondsSinceEpoch,
    ...toPayload(),
  };

  factory IdentityAccount.fromPayload({
    required String id,
    required DateTime createdAt,
    required DateTime updatedAt,
    required Map<String, dynamic> payload,
  }) {
    List<String> listOf(dynamic value) =>
        (value as List?)?.map((e) => e.toString()).toList() ?? const [];
    return IdentityAccount(
      id: id,
      createdAt: createdAt,
      updatedAt: updatedAt,
      serviceName: payload['serviceName'] as String? ?? '',
      username: payload['username'] as String? ?? '',
      category: identityCategoryFromString(payload['category'] as String?),
      status: accountStatusFromString(payload['status'] as String?),
      linkedVaultIds: listOf(payload['linkedVaultIds']),
      emails: listOf(payload['emails']),
      phones: listOf(payload['phones']),
      twoFactorEnabled: payload['twoFactorEnabled'] as bool? ?? false,
      twoFactorMethod: payload['twoFactorMethod'] as String? ?? '',
      recoveryEmail: payload['recoveryEmail'] as String? ?? '',
      recoveryPhone: payload['recoveryPhone'] as String? ?? '',
      recoveryMethods: listOf(payload['recoveryMethods']),
      backupCodes: payload['backupCodes'] as String? ?? '',
      subscription: payload['subscription'] as String? ?? '',
      notes: payload['notes'] as String? ?? '',
      connectedServices: listOf(payload['connectedServices']),
    );
  }

  factory IdentityAccount.fromBackupJson(Map<String, dynamic> json) {
    return IdentityAccount.fromPayload(
      id: json['id'] as String,
      createdAt: DateTime.fromMillisecondsSinceEpoch(
        (json['createdAt'] as num).toInt(),
      ),
      updatedAt: DateTime.fromMillisecondsSinceEpoch(
        (json['updatedAt'] as num?)?.toInt() ??
            (json['createdAt'] as num).toInt(),
      ),
      payload: json,
    );
  }
}

List<String> parseListInput(String input) {
  final seen = <String>{};
  final out = <String>[];
  for (final raw in input.split(RegExp(r'[,\n]'))) {
    final value = raw.trim();
    if (value.isEmpty) continue;
    if (seen.add(value.toLowerCase())) out.add(value);
  }
  return out;
}
