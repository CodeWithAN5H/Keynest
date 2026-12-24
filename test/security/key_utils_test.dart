import 'package:flutter_test/flutter_test.dart';
import 'package:keynest/security/key_utils.dart';

void main() {
  group('password generation', () {
    test('generates passwords with requested length and classes', () {
      const options = PasswordOptions(
        length: 24,
        lowercase: true,
        uppercase: true,
        numbers: true,
        symbols: true,
      );
      final password = generatePassword(options);
      expect(password.length, 24);
      expect(RegExp(r'[a-z]').hasMatch(password), isTrue);
      expect(RegExp(r'[A-Z]').hasMatch(password), isTrue);
      expect(RegExp(r'[0-9]').hasMatch(password), isTrue);
      expect(RegExp(r'[^a-zA-Z0-9]').hasMatch(password), isTrue);
    });

    test('excludes ambiguous characters when asked', () {
      const options = PasswordOptions(
        length: 64,
        lowercase: true,
        uppercase: true,
        numbers: true,
        symbols: false,
        excludeAmbiguous: true,
      );
      for (var i = 0; i < 20; i++) {
        final password = generatePassword(options);
        for (final ambiguous in ambiguousCharacters.split('')) {
          expect(
            password.contains(ambiguous),
            isFalse,
            reason: 'found $ambiguous in $password',
          );
        }
      }
    });

    test('never generates empty passwords even with all classes off', () {
      const options = PasswordOptions(
        length: 12,
        lowercase: false,
        uppercase: false,
        numbers: false,
        symbols: false,
      );
      final password = generatePassword(options);
      expect(password.length, 12);
      expect(RegExp(r'^[a-z]+$').hasMatch(password), isTrue);
    });

    test('generates different passwords each time', () {
      final a = generatePassword();
      final b = generatePassword();
      expect(a == b, isFalse);
    });
  });

  group('password strength', () {
    test('empty password is empty', () {
      final strength = PasswordStrength.estimate('');
      expect(strength.level, StrengthLevel.empty);
      expect(strength.bits, 0);
    });

    test('short simple password is weak', () {
      final strength = PasswordStrength.estimate('abc123');
      expect(strength.isWeak, isTrue);
      expect(strength.label, 'Weak');
    });

    test('long mixed password is very strong', () {
      final strength = PasswordStrength.estimate('gD9!kM2@xP7#qL4\$vB8&');
      expect(strength.level, StrengthLevel.veryStrong);
      expect(strength.bits, greaterThanOrEqualTo(80));
    });

    test('repeated characters are penalised', () {
      final strength = PasswordStrength.estimate('aaaaaaaaaaaaaaaaaaaa');
      expect(strength.isWeak, isTrue);
    });

    test('crack time produces readable estimates', () {
      expect(estimateCrackTime(0), 'instantly');
      expect(estimateCrackTime(30), isNot(contains('null')));
      expect(estimateCrackTime(120), 'practically infeasible');
    });
  });

  group('recovery key', () {
    test('generates valid formatted keys', () {
      final key = generateRecoveryKey();
      expect(isValidRecoveryKey(key), isTrue);
      expect(key.split('-').length, 8);
      expect(key.replaceAll('-', '').length, 32);
    });

    test('normalises separators and case', () {
      final key = generateRecoveryKey();
      final messy = ' ${key.toLowerCase().replaceAll('-', ' ')} ';
      expect(normalizeRecoveryKey(messy), normalizeRecoveryKey(key));
      expect(isValidRecoveryKey(messy), isTrue);
    });

    test('rejects invalid keys', () {
      expect(isValidRecoveryKey(''), isFalse);
      expect(isValidRecoveryKey('ABCD-EFGH'), isFalse);
      expect(
        isValidRecoveryKey('OOOO-OOOO-OOOO-OOOO-OOOO-OOOO-OOOO-OOOO'),
        isFalse,
      );
    });

    test('formatRecoveryKey groups characters', () {
      final key = generateRecoveryKey();
      final raw = normalizeRecoveryKey(key);
      expect(formatRecoveryKey(raw), key);
    });
  });

  group('TOTP', () {
    const rfcSecret =
        'GEZDGNBVGY3TQOJQGEZDGNBVGY3TQOJQ'; // "12345678901234567890"

    test('base32 round trip', () {
      final bytes = base32Decode('JBSWY3DPEHPK3PXP');
      expect(String.fromCharCodes(bytes.take(6)), 'Hello!');
      expect(base32Encode(bytes), 'JBSWY3DPEHPK3PXP');
    });

    test('matches RFC 6238 test vectors (6 digits)', () {
      String at(int seconds) => generateTotp(
        rfcSecret,
        time: DateTime.fromMillisecondsSinceEpoch(seconds * 1000, isUtc: true),
      );
      expect(at(59), '287082');
      expect(at(1111111109), '081804');
      expect(at(1111111111), '050471');
      expect(at(1234567890), '005924');
      expect(at(2000000000), '279037');
      expect(at(20000000000), '353130');
    });

    test('reports remaining seconds in the interval', () {
      final at59 = DateTime.fromMillisecondsSinceEpoch(59000, isUtc: true);
      expect(totpRemainingSeconds(time: at59), 1);
      final at30 = DateTime.fromMillisecondsSinceEpoch(30000, isUtc: true);
      expect(totpRemainingSeconds(time: at30), 30);
    });

    test('rejects empty or non-Base32 secrets', () {
      expect(() => generateTotp(''), throwsFormatException);
      expect(() => generateTotp('!!!---!!!'), throwsFormatException);
    });

    test('accepts lowercase secrets and ignores spaces', () {
      final spaced = generateTotp(
        'gezd gnbv gy3t qojq gezd gnbv gy3t qojq',
        time: DateTime.fromMillisecondsSinceEpoch(59000, isUtc: true),
      );
      expect(spaced, '287082');
    });
  });
}
