// Dev utility: renders assets/branding/keynest-app-icon.svg to a 1024px PNG
// in build/icon_render.png. Run with:
//   flutter test tool/icon_render_test.dart
// Then run tool/make_icons.py to produce the Android and Windows icons.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('render app icon master PNG', (tester) async {
    final svg = File('assets/branding/keynest-app-icon.svg').readAsStringSync();
    final key = GlobalKey();
    tester.view.physicalSize = const Size(1024, 1024);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: Center(
          child: RepaintBoundary(
            key: key,
            child: SvgPicture.string(svg, width: 1024, height: 1024),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.runAsync(() async {
      final boundary =
          key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final image = await boundary.toImage(pixelRatio: 1.0);
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      final dir = Directory('build');
      if (!dir.existsSync()) dir.createSync(recursive: true);
      File('build/icon_render.png')
          .writeAsBytesSync(data!.buffer.asUint8List());
    });
  });
}
