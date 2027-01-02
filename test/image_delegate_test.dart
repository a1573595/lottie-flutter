import 'dart:convert';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lottie/lottie.dart';
import 'package:lottie/src/render_lottie.dart';

const _red = Color(0xFFFF0000);
const _green = Color(0xFF00FF00);
const _blue = Color(0xFF0000FF);
const _purple = Color(0xFFFF00FF);

void main() {
  late Uint8List animation;
  late LottieComposition composition;
  late ui.Image red, blue;

  setUpAll(() async {
    red = await _solid(_red);
    blue = await _solid(_blue);
    animation = _animation(await _png(await _solid(_green)));
    composition = await MemoryLottie(animation).load();
  });

  const paused = AlwaysStoppedAnimation(0.0);
  for (var (cacheName, cache) in <(String, RenderCache?)>[
    ('without a cache', null),
    ('with RenderCache.drawingCommands', RenderCache.drawingCommands),
    ('with RenderCache.raster', RenderCache.raster),
  ]) {
    for (var (widgetName, build)
        in <(String, Widget Function(LottieDelegates?))>[
          (
            'RawLottie',
            (delegates) => RawLottie(
              composition: composition,
              delegates: delegates,
              renderCache: cache,
            ),
          ),
          (
            'Lottie',
            (delegates) => Lottie(
              composition: composition,
              controller: paused,
              delegates: delegates,
              renderCache: cache,
            ),
          ),
          (
            'LottieBuilder',
            (delegates) => LottieBuilder.memory(
              animation,
              controller: paused,
              delegates: delegates,
              renderCache: cache,
            ),
          ),
        ]) {
      testWidgets('A paused $widgetName follows its image delegate '
          '$cacheName', (tester) async {
        await tester.pumpWidget(_sized(build(null)));
        await tester.pumpAndSettle();

        for (var (step, delegates, expected) in [
          ('no delegates', null, _green),
          ('added', LottieDelegates(image: (_, _) => red), _red),
          ('changed', LottieDelegates(image: (_, _) => blue), _blue),
          ('changed back', LottieDelegates(image: (_, _) => red), _red),
          ('removed', const LottieDelegates(), _green),
          ('added again', LottieDelegates(image: (_, _) => blue), _blue),
          ('no delegates again', null, _green),
        ]) {
          await tester.pumpWidget(_sized(build(delegates)));
          expect(await _colorAt(tester, 25, 50), expected, reason: step);
        }
      });
    }
  }

  testWidgets('The value delegates still apply when only the image changes', (
    tester,
  ) async {
    var values = [
      ValueDelegate.position([
        'Layer',
        'Group',
        'Shape',
      ], value: const Offset(75, 75)),
    ];
    for (var (image, expected) in [(red, _red), (blue, _blue)]) {
      await tester.pumpWidget(
        _sized(
          RawLottie(
            composition: composition,
            delegates: LottieDelegates(image: (_, _) => image, values: values),
          ),
        ),
      );
      expect(await _colorAt(tester, 25, 50), expected);
      expect(await _colorAt(tester, 75, 75), _purple);
      expect(await _colorAt(tester, 75, 25), const Color(0x00000000));
    }
  });

  testWidgets('The same image callback neither repaints nor clears the cache', (
    tester,
  ) async {
    ui.Image? callback(LottieComposition _, LottieImageAsset _) => red;
    var paints = 0;
    debugOnProfilePaint = (renderObject) {
      if (renderObject is RenderLottie) paints++;
    };

    for (var (description, create, expectedPaints, expectedFrames) in [
      ('same callback', () => LottieDelegates(image: callback), 0, 3),
      ('new callbacks', () => LottieDelegates(image: (_, _) => red), 5, 1),
    ]) {
      Widget build(double progress) => _sized(
        RawLottie(
          composition: composition,
          progress: progress,
          delegates: create(),
          renderCache: RenderCache.raster,
        ),
      );

      await tester.pumpWidget(build(0));
      paints = 0;
      for (var i = 0; i < 5; i++) {
        await tester.pumpWidget(build(0));
      }
      expect(paints, expectedPaints, reason: description);

      await tester.pumpWidget(build(0.25));
      await tester.pumpWidget(build(0.5));
      expect(
        RenderCache.raster.store.imageCount,
        expectedFrames,
        reason: description,
      );
      await tester.pumpWidget(const SizedBox());
    }

    debugOnProfilePaint = null;
  });
}

final _boundaryKey = GlobalKey();

Widget _sized(Widget child) => Center(
  child: RepaintBoundary(
    key: _boundaryKey,
    child: SizedBox(width: 100, height: 100, child: child),
  ),
);

Future<Color> _colorAt(WidgetTester tester, int x, int y) async {
  var boundary = tester.renderObject<RenderRepaintBoundary>(
    find.byKey(_boundaryKey),
  );
  var pixels = (await tester.runAsync(() async {
    var image = await boundary.toImage();
    var data = await image.toByteData();
    image.dispose();
    return data!;
  }))!;
  var rgba = pixels.getUint32((y * 100 + x) * 4);
  return Color((rgba & 0xFF) << 24 | rgba >> 8);
}

Future<ui.Image> _solid(Color color) async {
  var recorder = ui.PictureRecorder();
  Canvas(recorder).drawPaint(Paint()..color = color);
  return recorder.endRecording().toImage(50, 100);
}

Future<String> _png(ui.Image image) async {
  var data = (await image.toByteData(format: ui.ImageByteFormat.png))!;
  return 'data:image/png;base64,${base64Encode(data.buffer.asUint8List())}';
}

/// An image on the left half, whose opacity is animated, and a purple square in
/// the top right corner.
Uint8List _animation(String image) => utf8.encode(
  jsonEncode({
    'v': '5.7.4',
    'fr': 10,
    'ip': 0,
    'op': 40,
    'w': 100,
    'h': 100,
    'assets': [
      {'id': 'image', 'w': 50, 'h': 100, 'u': '', 'p': image, 'e': 1},
    ],
    'layers': [
      {
        'ty': 2,
        'nm': 'Image',
        'refId': 'image',
        'ind': 1,
        'ip': 0,
        'op': 40,
        'ks': {
          'o': {
            'a': 1,
            'k': [
              {
                't': 0,
                's': [100],
                'o': {'x': 0.5, 'y': 0.5},
                'i': {'x': 0.5, 'y': 0.5},
              },
              {
                't': 40,
                's': [50],
              },
            ],
          },
        },
      },
      {
        'ty': 4,
        'nm': 'Layer',
        'ind': 2,
        'ip': 0,
        'op': 40,
        'ks': <String, Object>{},
        'shapes': [
          {
            'ty': 'gr',
            'nm': 'Group',
            'it': [
              {
                'ty': 'rc',
                'nm': 'Shape',
                'p': _fixed([75, 25]),
                's': _fixed([20, 20]),
                'r': _fixed(0),
              },
              {
                'ty': 'fl',
                'c': _fixed([1, 0, 1, 1]),
                'o': _fixed(100),
              },
              {'ty': 'tr'},
            ],
          },
        ],
      },
    ],
  }),
);

Object _fixed(Object value) => {'a': 0, 'k': value};
