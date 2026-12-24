import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:crypto/crypto.dart' as crypto;

import '../../security/key_utils.dart';

// ---------------------------------------------------------------------------
// JSON
// ---------------------------------------------------------------------------

String formatJson(String input, {int spaces = 2}) {
  final decoded = jsonDecode(input);
  return JsonEncoder.withIndent(' ' * spaces).convert(decoded);
}

String minifyJson(String input) => jsonEncode(jsonDecode(input));

// ---------------------------------------------------------------------------
// Base64 / URL
// ---------------------------------------------------------------------------

String encodeBase64(String input) => base64Encode(utf8.encode(input));

String decodeBase64(String input) {
  final normalized = input.trim().replaceAll(RegExp(r'\s+'), '');
  if (normalized.isEmpty) return '';
  return utf8.decode(base64Decode(base64.normalize(normalized)));
}

String encodeUrlComponent(String input) => Uri.encodeComponent(input);

String decodeUrlComponent(String input) => Uri.decodeComponent(input);

// ---------------------------------------------------------------------------
// JWT
// ---------------------------------------------------------------------------

class JwtParts {
  final Map<String, dynamic> header;
  final Map<String, dynamic> payload;
  final String signature;

  const JwtParts({
    required this.header,
    required this.payload,
    required this.signature,
  });
}

JwtParts decodeJwt(String token) {
  final parts = token.trim().split('.');
  if (parts.length != 3) {
    throw const FormatException('A JWT must have 3 dot-separated parts.');
  }
  Map<String, dynamic> decodeSection(String section) {
    if (section.isEmpty) {
      throw const FormatException('JWT section is empty.');
    }
    final padded = section.padRight(
      section.length + (4 - section.length % 4) % 4,
      '=',
    );
    final bytes = base64Url.decode(padded);
    final decoded = jsonDecode(utf8.decode(bytes));
    if (decoded is! Map) {
      throw const FormatException('JWT section is not a JSON object.');
    }
    return Map<String, dynamic>.from(decoded);
  }

  return JwtParts(
    header: decodeSection(parts[0]),
    payload: decodeSection(parts[1]),
    signature: parts[2],
  );
}

/// Returns a human readable note about the `exp` claim, or null if absent.
String? jwtExpiryStatus(Map<String, dynamic> payload, {DateTime? now}) {
  final exp = payload['exp'];
  if (exp is! num) return null;
  final expiry = DateTime.fromMillisecondsSinceEpoch((exp * 1000).toInt());
  final current = now ?? DateTime.now();
  final diff = expiry.difference(current);
  if (diff.isNegative) {
    return 'Expired ${_shortDuration(diff.abs())} ago';
  }
  return 'Valid for ${_shortDuration(diff)}';
}

String _shortDuration(Duration d) {
  if (d.inDays >= 1) return '${d.inDays}d ${d.inHours % 24}h';
  if (d.inHours >= 1) return '${d.inHours}h ${d.inMinutes % 60}m';
  if (d.inMinutes >= 1) return '${d.inMinutes}m ${d.inSeconds % 60}s';
  return '${d.inSeconds}s';
}

// ---------------------------------------------------------------------------
// Text diff
// ---------------------------------------------------------------------------

enum DiffKind { same, added, removed }

class DiffLine {
  final DiffKind kind;
  final String text;

  const DiffLine(this.kind, this.text);
}

List<DiffLine> diffLines(String original, String changed) {
  final a = original.isEmpty ? <String>[] : original.split('\n');
  final b = changed.isEmpty ? <String>[] : changed.split('\n');
  final n = a.length;
  final m = b.length;
  if (n * m > 4000000) {
    return [
      for (final line in a) DiffLine(DiffKind.removed, line),
      for (final line in b) DiffLine(DiffKind.added, line),
    ];
  }
  final dp = List.generate(n + 1, (_) => List<int>.filled(m + 1, 0));
  for (var i = n - 1; i >= 0; i--) {
    for (var j = m - 1; j >= 0; j--) {
      dp[i][j] = a[i] == b[j]
          ? dp[i + 1][j + 1] + 1
          : math.max(dp[i + 1][j], dp[i][j + 1]);
    }
  }
  final out = <DiffLine>[];
  var i = 0;
  var j = 0;
  while (i < n && j < m) {
    if (a[i] == b[j]) {
      out.add(DiffLine(DiffKind.same, a[i]));
      i++;
      j++;
    } else if (dp[i + 1][j] >= dp[i][j + 1]) {
      out.add(DiffLine(DiffKind.removed, a[i]));
      i++;
    } else {
      out.add(DiffLine(DiffKind.added, b[j]));
      j++;
    }
  }
  while (i < n) {
    out.add(DiffLine(DiffKind.removed, a[i]));
    i++;
  }
  while (j < m) {
    out.add(DiffLine(DiffKind.added, b[j]));
    j++;
  }
  return out;
}

// ---------------------------------------------------------------------------
// URL tracking stripper
// ---------------------------------------------------------------------------

const Set<String> trackingParams = {
  'fbclid',
  'gclid',
  'dclid',
  'gbraid',
  'wbraid',
  'msclkid',
  'twclid',
  'igshid',
  'yclid',
  'mc_cid',
  'mc_eid',
  '_hsenc',
  '_hsmi',
  'mkt_tok',
  'vero_id',
  'oly_enc_id',
  'oly_anon_id',
  'ref',
  'ref_src',
  'ref_url',
  'si',
  's_cid',
  'spm',
};

bool isTrackingParam(String key) {
  final lower = key.toLowerCase();
  return lower.startsWith('utm_') || trackingParams.contains(lower);
}

class StripResult {
  final String url;
  final List<String> removed;
  final bool changed;

  const StripResult({
    required this.url,
    required this.removed,
    required this.changed,
  });
}

StripResult stripTrackingParams(String input) {
  final trimmed = input.trim();
  final uri = Uri.tryParse(trimmed);
  if (uri == null || !uri.hasScheme || uri.host.isEmpty) {
    throw const FormatException(
      'Enter a full URL starting with http:// or https://',
    );
  }
  final rawQuery = uri.query;
  if (rawQuery.isEmpty) {
    return StripResult(url: trimmed, removed: const [], changed: false);
  }
  final kept = <String>[];
  final removed = <String>[];
  for (final pair in rawQuery.split('&')) {
    if (pair.isEmpty) continue;
    final rawKey = pair.split('=').first;
    String key;
    try {
      key = Uri.decodeQueryComponent(rawKey);
    } catch (_) {
      key = rawKey;
    }
    if (isTrackingParam(key)) {
      removed.add(key);
    } else {
      kept.add(pair);
    }
  }
  if (removed.isEmpty) {
    return StripResult(url: trimmed, removed: const [], changed: false);
  }
  var result = uri.replace(query: kept.join('&')).toString();
  if (kept.isEmpty && result.endsWith('?')) {
    result = result.substring(0, result.length - 1);
  }
  if (kept.isEmpty) {
    result = result.replaceFirst(RegExp(r'\?(?=#|$)'), '');
  }
  return StripResult(url: result, removed: removed, changed: true);
}

// ---------------------------------------------------------------------------
// Text tools
// ---------------------------------------------------------------------------

class TextStats {
  final int characters;
  final int charactersNoSpaces;
  final int words;
  final int sentences;
  final int lines;
  final int paragraphs;

  const TextStats({
    required this.characters,
    required this.charactersNoSpaces,
    required this.words,
    required this.sentences,
    required this.lines,
    required this.paragraphs,
  });

  int get readingMinutes => words == 0 ? 0 : (words / 200).ceil();
}

TextStats countText(String input) {
  if (input.isEmpty) {
    return const TextStats(
      characters: 0,
      charactersNoSpaces: 0,
      words: 0,
      sentences: 0,
      lines: 0,
      paragraphs: 0,
    );
  }
  final words = RegExp(r'\S+').allMatches(input).length;
  final sentences = input
      .split(RegExp(r'[.!?]+(?:\s+|$)'))
      .where((s) => s.trim().isNotEmpty)
      .length;
  final lines = input.split('\n').length;
  final paragraphs = input
      .trim()
      .split(RegExp(r'\n\s*\n'))
      .where((p) => p.trim().isNotEmpty)
      .length;
  return TextStats(
    characters: input.runes.length,
    charactersNoSpaces: input.replaceAll(RegExp(r'\s'), '').runes.length,
    words: words,
    sentences: sentences,
    lines: lines,
    paragraphs: paragraphs,
  );
}

List<String> splitWords(String input) {
  final normalized = input
      .replaceAllMapped(RegExp(r'([a-z0-9])([A-Z])'), (m) => '${m[1]} ${m[2]}')
      .replaceAllMapped(
        RegExp(r'([A-Z]+)([A-Z][a-z])'),
        (m) => '${m[1]} ${m[2]}',
      );
  return normalized
      .split(RegExp(r'[^A-Za-z0-9]+'))
      .where((w) => w.isNotEmpty)
      .toList();
}

String toUpperCaseText(String input) => input.toUpperCase();

String toLowerCaseText(String input) => input.toLowerCase();

String toTitleCaseText(String input) =>
    splitWords(input)
        .map((w) => w[0].toUpperCase() + w.substring(1).toLowerCase())
        .join(' ');

String toSentenceCaseText(String input) {
  final lower = input.trim().toLowerCase();
  if (lower.isEmpty) return lower;
  return lower.replaceAllMapped(
    RegExp(r'(^|[.!?]\s+|\n\s*)([a-z])'),
    (m) => '${m[1]}${m[2]!.toUpperCase()}',
  );
}

String toCamelCaseText(String input) {
  final words = splitWords(input).map((w) => w.toLowerCase()).toList();
  if (words.isEmpty) return '';
  return words.first +
      words.skip(1).map((w) => w[0].toUpperCase() + w.substring(1)).join();
}

String toSnakeCaseText(String input) =>
    splitWords(input).map((w) => w.toLowerCase()).join('_');

String toKebabCaseText(String input) =>
    splitWords(input).map((w) => w.toLowerCase()).join('-');

class DedupeResult {
  final String output;
  final int removed;

  const DedupeResult({required this.output, required this.removed});
}

DedupeResult removeDuplicateLines(
  String input, {
  bool ignoreCase = false,
  bool trimLines = true,
  bool removeEmpty = false,
}) {
  final seen = <String>{};
  final out = <String>[];
  var removed = 0;
  for (final raw in input.split('\n')) {
    final line = trimLines ? raw.trim() : raw;
    final key = ignoreCase ? line.toLowerCase() : line;
    if (line.isEmpty && removeEmpty) {
      removed++;
      continue;
    }
    if (seen.add(key)) {
      out.add(line);
    } else {
      removed++;
    }
  }
  return DedupeResult(output: out.join('\n'), removed: removed);
}

enum LineSortMode {
  alphabetical,
  alphabeticalReverse,
  lengthAscending,
  lengthDescending,
  numeric,
}

String sortLines(
  String input,
  LineSortMode mode, {
  bool ignoreCase = true,
  bool removeEmpty = false,
}) {
  var lines = input.split('\n').toList();
  if (removeEmpty) {
    lines = lines.where((l) => l.trim().isNotEmpty).toList();
  }
  int compare(String a, String b) {
    final ka = ignoreCase ? a.toLowerCase() : a;
    final kb = ignoreCase ? b.toLowerCase() : b;
    switch (mode) {
      case LineSortMode.alphabetical:
        return ka.compareTo(kb);
      case LineSortMode.alphabeticalReverse:
        return kb.compareTo(ka);
      case LineSortMode.lengthAscending:
        return a.length.compareTo(b.length);
      case LineSortMode.lengthDescending:
        return b.length.compareTo(a.length);
      case LineSortMode.numeric:
        final na = num.tryParse(a.trim());
        final nb = num.tryParse(b.trim());
        if (na != null && nb != null) return na.compareTo(nb);
        if (na != null) return -1;
        if (nb != null) return 1;
        return ka.compareTo(kb);
    }
  }

  lines.sort(compare);
  return lines.join('\n');
}

// ---------------------------------------------------------------------------
// Wi-Fi QR
// ---------------------------------------------------------------------------

String escapeWifiField(String value) {
  return value.replaceAllMapped(RegExp(r'([\\;,:"])'), (m) => '\\${m[1]}');
}

String buildWifiQrString({
  required String ssid,
  required String password,
  required String security,
  bool hidden = false,
}) {
  final type = security == 'None' || security.isEmpty ? 'nopass' : security;
  final buffer = StringBuffer('WIFI:T:$type;');
  buffer.write('S:${escapeWifiField(ssid)};');
  if (type != 'nopass') {
    buffer.write('P:${escapeWifiField(password)};');
  }
  if (hidden) {
    buffer.write('H:true;');
  }
  buffer.write(';');
  return buffer.toString();
}

// ---------------------------------------------------------------------------
// Random data
// ---------------------------------------------------------------------------

String randomHex(int bytes) =>
    SecureRandom.bytes(bytes)
        .map((b) => b.toRadixString(16).padLeft(2, '0'))
        .join();

String randomBase64(int bytes) => base64Encode(SecureRandom.bytes(bytes));

String randomDigits(int length) {
  final digits = '0123456789';
  return SecureRandom.stringFrom(digits, length);
}

String randomIntegerString(int length) {
  final buffer = StringBuffer();
  for (var i = 0; i < length; i++) {
    buffer.write(SecureRandom.intBelow(10));
  }
  return buffer.toString();
}

const List<String> passphraseWords = [
  'amber',
  'anchor',
  'apple',
  'arrow',
  'atlas',
  'bamboo',
  'beacon',
  'berry',
  'bison',
  'blossom',
  'bolt',
  'breeze',
  'bronze',
  'cabin',
  'cactus',
  'canyon',
  'cedar',
  'cinder',
  'cobalt',
  'comet',
  'coral',
  'crane',
  'crystal',
  'dawn',
  'delta',
  'dune',
  'ember',
  'falcon',
  'fern',
  'flint',
  'forest',
  'frost',
  'galaxy',
  'garnet',
  'glacier',
  'granite',
  'harbor',
  'hazel',
  'ivory',
  'jade',
  'jasper',
  'kelp',
  'lagoon',
  'lantern',
  'larch',
  'lava',
  'linden',
  'lotus',
  'lunar',
  'maple',
  'meadow',
  'mesa',
  'meteor',
  'mint',
  'nebula',
  'nectar',
  'oasis',
  'ocean',
  'olive',
  'onyx',
  'opal',
  'orbit',
  'otter',
  'pebble',
  'pepper',
  'pine',
  'planet',
  'plume',
  'prism',
  'quartz',
  'raven',
  'reef',
  'ridge',
  'river',
  'saffron',
  'sage',
  'sierra',
  'silver',
  'solar',
  'spruce',
  'star',
  'summit',
  'swift',
  'tango',
  'thistle',
  'timber',
  'topaz',
  'tundra',
  'valley',
  'velvet',
  'violet',
  'willow',
  'zephyr',
  'zinc',
];

String generatePassphrase(int words, {String separator = '-'}) {
  final count = words.clamp(1, 32);
  return List.generate(
    count,
    (_) => passphraseWords[SecureRandom.intBelow(passphraseWords.length)],
  ).join(separator);
}

// ---------------------------------------------------------------------------
// Hashing
// ---------------------------------------------------------------------------

String sha256Hex(Uint8List data) => crypto.sha256.convert(data).toString();

// ---------------------------------------------------------------------------
// Clipboard helpers for text outputs
// ---------------------------------------------------------------------------

String truncateMiddle(String input, {int max = 48}) {
  if (input.length <= max) return input;
  final head = (max - 3) ~/ 2;
  final tail = max - 3 - head;
  return '${input.substring(0, head)}…${input.substring(input.length - tail)}';
}
