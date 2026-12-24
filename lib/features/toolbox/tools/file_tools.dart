import 'dart:typed_data';

import 'package:file_picker/file_picker.dart' show FileType;
import 'package:material_ui/material_ui.dart';
import 'package:image/image.dart' as img;
import 'package:provider/provider.dart';

import '../../../core/services/file_picker_service.dart';
import '../../../core/theme/kn_theme.dart';
import '../../../core/utils/format_utils.dart';
import '../../../core/utils/tool_utils.dart';
import '../../../core/utils/ui_actions.dart';
import '../../../state/app_controller.dart';
import '../../../widgets/kn_widgets.dart';
import '../tool_runner.dart';

Future<PickedFileData?> _pickFile(
  BuildContext context, {
  String? dialogTitle,
  FileType type = FileType.any,
}) async {
  final app = context.read<AppController>();
  app.suppressLock();
  try {
    return await FilePickerService.pickFile(
      dialogTitle: dialogTitle,
      type: type,
    );
  } catch (_) {
    return null;
  } finally {
    app.releaseLock();
  }
}

String _baseName(String name) {
  final dot = name.lastIndexOf('.');
  return dot <= 0 ? name : name.substring(0, dot);
}

String _extensionOf(String name) {
  final dot = name.lastIndexOf('.');
  if (dot < 0 || dot == name.length - 1) return '';
  return name.substring(dot + 1).toLowerCase();
}

img.Image? _tryDecode(Uint8List bytes) {
  try {
    return img.decodeImage(bytes);
  } catch (_) {
    return null;
  }
}

class _ImagePreview extends StatelessWidget {
  const _ImagePreview({required this.bytes});

  final Uint8List bytes;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(KnDims.radiusMd),
      child: Container(
        width: 88,
        height: 88,
        color: KnColors.bgInput,
        child: Image.memory(
          bytes,
          fit: BoxFit.cover,
          errorBuilder: (_, _, _) => const Center(
            child: Icon(Icons.broken_image_outlined, color: KnColors.textMuted),
          ),
        ),
      ),
    );
  }
}

class _ResultBanner extends StatelessWidget {
  const _ResultBanner({required this.message, required this.ok});

  final String message;
  final bool ok;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: ok ? KnColors.successBg : KnColors.warningBg,
        borderRadius: BorderRadius.circular(KnDims.radiusMd),
        border: Border.all(
          color: ok ? KnColors.successBorder : KnColors.warningBorder,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            ok
                ? Icons.check_circle_outline_rounded
                : Icons.info_outline_rounded,
            size: 16,
            color: ok ? KnColors.success : KnColors.warning,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: KnText.tiny.copyWith(
                color: ok ? KnColors.success : KnColors.warning,
                height: 1.5,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class ImageCompressorTool extends StatefulWidget {
  const ImageCompressorTool({super.key});

  @override
  State<ImageCompressorTool> createState() => _ImageCompressorToolState();
}

class _ImageCompressorToolState extends State<ImageCompressorTool> {
  PickedFileData? _file;
  img.Image? _image;
  String? _error;
  double _quality = 80;
  bool _busy = false;
  String? _summary;
  bool _summaryOk = false;

  Future<void> _pick() async {
    final picked = await _pickFile(
      context,
      dialogTitle: 'Choose an image to compress',
      type: FileType.image,
    );
    if (picked == null || !mounted) return;
    final decoded = _tryDecode(picked.bytes);
    setState(() {
      _file = picked;
      _image = decoded;
      _error = decoded == null
          ? 'This file is not a supported image. Try PNG, JPEG, WebP, GIF or BMP.'
          : null;
      _summary = null;
    });
  }

  Future<void> _compressAndSave() async {
    final file = _file;
    final image = _image;
    if (file == null || image == null) return;
    setState(() {
      _busy = true;
      _error = null;
      _summary = null;
    });
    try {
      final bytes = img.encodeJpg(image, quality: _quality.round());
      final uri = await FilePickerService.saveBytes(
        fileName: '${_baseName(file.name)}-compressed.jpg',
        bytes: bytes,
        mimeType: 'image/jpeg',
        dialogTitle: 'Save compressed image',
      );
      if (!mounted) return;
      if (uri == null) {
        setState(() {
          _busy = false;
          _summary = 'Save cancelled. No file was written.';
          _summaryOk = false;
        });
        return;
      }
      final savedPercent = ((1 - bytes.length / file.bytes.length) * 100)
          .round();
      setState(() {
        _busy = false;
        _summary =
            'Saved as JPEG at quality ${_quality.round()}: ${formatBytes(bytes.length)} (original ${formatBytes(file.bytes.length)}, ${savedPercent >= 0 ? 'saved $savedPercent%' : 'increased ${-savedPercent}%'}) at ${image.width}×${image.height}.';
        _summaryOk = true;
      });
      showKnToast(context, 'Compressed image saved');
    } catch (_) {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = 'Could not compress this image.';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final file = _file;
    final image = _image;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (file == null)
          KnButton(
            label: 'Choose Image',
            icon: Icons.image_outlined,
            onPressed: _pick,
          )
        else
          Row(
            children: [
              _ImagePreview(bytes: file.bytes),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      file.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: KnText.label.copyWith(fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${formatBytes(file.bytes.length)} • ${image == null ? 'Unknown dimensions' : '${image.width}×${image.height}'}',
                      style: KnText.tiny,
                    ),
                    const SizedBox(height: 6),
                    KnButton(
                      label: 'Choose another',
                      variant: KnButtonVariant.secondary,
                      compact: true,
                      onPressed: _busy ? null : _pick,
                    ),
                  ],
                ),
              ),
            ],
          ),
        const SizedBox(height: 12),
        if (_error != null)
          ToolOutputBox(text: _error!, label: 'Error', error: true)
        else if (file == null)
          const ToolOutputBox(
            text: '',
            label: 'Compressor',
            monospace: false,
            placeholder: 'Pick an image, choose a JPEG quality and save a compressed copy. Files never leave this device.',
          )
        else ...[
          Row(
            children: [
              const Expanded(child: Text('JPEG quality', style: KnText.label)),
              Text(
                '${_quality.round()}',
                style: KnText.mono.copyWith(color: KnColors.accent),
              ),
            ],
          ),
          SliderTheme(
            data: SliderTheme.of(context).copyWith(
              trackHeight: 3,
              activeTrackColor: KnColors.accent,
              inactiveTrackColor: KnColors.bgSurfaceElevated,
              thumbColor: KnColors.accent,
              overlayColor: KnColors.accentSubtle,
              thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 7),
            ),
            child: Slider(
              value: _quality,
              min: 10,
              max: 100,
              divisions: 18,
              onChanged: _busy
                  ? null
                  : (value) => setState(() => _quality = value),
            ),
          ),
          Text(
            'Output is a JPEG file. Transparent areas become black. Lower quality means a smaller file.',
            style: KnText.tinyMuted,
          ),
          const SizedBox(height: 12),
          Align(
            alignment: Alignment.centerLeft,
            child: KnButton(
              label: 'Compress & Save',
              icon: Icons.save_alt_rounded,
              busy: _busy,
              onPressed: (_busy || image == null) ? null : _compressAndSave,
            ),
          ),
          if (_summary != null) ...[
            const SizedBox(height: 12),
            _ResultBanner(message: _summary!, ok: _summaryOk),
          ],
        ],
      ],
    );
  }
}

class ImageResizerTool extends StatefulWidget {
  const ImageResizerTool({super.key});

  @override
  State<ImageResizerTool> createState() => _ImageResizerToolState();
}

class _ImageResizerToolState extends State<ImageResizerTool> {
  final _width = TextEditingController();
  final _height = TextEditingController();
  PickedFileData? _file;
  img.Image? _image;
  bool _lockAspect = true;
  bool _updating = false;
  bool _busy = false;
  String? _error;
  String? _summary;
  bool _summaryOk = false;

  @override
  void dispose() {
    _width.dispose();
    _height.dispose();
    super.dispose();
  }

  Future<void> _pick() async {
    final picked = await _pickFile(
      context,
      dialogTitle: 'Choose an image to resize',
      type: FileType.image,
    );
    if (picked == null || !mounted) return;
    final decoded = _tryDecode(picked.bytes);
    setState(() {
      _file = picked;
      _image = decoded;
      _error = decoded == null
          ? 'This file is not a supported image. Try PNG, JPEG, WebP, GIF or BMP.'
          : null;
      _summary = null;
      if (decoded != null) {
        _updating = true;
        _width.text = '${decoded.width}';
        _height.text = '${decoded.height}';
        _updating = false;
      }
    });
  }

  void _onWidthChanged(String value) {
    if (_updating || !_lockAspect) return;
    final image = _image;
    final width = int.tryParse(value);
    if (image == null || width == null || width <= 0) return;
    final height = ((width * image.height) / image.width).round().clamp(
      1,
      20000,
    );
    _updating = true;
    _height.text = '$height';
    _updating = false;
    setState(() {});
  }

  void _onHeightChanged(String value) {
    if (_updating || !_lockAspect) return;
    final image = _image;
    final height = int.tryParse(value);
    if (image == null || height == null || height <= 0) return;
    final width = ((height * image.width) / image.height).round().clamp(
      1,
      20000,
    );
    _updating = true;
    _width.text = '$width';
    _updating = false;
    setState(() {});
  }

  void _toggleLock(bool value) {
    setState(() => _lockAspect = value);
    if (value) {
      final width = int.tryParse(_width.text);
      if (width != null && width > 0) _onWidthChanged('$width');
    }
  }

  Future<void> _resizeAndSave() async {
    final file = _file;
    final image = _image;
    if (file == null || image == null) return;
    final width = int.tryParse(_width.text.trim());
    final height = int.tryParse(_height.text.trim());
    if (width == null ||
        height == null ||
        width < 1 ||
        height < 1 ||
        width > 10000 ||
        height > 10000) {
      setState(() {
        _error = 'Enter a width and height between 1 and 10000 pixels.';
        _summary = null;
      });
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
      _summary = null;
    });
    try {
      final resized = img.copyResize(
        image,
        width: width,
        height: height,
        interpolation: img.Interpolation.linear,
      );
      final keepPng = _extensionOf(file.name) == 'png';
      final bytes = keepPng
          ? img.encodePng(resized)
          : img.encodeJpg(resized, quality: 90);
      final ext = keepPng ? 'png' : 'jpg';
      final uri = await FilePickerService.saveBytes(
        fileName: '${_baseName(file.name)}-${width}x$height.$ext',
        bytes: bytes,
        mimeType: keepPng ? 'image/png' : 'image/jpeg',
        dialogTitle: 'Save resized image',
      );
      if (!mounted) return;
      if (uri == null) {
        setState(() {
          _busy = false;
          _summary = 'Save cancelled. No file was written.';
          _summaryOk = false;
        });
        return;
      }
      setState(() {
        _busy = false;
        _summary =
            'Saved $width×$height image as ${ext.toUpperCase()} (${formatBytes(bytes.length)}).';
        _summaryOk = true;
      });
      showKnToast(context, 'Resized image saved');
    } catch (_) {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = 'Could not resize this image.';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final file = _file;
    final image = _image;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (file == null)
          KnButton(
            label: 'Choose Image',
            icon: Icons.image_outlined,
            onPressed: _pick,
          )
        else
          Row(
            children: [
              _ImagePreview(bytes: file.bytes),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      file.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: KnText.label.copyWith(fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${formatBytes(file.bytes.length)} • ${image == null ? 'Unknown dimensions' : '${image.width}×${image.height}'}',
                      style: KnText.tiny,
                    ),
                    const SizedBox(height: 6),
                    KnButton(
                      label: 'Choose another',
                      variant: KnButtonVariant.secondary,
                      compact: true,
                      onPressed: _busy ? null : _pick,
                    ),
                  ],
                ),
              ),
            ],
          ),
        const SizedBox(height: 12),
        if (_error != null)
          ToolOutputBox(text: _error!, label: 'Error', error: true)
        else if (file == null)
          const ToolOutputBox(
            text: '',
            label: 'Resizer',
            monospace: false,
            placeholder: 'Pick an image, enter the new width and height, then save the resized copy.',
          )
        else ...[
          Row(
            children: [
              Expanded(
                child: KnTextField(
                  controller: _width,
                  label: 'Width (px)',
                  keyboardType: TextInputType.number,
                  enabled: !_busy && image != null,
                  onChanged: _onWidthChanged,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: KnTextField(
                  controller: _height,
                  label: 'Height (px)',
                  keyboardType: TextInputType.number,
                  enabled: !_busy && image != null,
                  onChanged: _onHeightChanged,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              const Expanded(
                child: Text('Keep aspect ratio', style: KnText.small),
              ),
              KnSwitch(
                value: _lockAspect,
                semanticLabel: 'Keep aspect ratio',
                onChanged: _busy ? (_) {} : _toggleLock,
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            'PNG files stay PNG. Other formats are saved as JPEG at quality 90.',
            style: KnText.tinyMuted,
          ),
          const SizedBox(height: 12),
          Align(
            alignment: Alignment.centerLeft,
            child: KnButton(
              label: 'Resize & Save',
              icon: Icons.save_alt_rounded,
              busy: _busy,
              onPressed: (_busy || image == null) ? null : _resizeAndSave,
            ),
          ),
          if (_summary != null) ...[
            const SizedBox(height: 12),
            _ResultBanner(message: _summary!, ok: _summaryOk),
          ],
        ],
      ],
    );
  }
}

class FileInfoTool extends StatefulWidget {
  const FileInfoTool({super.key});

  @override
  State<FileInfoTool> createState() => _FileInfoToolState();
}

class _FileInfoToolState extends State<FileInfoTool> {
  PickedFileData? _file;
  String? _sha256;
  int? _imageWidth;
  int? _imageHeight;
  bool _busy = false;

  Future<void> _pick() async {
    final picked = await _pickFile(
      context,
      dialogTitle: 'Choose a file to inspect',
    );
    if (picked == null || !mounted) return;
    setState(() {
      _busy = true;
      _file = picked;
      _sha256 = null;
      _imageWidth = null;
      _imageHeight = null;
    });
    final hash = sha256Hex(picked.bytes);
    int? width;
    int? height;
    const imageExts = {
      'png',
      'jpg',
      'jpeg',
      'gif',
      'bmp',
      'webp',
      'tif',
      'tiff',
    };
    if (imageExts.contains(_extensionOf(picked.name))) {
      final decoded = _tryDecode(picked.bytes);
      width = decoded?.width;
      height = decoded?.height;
    }
    if (!mounted) return;
    setState(() {
      _busy = false;
      _sha256 = hash;
      _imageWidth = width;
      _imageHeight = height;
    });
  }

  @override
  Widget build(BuildContext context) {
    final file = _file;
    if (file == null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          KnButton(
            label: 'Choose File',
            icon: Icons.folder_open_rounded,
            onPressed: _pick,
          ),
          const SizedBox(height: 10),
          const Text(
            'Inspect a file locally: name, size, type, image dimensions and SHA-256 hash. The file is read in memory and nothing is uploaded.',
            style: KnText.tinyMuted,
          ),
        ],
      );
    }
    final ext = _extensionOf(file.name);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            KnAvatar(
              initials: '',
              icon: Icons.insert_drive_file_outlined,
              size: 44,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    file.name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: KnText.label.copyWith(fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${formatBytes(file.bytes.length)} • ${ext.isEmpty ? 'No extension' : '${ext.toUpperCase()} file'}',
                    style: KnText.tiny,
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            KnButton(
              label: 'Choose another file',
              icon: Icons.folder_open_rounded,
              variant: KnButtonVariant.secondary,
              compact: true,
              onPressed: _busy ? null : _pick,
            ),
            if (_sha256 != null)
              KnButton(
                label: 'Copy SHA-256',
                icon: Icons.copy_rounded,
                variant: KnButtonVariant.secondary,
                compact: true,
                onPressed: () =>
                    knCopy(context, _sha256!, message: 'SHA-256 hash copied'),
              ),
          ],
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: KnColors.bgInput,
            borderRadius: BorderRadius.circular(KnDims.radiusMd),
            border: Border.all(color: KnColors.borderSubtle),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _InfoRow(label: 'File name', value: file.name),
              _InfoRow(
                label: 'Size',
                value:
                    '${formatBytes(file.bytes.length)} (${file.bytes.length} bytes)',
              ),
              _InfoRow(
                label: 'Type',
                value: ext.isEmpty
                    ? 'Unknown extension'
                    : '${ext.toUpperCase()} file',
              ),
              if (_imageWidth != null && _imageHeight != null)
                _InfoRow(
                  label: 'Dimensions',
                  value: '$_imageWidth × $_imageHeight px',
                ),
              const SizedBox(height: 4),
              const Text('SHA-256', style: KnText.tinyMuted),
              const SizedBox(height: 4),
              SelectableText(
                _busy ? 'Calculating…' : (_sha256 ?? '—'),
                style: KnText.mono.copyWith(fontSize: 12.5, height: 1.5),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(width: 92, child: Text(label, style: KnText.tinyMuted)),
          Expanded(
            child: Text(
              value,
              style: KnText.tiny.copyWith(color: KnColors.textPrimary),
            ),
          ),
        ],
      ),
    );
  }
}
