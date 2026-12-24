import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../state/app_controller.dart';
import '../../widgets/kn_widgets.dart';
import 'format_utils.dart';

/// Copies text to the clipboard (with optional auto-clear) and shows a toast.
Future<void> knCopy(
  BuildContext context,
  String text, {
  String message = 'Copied to clipboard',
}) async {
  final autoClear = context.read<AppController>().settings.clearClipboard;
  await KnClipboard.copy(text, autoClear: autoClear);
  if (context.mounted) {
    showKnToast(context, message, icon: Icons.copy_rounded);
  }
}
