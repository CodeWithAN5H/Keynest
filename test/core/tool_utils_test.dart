import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:keynest/core/utils/tool_utils.dart';

void main() {
  group('JSON', () {
    test('formats valid JSON', () {
      final formatted = formatJson('{"a":1,"b":[1,2]}');
      expect(formatted, contains('\n  "a": 1'));
      expect(jsonDecode(formatted), {
        'a': 1,
        'b': [1, 2],
      });
    });

    test('minifies JSON', () {
      expect(minifyJson('{ "a" : 1 }'), '{"a":1}');
    });

    test('throws on invalid JSON', () {
      expect(() => formatJson('{invalid}'), throwsFormatException);
    });
  });

  group('Base64', () {
    test('round trips unicode text', () {
      const text = 'Keynest — secure home 🔐';
      final encoded = encodeBase64(text);
      expect(decodeBase64(encoded), text);
    });

    test('decodes without padding', () {
      expect(decodeBase64('S2V5bmVzdA'), 'Keynest');
    });

    test('throws on invalid Base64', () {
      expect(() => decodeBase64('***not base64***'), throwsFormatException);
    });
  });

  group('URL codec', () {
    test('encodes and decodes components', () {
      const text = 'a b&c=d?e/f';
      final encoded = encodeUrlComponent(text);
      expect(encoded, contains('%20'));
      expect(decodeUrlComponent(encoded), text);
    });

    test('throws on invalid percent encoding', () {
      expect(() => decodeUrlComponent('%ZZ'), throwsA(isA<ArgumentError>()));
    });
  });

  group('JWT', () {
    String b64(Map<String, dynamic> value) =>
        base64Url.encode(utf8.encode(jsonEncode(value))).replaceAll('=', '');

    test('decodes header and payload', () {
      final token =
          '${b64({'alg': 'HS256', 'typ': 'JWT'})}.${b64({'sub': '123', 'name': 'Alex', 'exp': 4102444800})}.signaturepart';
      final parts = decodeJwt(token);
      expect(parts.header['alg'], 'HS256');
      expect(parts.payload['sub'], '123');
      expect(parts.signature, 'signaturepart');
      final expiry = jwtExpiryStatus(
        parts.payload,
        now: DateTime.utc(2026, 1, 1),
      );
      expect(expiry, startsWith('Valid for'));
    });

    test('reports expired tokens', () {
      final token = '${b64({'alg': 'none'})}.${b64({'exp': 1000000000})}.sig';
      final parts = decodeJwt(token);
      final expiry = jwtExpiryStatus(
        parts.payload,
        now: DateTime.utc(2026, 1, 1),
      );
      expect(expiry, startsWith('Expired'));
    });

    test('rejects malformed tokens', () {
      expect(() => decodeJwt('onlyonepart'), throwsFormatException);
      expect(() => decodeJwt('a.b'), throwsFormatException);
      expect(() => decodeJwt('a.b.c'), throwsFormatException);
    });
  });

  group('text diff', () {
    test('detects added and removed lines', () {
      final diff = diffLines(
        'alpha\nbeta\ngamma',
        'alpha\nbeta changed\ngamma\ndelta',
      );
      expect(
        diff.where((l) => l.kind == DiffKind.added).map((l) => l.text),
        containsAll(['beta changed', 'delta']),
      );
      expect(
        diff.where((l) => l.kind == DiffKind.removed).map((l) => l.text),
        contains('beta'),
      );
      expect(
        diff.where((l) => l.kind == DiffKind.same).map((l) => l.text),
        containsAll(['alpha', 'gamma']),
      );
    });

    test('identical texts produce only unchanged lines', () {
      final diff = diffLines('a\nb', 'a\nb');
      expect(diff.every((l) => l.kind == DiffKind.same), isTrue);
    });

    test('handles empty inputs', () {
      expect(diffLines('', ''), isEmpty);
      expect(diffLines('', 'a').single.kind, DiffKind.added);
      expect(diffLines('a', '').single.kind, DiffKind.removed);
    });
  });

  group('URL tracking stripper', () {
    test('removes utm and click identifiers, keeps other parameters', () {
      final result = stripTrackingParams(
        'https://example.com/page?id=42&utm_source=news&utm_medium=email&fbclid=abc#section',
      );
      expect(result.changed, isTrue);
      expect(result.url, 'https://example.com/page?id=42#section');
      expect(
        result.removed,
        containsAll(['utm_source', 'utm_medium', 'fbclid']),
      );
    });

    test('leaves clean URLs unchanged', () {
      final result = stripTrackingParams('https://example.com/page?id=42');
      expect(result.changed, isFalse);
      expect(result.url, 'https://example.com/page?id=42');
    });

    test('removes the query separator when all parameters are tracking', () {
      final result = stripTrackingParams(
        'https://example.com/page?utm_source=x&gclid=y',
      );
      expect(result.url, 'https://example.com/page');
    });

    test('rejects invalid URLs', () {
      expect(() => stripTrackingParams('not a url'), throwsFormatException);
      expect(
        () => stripTrackingParams('example.com/page'),
        throwsFormatException,
      );
    });
  });

  group('text statistics', () {
    test('counts characters, words, sentences, lines and paragraphs', () {
      const input = 'Hello world. This is Keynest!\n\nSecond paragraph here.';
      final stats = countText(input);
      expect(stats.characters, input.runes.length);
      expect(stats.words, 8);
      expect(stats.sentences, 3);
      expect(stats.lines, 3);
      expect(stats.paragraphs, 2);
      expect(stats.charactersNoSpaces, lessThan(stats.characters));
    });

    test('empty input returns zeros', () {
      final stats = countText('');
      expect(stats.characters, 0);
      expect(stats.words, 0);
      expect(stats.lines, 0);
      expect(stats.readingMinutes, 0);
    });
  });

  group('case conversion', () {
    test('upper and lower', () {
      expect(toUpperCaseText('Keynest app'), 'KEYNEST APP');
      expect(toLowerCaseText('Keynest APP'), 'keynest app');
    });

    test('title and sentence case', () {
      expect(
        toTitleCaseText('secure home for your digital life'),
        'Secure Home For Your Digital Life',
      );
      expect(
        toSentenceCaseText('hello WORLD. this is keynest!'),
        'Hello world. This is keynest!',
      );
    });

    test('camel, snake and kebab case', () {
      expect(toCamelCaseText('Keynest secure vault'), 'keynestSecureVault');
      expect(toSnakeCaseText('Keynest secure-vault'), 'keynest_secure_vault');
      expect(toKebabCaseText('KeynestSecureVault'), 'keynest-secure-vault');
    });
  });

  group('line tools', () {
    test('removes duplicate lines preserving order', () {
      final result = removeDuplicateLines('b\na\nb\nc\na');
      expect(result.output, 'b\na\nc');
      expect(result.removed, 2);
    });

    test('ignore case and empty lines options', () {
      final result = removeDuplicateLines(
        'Apple\napple\n\n',
        ignoreCase: true,
        removeEmpty: true,
      );
      expect(result.output, 'Apple');
      expect(result.removed, 3);
    });

    test('sorts alphabetically and reverses', () {
      expect(
        sortLines('banana\napple\nCherry', LineSortMode.alphabetical),
        'apple\nbanana\nCherry',
      );
      expect(
        sortLines('banana\napple\nCherry', LineSortMode.alphabeticalReverse),
        'Cherry\nbanana\napple',
      );
    });

    test('sorts by length and numerically', () {
      expect(
        sortLines('ccc\na\nbb', LineSortMode.lengthAscending),
        'a\nbb\nccc',
      );
      expect(sortLines('10\n2\n1', LineSortMode.numeric), '1\n2\n10');
    });
  });

  group('Wi-Fi QR string', () {
    test('builds a WPA network string', () {
      expect(
        buildWifiQrString(ssid: 'Home', password: 'secret123', security: 'WPA'),
        'WIFI:T:WPA;S:Home;P:secret123;;',
      );
    });

    test('builds an open network string without a password', () {
      expect(
        buildWifiQrString(ssid: 'Cafe', password: 'ignored', security: 'None'),
        'WIFI:T:nopass;S:Cafe;;',
      );
    });

    test('escapes special characters and marks hidden networks', () {
      expect(
        buildWifiQrString(
          ssid: 'My;Net',
          password: 'p:a"s\\s',
          security: 'WPA',
          hidden: true,
        ),
        r'WIFI:T:WPA;S:My\;Net;P:p\:a\"s\\s;H:true;;',
      );
    });
  });

  group('random data', () {
    test('hex and base64 have expected lengths', () {
      expect(randomHex(16).length, 32);
      expect(RegExp(r'^[0-9a-f]+$').hasMatch(randomHex(16)), isTrue);
      expect(base64Decode(randomBase64(24)).length, 24);
    });

    test('digits only and requested length', () {
      final digits = randomIntegerString(32);
      expect(digits.length, 32);
      expect(RegExp(r'^[0-9]+$').hasMatch(digits), isTrue);
    });

    test('passphrase has requested word count', () {
      final passphrase = generatePassphrase(5);
      expect(passphrase.split('-').length, 5);
      for (final word in passphrase.split('-')) {
        expect(passphraseWords, contains(word));
      }
    });
  });

  group('hashing', () {
    test('SHA-256 of empty input matches the known value', () {
      expect(
        sha256Hex(Uint8List(0)),
        'e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855',
      );
    });
  });
}
