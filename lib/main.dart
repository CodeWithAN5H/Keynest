import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import 'app.dart';
import 'state/app_controller.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      systemNavigationBarColor: Color(0xFF10141D),
      systemNavigationBarIconBrightness: Brightness.light,
    ),
  );
  final controller = AppController();
  controller.initialize();
  runApp(
    ChangeNotifierProvider<AppController>.value(
      value: controller,
      child: const KeynestApp(),
    ),
  );
}
