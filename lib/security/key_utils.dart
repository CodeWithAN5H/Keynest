import 'dart:math';
import 'dart:typed_data';

import 'package:crypto/crypto.dart' as crypto;

/// Cryptographically secure random helpers used across Keynest.
class SecureRandom {
  SecureRandom._();

  static final Random _random = Random.secure();

  static Uint8List bytes(int length) {
    final out = Uint8List(length);
    for (var i = 0; i < length; i++) {
      out[i] = _random.nextInt(256);
    }
    return out;
  }

  /// Unbiased random integer in [0, max).
  static int intBelow(int max) {
    if (max <= 0) throw ArgumentError.value(max, 'max', 'must be positive');
    final limit = 256 - (256 % max);
    while (true) {
      final value = _random.nextInt(256);
      if (value < limit) return value % max;
    }
  }

  static String stringFrom(String alphabet, int length) {
    if (alphabet.isEmpty) throw ArgumentError('alphabet must not be empty');
    final buffer = StringBuffer();
    for (var i = 0; i < length; i++) {
      buffer.write(alphabet[intBelow(alphabet.length)]);
    }
    return buffer.toString();
  }
}

// ---------------------------------------------------------------------------
// Password generation
// ---------------------------------------------------------------------------

const String lowerAlphabet = 'abcdefghijklmnopqrstuvwxyz';
const String upperAlphabet = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ';
const String numberAlphabet = '0123456789';
const String symbolAlphabet = '!@#\$%^&*-_=+?';
const String ambiguousCharacters = 'Il1O0o';

class PasswordOptions {
  final int length;
  final bool lowercase;
  final bool uppercase;
  final bool numbers;
  final bool symbols;
  final bool excludeAmbiguous;

  const PasswordOptions({
    this.length = 18,
    this.lowercase = true,
    this.uppercase = true,
    this.numbers = true,
    this.symbols = true,
    this.excludeAmbiguous = false,
  });

  PasswordOptions copyWith({
    int? length,
    bool? lowercase,
    bool? uppercase,
    bool? numbers,
    bool? symbols,
    bool? excludeAmbiguous,
  }) {
    return PasswordOptions(
      length: length ?? this.length,
      lowercase: lowercase ?? this.lowercase,
      uppercase: uppercase ?? this.uppercase,
      numbers: numbers ?? this.numbers,
      symbols: symbols ?? this.symbols,
      excludeAmbiguous: excludeAmbiguous ?? this.excludeAmbiguous,
    );
  }

  String get summary {
    final parts = <String>[];
    if (lowercase) parts.add('lowercase');
    if (uppercase) parts.add('uppercase');
    if (numbers) parts.add('numbers');
    if (symbols) parts.add('symbols');
    if (parts.isEmpty) return '$length characters';
    final joined = parts.length == 1
        ? parts.first
        : '${parts.sublist(0, parts.length - 1).join(', ')} & ${parts.last}';
    return '$length characters • $joined';
  }
}

String _filterPool(String pool, bool excludeAmbiguous) {
  if (!excludeAmbiguous) return pool;
  return pool.split('').where((c) => !ambiguousCharacters.contains(c)).join();
}

/// Generates a random password. At least one character from every selected
/// class is included and the result is shuffled with a secure RNG.
String generatePassword([PasswordOptions options = const PasswordOptions()]) {
  final length = options.length.clamp(1, 256);
  final pools = <String>[];
  if (options.lowercase) {
    pools.add(_filterPool(lowerAlphabet, options.excludeAmbiguous));
  }
  if (options.uppercase) {
    pools.add(_filterPool(upperAlphabet, options.excludeAmbiguous));
  }
  if (options.numbers) {
    pools.add(_filterPool(numberAlphabet, options.excludeAmbiguous));
  }
  if (options.symbols) {
    pools.add(symbolAlphabet);
  }
  if (pools.isEmpty) {
    pools.add(_filterPool(lowerAlphabet, options.excludeAmbiguous));
  }

  final all = pools.join();
  final chars = <String>[];
  for (final pool in pools) {
    chars.add(SecureRandom.stringFrom(pool, 1));
  }
  while (chars.length < length) {
    chars.add(SecureRandom.stringFrom(all, 1));
  }
  // Fisher-Yates shuffle with a secure RNG.
  for (var i = chars.length - 1; i > 0; i--) {
    final j = SecureRandom.intBelow(i + 1);
    final tmp = chars[i];
    chars[i] = chars[j];
    chars[j] = tmp;
  }
  return chars.take(length).join();
}

// ---------------------------------------------------------------------------
// Password strength
// ---------------------------------------------------------------------------

enum StrengthLevel { empty, weak, moderate, strong, veryStrong }

class PasswordStrength {
  final int bits;
  final StrengthLevel level;

  const PasswordStrength(this.bits, this.level);

  static PasswordStrength estimate(String password) {
    if (password.isEmpty) {
      return const PasswordStrength(0, StrengthLevel.empty);
    }
    var pool = 0;
    if (RegExp(r'[a-z]').hasMatch(password)) pool += 26;
    if (RegExp(r'[A-Z]').hasMatch(password)) pool += 26;
    if (RegExp(r'[0-9]').hasMatch(password)) pool += 10;
    if (RegExp(r'[^a-zA-Z0-9]').hasMatch(password)) pool += 33;
    final unique = password.split('').toSet().length;
    var effectiveLength = password.length;
    if (unique <= 2 && password.length > 4) {
      effectiveLength = unique;
    }
    final bits = (effectiveLength * (log(max(pool, 1)) / ln2)).round();
    if (bits >= 80) return PasswordStrength(bits, StrengthLevel.veryStrong);
    if (bits >= 55) return PasswordStrength(bits, StrengthLevel.strong);
    if (bits >= 35) return PasswordStrength(bits, StrengthLevel.moderate);
    return PasswordStrength(bits, StrengthLevel.weak);
  }

  bool get isWeak =>
      level == StrengthLevel.weak || level == StrengthLevel.moderate;

  String get label => switch (level) {
    StrengthLevel.empty => 'Empty',
    StrengthLevel.weak => 'Weak',
    StrengthLevel.moderate => 'Moderate',
    StrengthLevel.strong => 'Strong',
    StrengthLevel.veryStrong => 'Very Strong',
  };

  double get fraction => switch (level) {
    StrengthLevel.empty => 0,
    StrengthLevel.weak => 0.25,
    StrengthLevel.moderate => 0.5,
    StrengthLevel.strong => 0.75,
    StrengthLevel.veryStrong => 1,
  };
}

/// Rough time-to-crack estimate for offline attacks at [guessesPerSecond].
String estimateCrackTime(int bits, {double guessesPerSecond = 1e10}) {
  if (bits <= 0) return 'instantly';
  final log10Seconds = bits * log(2) / ln10 - log(2 * guessesPerSecond) / ln10;
  if (log10Seconds < 0) return 'less than a second';
  if (log10Seconds < 2) {
    final s = pow(10, log10Seconds).toDouble();
    return '${s.round()} seconds';
  }
  if (log10Seconds < 4.5) {
    final m = pow(10, log10Seconds).toDouble() / 60;
    return '${m.round()} minutes';
  }
  if (log10Seconds < 6.5) {
    final h = pow(10, log10Seconds).toDouble() / 3600;
    return '${h.round()} hours';
  }
  final log10Days = log10Seconds - log(86400) / ln10;
  if (log10Days < 2) return '${pow(10, log10Days).round()} days';
  if (log10Days < 3.3) return '${(pow(10, log10Days) / 30.44).round()} months';
  final log10Years = log10Days - log(365.25) / ln10;
  if (log10Years < 3) return '${pow(10, log10Years).round()} years';
  if (log10Years < 6) {
    return '${(pow(10, log10Years) / 1000).toStringAsFixed(1)} thousand years';
  }
  if (log10Years < 9) {
    return '${(pow(10, log10Years) / 1e6).toStringAsFixed(1)} million years';
  }
  if (log10Years < 12) {
    return '${(pow(10, log10Years) / 1e9).toStringAsFixed(1)} billion years';
  }
  return 'practically infeasible';
}

// ---------------------------------------------------------------------------
// Recovery key
// ---------------------------------------------------------------------------

/// 32 character alphabet without ambiguous characters (0, O, 1, I).
const String recoveryAlphabet = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';

/// Generates a recovery key of 8 groups of 4 characters (160 bits of entropy).
String generateRecoveryKey() {
  final raw = SecureRandom.stringFrom(recoveryAlphabet, 32);
  final groups = <String>[];
  for (var i = 0; i < 32; i += 4) {
    groups.add(raw.substring(i, i + 4));
  }
  return groups.join('-');
}

String normalizeRecoveryKey(String input) =>
    input.toUpperCase().replaceAll(RegExp(r'[^A-Z0-9]'), '');

bool isValidRecoveryKey(String input) {
  final normalized = normalizeRecoveryKey(input);
  if (normalized.length != 32) return false;
  for (final ch in normalized.split('')) {
    if (!recoveryAlphabet.contains(ch)) return false;
  }
  return true;
}

String formatRecoveryKey(String input) {
  final normalized = normalizeRecoveryKey(input);
  final groups = <String>[];
  for (var i = 0; i < normalized.length; i += 4) {
    final end = min(i + 4, normalized.length);
    groups.add(normalized.substring(i, end));
  }
  return groups.join('-');
}

// ---------------------------------------------------------------------------
// TOTP (RFC 6238) and Base32 (RFC 4648)
// ---------------------------------------------------------------------------

const String _base32Alphabet = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ234567';

Uint8List base32Decode(String input) {
  final cleaned = input.toUpperCase().replaceAll(RegExp(r'[^A-Z2-7]'), '');
  if (cleaned.isEmpty) {
    throw const FormatException('Empty Base32 secret');
  }
  final out = <int>[];
  var buffer = 0;
  var bitsLeft = 0;
  for (final ch in cleaned.split('')) {
    final value = _base32Alphabet.indexOf(ch);
    if (value < 0) throw const FormatException('Invalid Base32 character');
    buffer = (buffer << 5) | value;
    bitsLeft += 5;
    if (bitsLeft >= 8) {
      bitsLeft -= 8;
      out.add((buffer >> bitsLeft) & 0xFF);
    }
  }
  return Uint8List.fromList(out);
}

String base32Encode(List<int> data) {
  final buffer = StringBuffer();
  var value = 0;
  var bits = 0;
  for (final byte in data) {
    value = (value << 8) | byte;
    bits += 8;
    while (bits >= 5) {
      bits -= 5;
      buffer.write(_base32Alphabet[(value >> bits) & 0x1F]);
    }
  }
  if (bits > 0) {
    buffer.write(_base32Alphabet[(value << (5 - bits)) & 0x1F]);
  }
  return buffer.toString();
}

/// Generates a 6-digit TOTP code from a Base32 secret (HMAC-SHA1).
String generateTotp(
  String base32Secret, {
  DateTime? time,
  int interval = 30,
  int digits = 6,
}) {
  final key = base32Decode(base32Secret);
  if (key.isEmpty) throw const FormatException('TOTP secret is empty');
  final secondsSinceEpoch =
      (time ?? DateTime.now()).toUtc().millisecondsSinceEpoch ~/ 1000;
  var counter = secondsSinceEpoch ~/ interval;
  final message = <int>[];
  for (var i = 0; i < 8; i++) {
    message.insert(0, counter & 0xFF);
    counter >>= 8;
  }
  final hmac = crypto.Hmac(crypto.sha1, key).convert(message).bytes;
  final offset = hmac.last & 0x0F;
  final binary =
      ((hmac[offset] & 0x7F) << 24) |
      ((hmac[offset + 1] & 0xFF) << 16) |
      ((hmac[offset + 2] & 0xFF) << 8) |
      (hmac[offset + 3] & 0xFF);
  final code = binary % pow(10, digits).toInt();
  return code.toString().padLeft(digits, '0');
}

int totpRemainingSeconds({DateTime? time, int interval = 30}) {
  final secondsSinceEpoch =
      (time ?? DateTime.now()).toUtc().millisecondsSinceEpoch ~/ 1000;
  return interval - (secondsSinceEpoch % interval);
}
