import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart' show AppLifecycleState;
import 'package:shared_preferences/shared_preferences.dart';

import '../core/insights.dart';
import '../data/data_repository.dart';
import '../data/database_service.dart';
import '../models/app_settings.dart';
import '../models/identity_account.dart';
import '../models/vault_item.dart';
import '../security/backup_service.dart';
import '../security/biometric_service.dart';
import '../security/crypto_service.dart';
import '../security/key_utils.dart';
import '../security/secure_key_store.dart';

enum AppPhase { booting, needsSetup, locked, unlocked }

class KeynestException implements Exception {
  final String message;
  const KeynestException(this.message);

  @override
  String toString() => message;
}

class InvalidMasterPasswordException extends KeynestException {
  const InvalidMasterPasswordException()
    : super('Incorrect master password. Try again.');
}

class RecoveryKeyException extends KeynestException {
  const RecoveryKeyException([
    super.message = 'That recovery key is not valid for this vault.',
  ]);
}

class _VaultMeta {
  final int version;
  final DateTime createdAt;
  final WrappedKey master;
  final WrappedKey? recovery;
  final EncryptedBlob verifier;

  const _VaultMeta({
    required this.version,
    required this.createdAt,
    required this.master,
    required this.recovery,
    required this.verifier,
  });

  _VaultMeta copyWith({WrappedKey? master, WrappedKey? recovery}) {
    return _VaultMeta(
      version: version,
      createdAt: createdAt,
      master: master ?? this.master,
      recovery: recovery ?? this.recovery,
      verifier: verifier,
    );
  }

  Map<String, dynamic> toJson() => {
    'version': version,
    'createdAt': createdAt.millisecondsSinceEpoch,
    'master': master.toJson(),
    'recovery': recovery?.toJson(),
    'verifier': verifier.toJson(),
  };

  factory _VaultMeta.fromJson(Map<String, dynamic> json) {
    return _VaultMeta(
      version: (json['version'] as num?)?.toInt() ?? 1,
      createdAt: DateTime.fromMillisecondsSinceEpoch(
        (json['createdAt'] as num?)?.toInt() ?? 0,
      ),
      master: WrappedKey.fromJson(
        Map<String, dynamic>.from(json['master'] as Map),
      ),
      recovery: json['recovery'] == null
          ? null
          : WrappedKey.fromJson(
              Map<String, dynamic>.from(json['recovery'] as Map),
            ),
      verifier: EncryptedBlob.fromJson(
        Map<String, dynamic>.from(json['verifier'] as Map),
      ),
    );
  }
}

/// Owns app state: lifecycle, vault key, decrypted records, settings and
/// security operations. UI reads it through `provider`.
class AppController extends ChangeNotifier {
  AppController({
    DatabaseService? database,
    CryptoService? crypto,
    SecureKeyStore? keyStore,
    BiometricService? biometrics,
    BackupService? backupService,
    Future<SharedPreferences> Function()? preferences,
  }) : _database = database ?? DatabaseService(),
       _crypto = crypto ?? CryptoService(),
       _keyStore = keyStore ?? SecureKeyStore(),
       _biometrics = biometrics ?? BiometricService(),
       _preferences = preferences ?? SharedPreferences.getInstance {
    _backup = backupService ?? BackupService(_crypto);
  }

  static const String _metaKey = 'vault_meta';
  static const String _settingsKey = 'keynest.settings.v1';
  static const String _verifierToken = 'keynest-vault-verifier-v1';
  static const MethodChannel _privacyChannel = MethodChannel('keynest/privacy');

  final DatabaseService _database;
  final CryptoService _crypto;
  final SecureKeyStore _keyStore;
  final BiometricService _biometrics;
  final Future<SharedPreferences> Function() _preferences;
  late final BackupService _backup;

  SharedPreferences? _prefs;
  _VaultMeta? _meta;
  Uint8List? _dek;
  DataRepository? _repo;
  Timer? _autoLockTimer;
  DateTime _lastActivity = DateTime.now();
  int _lockSuppressed = 0;

  AppPhase phase = AppPhase.booting;
  bool initializing = true;
  String? initError;
  String? dataWarning;
  String databasePath = '';
  bool biometricAvailable = false;
  bool privacyShield = false;
  AppSettings settings = const AppSettings();

  List<VaultItem> items = const [];
  List<IdentityAccount> accounts = const [];

  bool get isUnlocked => phase == AppPhase.unlocked;
  bool get hasRecoveryKey => _meta?.recovery != null;
  bool get canUseBiometrics => settings.biometricEnabled && biometricAvailable;
  bool get isBusyInExternalFlow => _lockSuppressed > 0;

  SecurityInsights get insights => SecurityInsights.compute(
    items: items,
    accounts: accounts,
    hasBackup: settings.lastBackupAt != null,
  );

  // -------------------------------------------------------------------------
  // Lifecycle
  // -------------------------------------------------------------------------

  Future<void> initialize() async {
    initializing = true;
    initError = null;
    notifyListeners();
    try {
      _prefs = await _preferences();
      final stored = _prefs!.getString(_settingsKey);
      if (stored != null) {
        try {
          settings = AppSettings.fromJson(
            Map<String, dynamic>.from(jsonDecode(stored) as Map),
          );
        } catch (_) {
          settings = const AppSettings();
        }
      }
      await _database.open();
      databasePath = _database.path;
      final metaRaw = await _database.getMeta(_metaKey);
      if (metaRaw != null) {
        _meta = _VaultMeta.fromJson(
          Map<String, dynamic>.from(jsonDecode(metaRaw) as Map),
        );
      } else {
        _meta = null;
      }
      biometricAvailable = await _biometrics.isAvailable();
      if (!biometricAvailable && settings.biometricEnabled) {
        settings = settings.copyWith(biometricEnabled: false);
        await _persistSettings();
      }
      await _syncPrivacyFlag();
      phase = _meta == null ? AppPhase.needsSetup : AppPhase.locked;
    } catch (error) {
      initError = 'Keynest could not open its local storage. $error';
      phase = AppPhase.booting;
    } finally {
      initializing = false;
      notifyListeners();
    }
  }

  Future<void> retryInitialize() async {
    initializing = true;
    initError = null;
    notifyListeners();
    await initialize();
  }

  Future<void> _persistSettings() async {
    final prefs = _prefs;
    if (prefs == null) return;
    await prefs.setString(_settingsKey, jsonEncode(settings.toJson()));
  }

  Future<void> _syncPrivacyFlag() async {
    if (kIsWeb) return;
    if (defaultTargetPlatform != TargetPlatform.android) return;
    try {
      await _privacyChannel.invokeMethod('setSecure', settings.privacySwitcher);
    } catch (_) {
      // Channel is unavailable in tests; ignore.
    }
  }

  void onLifecycle(AppLifecycleState state) {
    if (phase != AppPhase.unlocked) {
      if (state == AppLifecycleState.resumed && privacyShield) {
        privacyShield = false;
        notifyListeners();
      }
      return;
    }
    if (state == AppLifecycleState.resumed) {
      privacyShield = false;
      _lastActivity = DateTime.now();
      notifyListeners();
      return;
    }
    if (settings.privacySwitcher) {
      privacyShield = true;
    }
    final backgrounded =
        state == AppLifecycleState.paused || state == AppLifecycleState.hidden;
    if (backgrounded && settings.lockOnBackground && _lockSuppressed == 0) {
      lock();
    } else {
      notifyListeners();
    }
  }

  void dismissPrivacyShield() {
    if (privacyShield) {
      privacyShield = false;
      _lastActivity = DateTime.now();
      notifyListeners();
    }
  }

  void suppressLock() {
    _lockSuppressed++;
  }

  void releaseLock() {
    if (_lockSuppressed > 0) _lockSuppressed--;
    _lastActivity = DateTime.now();
  }

  void touch() {
    if (phase == AppPhase.unlocked) {
      _lastActivity = DateTime.now();
    }
  }

  void _startAutoLockTimer() {
    _autoLockTimer?.cancel();
    _autoLockTimer = Timer.periodic(const Duration(seconds: 10), (_) {
      if (phase != AppPhase.unlocked || _lockSuppressed > 0) return;
      final limit = Duration(minutes: settings.autoLockMinutes);
      if (DateTime.now().difference(_lastActivity) >= limit) {
        lock();
      }
    });
  }

  // -------------------------------------------------------------------------
  // Vault creation and unlock
  // -------------------------------------------------------------------------

  Future<String> createVault(String masterPassword) async {
    if (_databasePathSafe == false) {
      throw const KeynestException('Local storage is not available.');
    }
    final salt = SecureRandom.bytes(16);
    final kek = await _crypto.deriveKey(masterPassword, salt);
    final dek = SecureRandom.bytes(32);
    final master = await _crypto.wrapKey(
      dek,
      kek,
      params: _crypto.kdf,
      salt: salt,
    );
    final recoveryKey = generateRecoveryKey();
    final recovery = await _buildRecoveryWrap(dek, recoveryKey);
    final verifier = await _crypto.encryptJson({'token': _verifierToken}, dek);
    final meta = _VaultMeta(
      version: 1,
      createdAt: DateTime.now(),
      master: master,
      recovery: recovery,
      verifier: verifier,
    );
    await _database.setMeta(_metaKey, jsonEncode(meta.toJson()));
    _meta = meta;
    _dek = dek;
    notifyListeners();
    return recoveryKey;
  }

  /// Called after the user has saved the one-time recovery key shown during
  /// vault creation.
  Future<void> finishSetup() async {
    if (phase != AppPhase.needsSetup) return;
    await _enterUnlocked();
  }

  bool get _databasePathSafe => _database.isOpen;

  Future<WrappedKey> _buildRecoveryWrap(
    Uint8List dek,
    String recoveryKey,
  ) async {
    final salt = SecureRandom.bytes(16);
    final kek = await _crypto.deriveKey(
      normalizeRecoveryKey(recoveryKey),
      salt,
    );
    return _crypto.wrapKey(dek, kek, params: _crypto.kdf, salt: salt);
  }

  Future<bool> _verifyDek(_VaultMeta meta, Uint8List dek) async {
    try {
      final data = await _crypto.decryptJson(meta.verifier, dek);
      return data['token'] == _verifierToken;
    } catch (_) {
      return false;
    }
  }

  Future<void> unlock(String masterPassword) async {
    final meta = _meta;
    if (meta == null) {
      throw const KeynestException('No vault exists on this device yet.');
    }
    final dek = await _crypto.unwrapKey(meta.master, masterPassword);
    if (dek == null || dek.length != 32 || !await _verifyDek(meta, dek)) {
      throw const InvalidMasterPasswordException();
    }
    _dek = dek;
    await _enterUnlocked();
  }

  Future<bool> unlockWithBiometric() async {
    final meta = _meta;
    if (meta == null) return false;
    suppressLock();
    try {
      final ok = await _biometrics.authenticate('Unlock your Keynest vault');
      if (!ok) return false;
      final dek = await _keyStore.readDek();
      if (dek == null || dek.length != 32 || !await _verifyDek(meta, dek)) {
        await _keyStore.clear();
        return false;
      }
      _dek = dek;
      await _enterUnlocked();
      return true;
    } finally {
      releaseLock();
    }
  }

  Future<bool> enableBiometric() async {
    final dek = _dek;
    if (dek == null) return false;
    suppressLock();
    try {
      final ok = await _biometrics.authenticate(
        'Confirm your identity to enable quick unlock',
      );
      if (!ok) return false;
      await _keyStore.storeDek(dek);
      settings = settings.copyWith(biometricEnabled: true);
      await _persistSettings();
      notifyListeners();
      return true;
    } finally {
      releaseLock();
    }
  }

  Future<void> disableBiometric() async {
    await _keyStore.clear();
    settings = settings.copyWith(biometricEnabled: false);
    await _persistSettings();
    notifyListeners();
  }

  Future<void> _enterUnlocked() async {
    final dek = _dek;
    if (dek == null) return;
    _repo = DataRepository(database: _database, crypto: _crypto, dek: dek);
    await _loadData();
    phase = AppPhase.unlocked;
    _lastActivity = DateTime.now();
    _startAutoLockTimer();
    notifyListeners();
  }

  Future<void> _loadData() async {
    final repo = _repo;
    if (repo == null) return;
    items = await repo.listItems();
    accounts = await repo.listAccounts();
    dataWarning = repo.skippedRecords > 0
        ? '${repo.skippedRecords} record(s) could not be decrypted and were skipped.'
        : null;
  }

  Future<void> lock() async {
    if (phase != AppPhase.unlocked) return;
    _autoLockTimer?.cancel();
    _autoLockTimer = null;
    final dek = _dek;
    if (dek != null) {
      dek.fillRange(0, dek.length, 0);
    }
    _dek = null;
    _repo = null;
    items = const [];
    accounts = const [];
    dataWarning = null;
    privacyShield = false;
    phase = AppPhase.locked;
    _lastActivity = DateTime.now();
    notifyListeners();
  }

  // -------------------------------------------------------------------------
  // Master password and recovery
  // -------------------------------------------------------------------------

  Future<void> changeMasterPassword(
    String currentPassword,
    String newPassword,
  ) async {
    final meta = _meta;
    final dek = _dek;
    if (meta == null || dek == null) {
      throw const KeynestException('Unlock the vault first.');
    }
    final check = await _crypto.unwrapKey(meta.master, currentPassword);
    if (check == null || !listEquals(check, dek)) {
      throw const InvalidMasterPasswordException();
    }
    final salt = SecureRandom.bytes(16);
    final kek = await _crypto.deriveKey(newPassword, salt);
    final master = await _crypto.wrapKey(
      dek,
      kek,
      params: _crypto.kdf,
      salt: salt,
    );
    final updated = meta.copyWith(master: master);
    await _database.setMeta(_metaKey, jsonEncode(updated.toJson()));
    _meta = updated;
    notifyListeners();
  }

  Future<String> regenerateRecoveryKey(String currentPassword) async {
    final meta = _meta;
    final dek = _dek;
    if (meta == null || dek == null) {
      throw const KeynestException('Unlock the vault first.');
    }
    final check = await _crypto.unwrapKey(meta.master, currentPassword);
    if (check == null || !listEquals(check, dek)) {
      throw const InvalidMasterPasswordException();
    }
    final recoveryKey = generateRecoveryKey();
    final recovery = await _buildRecoveryWrap(dek, recoveryKey);
    final updated = meta.copyWith(recovery: recovery);
    await _database.setMeta(_metaKey, jsonEncode(updated.toJson()));
    _meta = updated;
    notifyListeners();
    return recoveryKey;
  }

  Future<void> resetWithRecovery(String recoveryKey, String newPassword) async {
    if (!isValidRecoveryKey(recoveryKey)) {
      throw const RecoveryKeyException(
        'Enter all 32 characters of your recovery key.',
      );
    }
    final meta = _meta;
    if (meta == null || meta.recovery == null) {
      throw const RecoveryKeyException(
        'This vault has no recovery key configured.',
      );
    }
    final dek = await _crypto.unwrapKey(
      meta.recovery!,
      normalizeRecoveryKey(recoveryKey),
    );
    if (dek == null || dek.length != 32 || !await _verifyDek(meta, dek)) {
      throw const RecoveryKeyException();
    }
    final salt = SecureRandom.bytes(16);
    final kek = await _crypto.deriveKey(newPassword, salt);
    final master = await _crypto.wrapKey(
      dek,
      kek,
      params: _crypto.kdf,
      salt: salt,
    );
    final updated = meta.copyWith(master: master);
    await _database.setMeta(_metaKey, jsonEncode(updated.toJson()));
    _meta = updated;
    _dek = dek;
    await _enterUnlocked();
  }

  // -------------------------------------------------------------------------
  // Vault items
  // -------------------------------------------------------------------------

  DataRepository _requireRepo() {
    final repo = _repo;
    if (repo == null) throw const KeynestException('Unlock the vault first.');
    return repo;
  }

  Future<void> saveItem(VaultItem item) async {
    final repo = _requireRepo();
    await repo.saveItem(item);
    final next = List<VaultItem>.from(items);
    final index = next.indexWhere((e) => e.id == item.id);
    if (index >= 0) {
      next[index] = item;
    } else {
      next.add(item);
    }
    items = next;
    touch();
    notifyListeners();
  }

  Future<void> deleteItem(String id) async {
    final repo = _requireRepo();
    await repo.deleteItem(id);
    items = items.where((e) => e.id != id).toList();
    touch();
    notifyListeners();
  }

  Future<void> toggleFavorite(String id) async {
    final index = items.indexWhere((e) => e.id == id);
    if (index < 0) return;
    final updated = items[index].copyWith(favorite: !items[index].favorite);
    await saveItem(updated);
  }

  Future<void> markAccessed(String id) async {
    final index = items.indexWhere((e) => e.id == id);
    if (index < 0) return;
    final updated = items[index].copyWith(lastAccessedAt: DateTime.now());
    final repo = _requireRepo();
    await repo.saveItem(updated);
    final next = List<VaultItem>.from(items);
    next[index] = updated;
    items = next;
    touch();
    notifyListeners();
  }

  // -------------------------------------------------------------------------
  // Identity accounts
  // -------------------------------------------------------------------------

  Future<void> saveAccount(IdentityAccount account) async {
    final repo = _requireRepo();
    await repo.saveAccount(account);
    final next = List<IdentityAccount>.from(accounts);
    final index = next.indexWhere((e) => e.id == account.id);
    if (index >= 0) {
      next[index] = account;
    } else {
      next.add(account);
    }
    accounts = next;
    touch();
    notifyListeners();
  }

  Future<void> deleteAccount(String id) async {
    final repo = _requireRepo();
    await repo.deleteAccount(id);
    accounts = accounts.where((e) => e.id != id).toList();
    touch();
    notifyListeners();
  }

  // -------------------------------------------------------------------------
  // Backup and restore
  // -------------------------------------------------------------------------

  Future<Uint8List> createBackup(String passphrase) async {
    return _backup.createBackup(
      items: items,
      accounts: accounts,
      passphrase: passphrase,
    );
  }

  /// Records the time of the last successfully saved backup file.
  Future<void> markBackupSaved() async {
    settings = settings.copyWith(lastBackupAt: DateTime.now());
    await _persistSettings();
    notifyListeners();
  }

  Future<BackupPayload> inspectBackup(Uint8List bytes, String passphrase) {
    return _backup.readBackup(bytes, passphrase);
  }

  Future<void> restoreBackup(BackupPayload payload) async {
    final repo = _requireRepo();
    await repo.replaceAll(items: payload.items, accounts: payload.accounts);
    await _loadData();
    touch();
    notifyListeners();
  }

  // -------------------------------------------------------------------------
  // Settings and tools
  // -------------------------------------------------------------------------

  Future<void> updateSettings(AppSettings next) async {
    final privacyChanged = next.privacySwitcher != settings.privacySwitcher;
    settings = next;
    await _persistSettings();
    if (privacyChanged) {
      await _syncPrivacyFlag();
    }
    notifyListeners();
  }

  Future<void> toggleToolFavorite(String id) async {
    final list = List<String>.from(settings.favoriteTools);
    if (!list.remove(id)) list.add(id);
    await updateSettings(settings.copyWith(favoriteTools: list));
  }

  Future<void> markToolUsed(String id) async {
    final list = <String>[id, ...settings.recentTools.where((e) => e != id)];
    if (list.length > 6) list.removeRange(6, list.length);
    await updateSettings(settings.copyWith(recentTools: list));
  }

  @override
  void dispose() {
    _autoLockTimer?.cancel();
    super.dispose();
  }
}
