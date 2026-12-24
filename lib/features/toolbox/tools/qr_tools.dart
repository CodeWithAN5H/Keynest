import 'dart:async';
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';
import 'package:flutter/rendering.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../../core/services/file_picker_service.dart';
import '../../../core/theme/kn_theme.dart';
import '../../../core/utils/format_utils.dart';
import '../../../core/utils/tool_utils.dart';
import '../../../core/utils/ui_actions.dart';
import '../../../widgets/kn_widgets.dart';
import '../tool_runner.dart';

Widget _qrImage(String data, {double size = 220}) {
  return QrImageView(
    data: data,
    size: size,
    backgroundColor: Colors.white,
    padding: const EdgeInsets.all(12),
    errorCorrectionLevel: QrErrorCorrectLevel.M,
    eyeStyle: const QrEyeStyle(
      eyeShape: QrEyeShape.square,
      color: Colors.black,
    ),
    dataModuleStyle: const QrDataModuleStyle(
      dataModuleShape: QrDataModuleShape.square,
      color: Colors.black,
    ),
  );
}

class _QrPlaceholder extends StatelessWidget {
  const _QrPlaceholder({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 220,
      height: 220,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: KnColors.bgSurface,
        borderRadius: BorderRadius.circular(KnDims.radiusLg),
        border: Border.all(color: KnColors.borderSubtle),
      ),
      alignment: Alignment.center,
      child: Text(message, textAlign: TextAlign.center, style: KnText.tiny),
    );
  }
}

Future<void> _saveQrPng(
  BuildContext context,
  GlobalKey boundaryKey, {
  required String fileName,
}) async {
  try {
    final boundary =
        boundaryKey.currentContext?.findRenderObject()
            as RenderRepaintBoundary?;
    if (boundary == null) return;
    final image = await boundary.toImage(pixelRatio: 3);
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    if (data == null) throw StateError('Could not encode PNG');
    final bytes = data.buffer.asUint8List();
    final uri = await FilePickerService.saveBytes(
      fileName: fileName,
      bytes: bytes,
      mimeType: 'image/png',
      dialogTitle: 'Save QR code image',
    );
    if (uri != null && context.mounted) {
      showKnToast(context, 'QR code image saved');
    }
  } catch (_) {
    if (context.mounted) {
      showKnToast(context, 'Could not save the QR code image', error: true);
    }
  }
}

class QrGeneratorTool extends StatefulWidget {
  const QrGeneratorTool({super.key});

  @override
  State<QrGeneratorTool> createState() => _QrGeneratorToolState();
}

class _QrGeneratorToolState extends State<QrGeneratorTool> {
  final _controller = TextEditingController();
  final _boundaryKey = GlobalKey();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final content = _controller.text.trim();
    final fields = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        KnTextField(
          controller: _controller,
          label: 'Text or link',
          hint: 'https://example.com',
          maxLines: 4,
          minLines: 2,
          autocorrect: false,
          enableSuggestions: false,
          onChanged: (_) => setState(() {}),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            KnButton(
              label: 'Save PNG',
              icon: Icons.download_rounded,
              compact: true,
              onPressed: content.isEmpty
                  ? null
                  : () => _saveQrPng(
                      context,
                      _boundaryKey,
                      fileName: 'keynest-qr.png',
                    ),
            ),
            KnButton(
              label: 'Copy text',
              icon: Icons.copy_rounded,
              variant: KnButtonVariant.secondary,
              compact: true,
              onPressed: content.isEmpty
                  ? null
                  : () =>
                        knCopy(context, content, message: 'QR content copied'),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Text(
          'QR codes are generated locally. Anyone who scans the code can read its content.',
          style: KnText.tinyMuted,
        ),
      ],
    );
    final preview = content.isEmpty
        ? const _QrPlaceholder(
            message: 'Enter text or a link to generate a QR code',
          )
        : RepaintBoundary(
            key: _boundaryKey,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(KnDims.radiusLg),
              child: _qrImage(content),
            ),
          );
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth >= 560) {
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: fields),
              const SizedBox(width: 16),
              preview,
            ],
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            fields,
            const SizedBox(height: 16),
            Center(child: preview),
          ],
        );
      },
    );
  }
}

class WifiQrTool extends StatefulWidget {
  const WifiQrTool({super.key});

  @override
  State<WifiQrTool> createState() => _WifiQrToolState();
}

class _WifiQrToolState extends State<WifiQrTool> {
  final _ssid = TextEditingController();
  final _password = TextEditingController();
  final _boundaryKey = GlobalKey();
  String _security = 'WPA';
  bool _hidden = false;
  bool _obscurePassword = true;

  @override
  void dispose() {
    _ssid.dispose();
    _password.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ssid = _ssid.text.trim();
    final qrString = ssid.isEmpty
        ? null
        : buildWifiQrString(
            ssid: ssid,
            password: _password.text,
            security: _security,
            hidden: _hidden,
          );
    final fields = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        KnTextField(
          controller: _ssid,
          label: 'Network name (SSID)',
          hint: 'MyHomeWiFi',
          autocorrect: false,
          enableSuggestions: false,
          onChanged: (_) => setState(() {}),
        ),
        const SizedBox(height: 12),
        const Text('Security', style: KnText.label),
        const SizedBox(height: 6),
        Wrap(
          spacing: 6,
          children: [
            for (final security in const ['WPA', 'WEP', 'None'])
              KnChipButton(
                label: security,
                selected: _security == security,
                onTap: () => setState(() => _security = security),
              ),
          ],
        ),
        const SizedBox(height: 12),
        if (_security != 'None') ...[
          KnTextField(
            controller: _password,
            label: 'Wi-Fi password',
            hint: 'Network password',
            obscureText: _obscurePassword,
            enabled: _security != 'None',
            autocorrect: false,
            enableSuggestions: false,
            onChanged: (_) => setState(() {}),
            suffixIcon: KnIconButton(
              icon: _obscurePassword
                  ? Icons.visibility_outlined
                  : Icons.visibility_off_outlined,
              tooltip: _obscurePassword ? 'Show' : 'Hide',
              compact: true,
              onPressed: () =>
                  setState(() => _obscurePassword = !_obscurePassword),
            ),
          ),
          const SizedBox(height: 12),
        ],
        Row(
          children: [
            const Expanded(
              child: Text(
                'Hidden network (SSID not broadcast)',
                style: KnText.small,
              ),
            ),
            KnSwitch(
              value: _hidden,
              semanticLabel: 'Hidden network',
              onChanged: (value) => setState(() => _hidden = value),
            ),
          ],
        ),
        if (qrString != null) ...[
          const SizedBox(height: 12),
          ToolOutputBox(text: qrString, label: 'Wi-Fi QR content'),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              KnButton(
                label: 'Save PNG',
                icon: Icons.download_rounded,
                compact: true,
                onPressed: () => _saveQrPng(
                  context,
                  _boundaryKey,
                  fileName: 'keynest-wifi-qr.png',
                ),
              ),
              KnButton(
                label: 'Copy content',
                icon: Icons.copy_rounded,
                variant: KnButtonVariant.secondary,
                compact: true,
                onPressed: () => knCopy(
                  context,
                  qrString,
                  message: 'Wi-Fi QR content copied',
                ),
              ),
            ],
          ),
        ],
        const SizedBox(height: 10),
        Text(
          _security == 'None'
              ? 'Anyone who scans this code can join the open network.'
              : 'The Wi-Fi password is visible in the QR code content. Share it only with people you trust.',
          style: KnText.tinyMuted,
        ),
      ],
    );
    final preview = qrString == null
        ? const _QrPlaceholder(
            message: 'Enter the network name to generate a Wi-Fi QR code',
          )
        : RepaintBoundary(
            key: _boundaryKey,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(KnDims.radiusLg),
              child: _qrImage(qrString),
            ),
          );
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth >= 560) {
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: fields),
              const SizedBox(width: 16),
              preview,
            ],
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            fields,
            const SizedBox(height: 16),
            Center(child: preview),
          ],
        );
      },
    );
  }
}

class QrScannerTool extends StatelessWidget {
  const QrScannerTool({super.key});

  @override
  Widget build(BuildContext context) {
    if (!isAndroidPlatform) {
      return Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: KnColors.bgSurface,
          borderRadius: BorderRadius.circular(KnDims.radiusMd),
          border: Border.all(color: KnColors.borderSubtle),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(
                  Icons.qr_code_scanner_rounded,
                  size: 18,
                  color: KnColors.accent,
                ),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Camera scanning is available on Android',
                    style: KnText.label,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              'This ${friendlyPlatform()} build does not include a camera QR scanner. The QR generator and Wi-Fi QR tools work fully offline here. Use the Keynest Android app to scan QR codes with the camera.',
              style: KnText.small,
            ),
            const SizedBox(height: 8),
            const Text(
              'Known V1 limitation: camera QR scanning is Android-only.',
              style: KnText.tinyMuted,
            ),
          ],
        ),
      );
    }
    return const _AndroidQrScanner();
  }
}

class _AndroidQrScanner extends StatefulWidget {
  const _AndroidQrScanner();

  @override
  State<_AndroidQrScanner> createState() => _AndroidQrScannerState();
}

class _AndroidQrScannerState extends State<_AndroidQrScanner> {
  late final MobileScannerController _controller;
  String? _result;
  bool _torchOn = false;

  @override
  void initState() {
    super.initState();
    _controller = MobileScannerController(
      detectionSpeed: DetectionSpeed.noDuplicates,
      formats: const [BarcodeFormat.qrCode],
      facing: CameraFacing.back,
    );
  }

  @override
  void dispose() {
    unawaited(_controller.dispose());
    super.dispose();
  }

  void _onDetect(BarcodeCapture capture) {
    if (_result != null) return;
    for (final barcode in capture.barcodes) {
      final value = barcode.rawValue;
      if (value != null && value.isNotEmpty) {
        unawaited(_controller.stop());
        setState(() => _result = value);
        break;
      }
    }
  }

  Future<void> _scanAgain() async {
    setState(() => _result = null);
    try {
      await _controller.start();
    } catch (_) {
      // The error builder shows camera problems.
    }
  }

  Future<void> _toggleTorch() async {
    try {
      await _controller.toggleTorch();
      if (mounted) setState(() => _torchOn = !_torchOn);
    } catch (_) {
      if (mounted) {
        showKnToast(context, 'Torch is not available', error: true);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final result = _result;
    if (result != null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: KnColors.accentSubtle,
              borderRadius: BorderRadius.circular(KnDims.radiusLg),
              border: Border.all(color: KnColors.accentBorder),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Row(
                  children: [
                    Icon(
                      Icons.qr_code_2_rounded,
                      size: 17,
                      color: KnColors.accent,
                    ),
                    SizedBox(width: 8),
                    Text('QR code detected', style: KnText.label),
                  ],
                ),
                const SizedBox(height: 8),
                SelectableText(
                  result,
                  style: KnText.mono.copyWith(fontSize: 13, height: 1.5),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: KnButton(
                  label: 'Copy content',
                  icon: Icons.copy_rounded,
                  variant: KnButtonVariant.secondary,
                  onPressed: () => knCopy(
                    context,
                    result,
                    message: 'Scanned content copied',
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: KnButton(
                  label: 'Scan again',
                  icon: Icons.refresh_rounded,
                  onPressed: _scanAgain,
                ),
              ),
            ],
          ),
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(KnDims.radiusLg),
          child: AspectRatio(
            aspectRatio: 1,
            child: MobileScanner(
              controller: _controller,
              onDetect: _onDetect,
              errorBuilder: (context, error) => Container(
                color: KnColors.bgSurface,
                alignment: Alignment.center,
                padding: const EdgeInsets.all(20),
                child: const Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.no_photography_outlined,
                      color: KnColors.textMuted,
                      size: 26,
                    ),
                    SizedBox(height: 8),
                    Text('Camera unavailable', style: KnText.label),
                    SizedBox(height: 4),
                    Text(
                      'Allow camera access for Keynest in system settings, then try again.',
                      style: KnText.tiny,
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            const Expanded(
              child: Text(
                'Point the camera at a QR code. Scanning runs fully offline.',
                style: KnText.tinyMuted,
              ),
            ),
            const SizedBox(width: 8),
            KnButton(
              label: 'Torch',
              icon: _torchOn
                  ? Icons.flashlight_on_rounded
                  : Icons.flashlight_off_rounded,
              variant: KnButtonVariant.secondary,
              compact: true,
              onPressed: _toggleTorch,
            ),
          ],
        ),
      ],
    );
  }
}
