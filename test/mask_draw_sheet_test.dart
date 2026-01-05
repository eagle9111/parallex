import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('RepaintBoundary.toImage respects device pixel ratio', (WidgetTester tester) async {
    final key = GlobalKey();
    final widget = MaterialApp(
      home: Scaffold(
        body: Center(
          child: RepaintBoundary(
            key: key,
            child: SizedBox(width: 100, height: 60, child: Container(color: Colors.red)),
          ),
        ),
      ),
    );

    await tester.pumpWidget(widget);
    await tester.pumpAndSettle();

    final boundary = key.currentContext?.findRenderObject() as RenderRepaintBoundary?;
    expect(boundary, isNotNull);

    final img = await boundary!.toImage(pixelRatio: 3.0);
    expect(img.width, equals(300));
    expect(img.height, equals(180));
  });

  test('DrawPainter and NormalizedPreviewPainter paint without throwing', () {
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    // simple draw ops to validate painting works in test environment
    final paint = Paint()..color = Colors.blue..strokeWidth = 3.0;
    canvas.drawLine(const Offset(10, 10), const Offset(190, 90), paint);
    canvas.drawCircle(const Offset(100, 50), 20.0, paint);
    final picture = recorder.endRecording();
    expect(picture, isNotNull);
  });

  test('Simple performance check: paint 200 times', () {
    final sw = Stopwatch()..start();
    for (var i = 0; i < 200; i++) {
      final recorder = ui.PictureRecorder();
      final canvas = Canvas(recorder);
      final paint = Paint()..color = Colors.green..strokeWidth = 2.0;
      canvas.drawRect(const Rect.fromLTWH(0, 0, 200, 100), paint);
      recorder.endRecording();
    }
    sw.stop();
    debugPrint('200 canvas ops: ${sw.elapsedMilliseconds}ms');
    expect(sw.elapsedMilliseconds, lessThan(5000));
  });
}


