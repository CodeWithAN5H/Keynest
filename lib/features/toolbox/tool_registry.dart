import 'package:material_ui/material_ui.dart';

import 'tool_runner.dart';
import 'tools/developer_tools.dart';
import 'tools/file_tools.dart';
import 'tools/qr_tools.dart';
import 'tools/security_tools.dart';
import 'tools/text_tools.dart';

enum ToolCategory { developer, qr, text, security, files }

extension ToolCategoryX on ToolCategory {
  String get label => switch (this) {
    ToolCategory.developer => 'Developer & Encoding',
    ToolCategory.qr => 'QR Tools',
    ToolCategory.text => 'Text Tools',
    ToolCategory.security => 'Security & Random',
    ToolCategory.files => 'Images & Files',
  };
}

class KnTool implements KnToolLike {
  const KnTool({
    required this.id,
    required this.name,
    required this.description,
    required this.category,
    required this.icon,
    required this.builder,
  });

  @override
  final String id;
  @override
  final String name;
  @override
  final String description;
  final ToolCategory category;
  @override
  final IconData icon;
  final Widget Function() builder;

  @override
  Widget build(BuildContext context) => builder();
}

final List<KnTool> allTools = [
  KnTool(
    id: 'json-formatter',
    name: 'JSON Formatter & Validator',
    description: 'Validate, pretty-print and minify JSON locally.',
    category: ToolCategory.developer,
    icon: Icons.data_object_rounded,
    builder: () => const JsonFormatterTool(),
  ),
  KnTool(
    id: 'base64',
    name: 'Base64 Encoder / Decoder',
    description: 'Convert UTF-8 text to and from Base64.',
    category: ToolCategory.developer,
    icon: Icons.code_rounded,
    builder: () => const Base64Tool(),
  ),
  KnTool(
    id: 'url-codec',
    name: 'URL Encoder / Decoder',
    description: 'Percent-encode or decode URL components.',
    category: ToolCategory.developer,
    icon: Icons.link_rounded,
    builder: () => const UrlCodecTool(),
  ),
  KnTool(
    id: 'uuid',
    name: 'UUID v4 Generator',
    description: 'Generate cryptographically random v4 identifiers.',
    category: ToolCategory.developer,
    icon: Icons.fingerprint_rounded,
    builder: () => const UuidGeneratorTool(),
  ),
  KnTool(
    id: 'jwt-decoder',
    name: 'JWT Decoder',
    description:
        'Inspect JWT header, claims and expiry. Signatures are not verified.',
    category: ToolCategory.developer,
    icon: Icons.badge_outlined,
    builder: () => const JwtDecoderTool(),
  ),
  KnTool(
    id: 'text-diff',
    name: 'Text Diff',
    description:
        'Compare two texts line by line and see additions and removals.',
    category: ToolCategory.developer,
    icon: Icons.difference_outlined,
    builder: () => const TextDiffTool(),
  ),
  KnTool(
    id: 'url-stripper',
    name: 'URL Tracking Stripper',
    description: 'Remove utm_* and other tracking parameters from links.',
    category: ToolCategory.developer,
    icon: Icons.link_off_rounded,
    builder: () => const UrlStripperTool(),
  ),
  KnTool(
    id: 'qr-generator',
    name: 'QR Code Generator',
    description: 'Turn text or a link into a QR code and save it as PNG.',
    category: ToolCategory.qr,
    icon: Icons.qr_code_2_rounded,
    builder: () => const QrGeneratorTool(),
  ),
  KnTool(
    id: 'wifi-qr',
    name: 'Wi-Fi QR Generator',
    description: 'Create a QR code that lets guests join a Wi-Fi network.',
    category: ToolCategory.qr,
    icon: Icons.wifi_rounded,
    builder: () => const WifiQrTool(),
  ),
  KnTool(
    id: 'qr-scanner',
    name: 'QR Scanner',
    description: 'Scan QR codes with the device camera, fully offline.',
    category: ToolCategory.qr,
    icon: Icons.qr_code_scanner_rounded,
    builder: () => const QrScannerTool(),
  ),
  KnTool(
    id: 'word-counter',
    name: 'Word & Character Counter',
    description: 'Count characters, words, sentences, lines and paragraphs.',
    category: ToolCategory.text,
    icon: Icons.text_fields_rounded,
    builder: () => const WordCounterTool(),
  ),
  KnTool(
    id: 'case-converter',
    name: 'Case Converter',
    description: 'Switch text between upper, lower, title, sentence, camel, snake and kebab case.',
    category: ToolCategory.text,
    icon: Icons.format_size_rounded,
    builder: () => const CaseConverterTool(),
  ),
  KnTool(
    id: 'duplicate-lines',
    name: 'Duplicate-line Remover',
    description: 'Remove repeated lines while keeping the original order.',
    category: ToolCategory.text,
    icon: Icons.playlist_remove_rounded,
    builder: () => const DuplicateLinesTool(),
  ),
  KnTool(
    id: 'line-sorter',
    name: 'Line Sorter',
    description: 'Sort lines alphabetically, by length or numerically.',
    category: ToolCategory.text,
    icon: Icons.sort_rounded,
    builder: () => const LineSorterTool(),
  ),
  KnTool(
    id: 'password-generator',
    name: 'Password Generator',
    description:
        'Create strong random passwords with your chosen character sets.',
    category: ToolCategory.security,
    icon: Icons.key_rounded,
    builder: () => const PasswordGeneratorTool(),
  ),
  KnTool(
    id: 'password-strength',
    name: 'Password Strength Checker',
    description: 'Estimate entropy and crack time for a password without sending it anywhere.',
    category: ToolCategory.security,
    icon: Icons.speed_rounded,
    builder: () => const PasswordStrengthTool(),
  ),
  KnTool(
    id: 'random-data',
    name: 'Random Data Generator',
    description: 'Generate random hex, Base64, digits or passphrases.',
    category: ToolCategory.security,
    icon: Icons.casino_outlined,
    builder: () => const RandomDataTool(),
  ),
  KnTool(
    id: 'image-compressor',
    name: 'Image Compressor',
    description: 'Reduce image file size by saving a compressed JPEG copy.',
    category: ToolCategory.files,
    icon: Icons.compress_rounded,
    builder: () => const ImageCompressorTool(),
  ),
  KnTool(
    id: 'image-resizer',
    name: 'Image Resizer',
    description:
        'Resize images by width and height, keeping aspect ratio optional.',
    category: ToolCategory.files,
    icon: Icons.aspect_ratio_rounded,
    builder: () => const ImageResizerTool(),
  ),
  KnTool(
    id: 'file-info',
    name: 'File Information Viewer',
    description:
        'Inspect a file: size, type, image dimensions and SHA-256 hash.',
    category: ToolCategory.files,
    icon: Icons.insert_drive_file_outlined,
    builder: () => const FileInfoTool(),
  ),
];

KnTool? findTool(String id) {
  for (final tool in allTools) {
    if (tool.id == id) return tool;
  }
  return null;
}

List<KnTool> toolsInCategory(ToolCategory category) =>
    allTools.where((t) => t.category == category).toList();
