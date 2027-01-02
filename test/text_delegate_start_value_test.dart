import 'dart:convert';
import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart' hide Image;
import 'package:flutter_test/flutter_test.dart';
import 'package:lottie/lottie.dart';
import 'package:lottie/src/value/lottie_frame_info.dart';

typedef _Json = Map<String, Object>;

const _path = ['Text'];
const _transparent = Color(0x00000000);
const _blue = Color(0xff0000ff);
const _red = Color(0xffff0000);
const _green = Color(0xff00ff00);
const _cyan = Color(0xff00ffff);
const _yellow = Color(0xffffff00);

/// The text data of each file, with an offset on its stroke width, on its
/// tracking and on its size.
final _files = <String, _Json Function(_Offsets offsets)>{
  'a fixed document': (offsets) => _textData([_document(offsets)]),
  'an animated document': _animatedDocument,
  'a range animator': (offsets) => _textData(
    [_document(offsets)],
    animator: {
      'fc': _fixed([1, 1, 0, 1]),
      'sc': _fixed([0, 1, 1, 1]),
      'sw': _fixed(4 + offsets.strokeWidth),
      't': _fixed(8),
    },
  ),
  'a tracking animator on the second character': (offsets) => _textData(
    [_document(offsets)],
    animator: {'t': _fixed(8)},
    rangeStart: 1,
  ),
  'an animated range animator': (offsets) => _textData(
    [_document(offsets)],
    animator: {
      'fc': _animated([1, 0.5, 0, 1], [0, 0, 0, 1]),
      'sc': _animated([0, 1, 1, 1], [1, 0, 0, 1]),
      'sw': _animated([1 + offsets.strokeWidth], [6 + offsets.strokeWidth]),
      't': _animated([1], [12]),
    },
  ),
  'a document without colors or stroke': (offsets) =>
      _textData([_document(offsets, isPlain: true)]),
};

_Json _animatedDocument(_Offsets offsets) => _textData([
  _document(offsets),
  _document(offsets, size: 30, color: const [1, 0, 0], strokeWidth: 4),
]);

const _noOffsets = (size: 0.0, strokeWidth: 0.0, tracking: 0.0);

final _relatives = <String, (ValueDelegate Function(double), _Offsets)>{
  'strokeWidth': (
    (relative) => ValueDelegate.strokeWidth(_path, relative: relative),
    (size: 0, strokeWidth: 3, tracking: 0),
  ),
  'textTracking': (
    (relative) => ValueDelegate.textTracking(_path, relative: relative),
    (size: 0, strokeWidth: 0, tracking: 3),
  ),
  'textSize': (
    (relative) => ValueDelegate.textSize(_path, relative: relative),
    (size: 3, strokeWidth: 0, tracking: 0),
  ),
};

final _renderers =
    <(String, bool, LottieDelegates Function(List<ValueDelegate>))>[
      ('fonts', false, (values) => LottieDelegates(values: values)),
      ('glyphs', true, (values) => LottieDelegates(values: values)),
      (
        'textDirection',
        false,
        (values) =>
            LottieDelegates(values: values, textDirection: TextDirection.ltr),
      ),
    ];

const _progresses = [0.0, 0.2, 0.45, 0.6, 0.9];

void main() {
  for (var (renderer, glyphs, delegates) in _renderers) {
    LottieDrawable create(
      _Json text, [
      List<ValueDelegate> values = const [],
    ]) => LottieDrawable(
      _composition(text, glyphs: glyphs),
      delegates: delegates(values),
    );

    for (var (name, text, progress, expected) in [
      (
        'a fixed document',
        _files['a fixed document']!(_noOffsets),
        0.0,
        {
          'color': {_blue},
          'strokeColor': {_green},
          'strokeWidth': {2.0},
          'textTracking': {0.0},
          'textSize': {20.0},
        },
      ),
      (
        'the second keyframe of a document',
        _animatedDocument(_noOffsets),
        0.8,
        {
          'color': {_red},
          'strokeColor': {_green},
          'strokeWidth': {4.0},
          'textTracking': {0.0},
          'textSize': {30.0},
        },
      ),
      (
        'an animator on the first character',
        _files['a range animator']!(_noOffsets),
        0.0,
        {
          'color': {_yellow, _blue},
          'strokeColor': {_cyan, _green},
          'strokeWidth': {4.0, 2.0},
          'textTracking': {8.0},
          'textSize': {20.0},
        },
      ),
      (
        'a document without colors or stroke',
        _files['a document without colors or stroke']!(_noOffsets),
        0.0,
        {
          'color': {_transparent},
          'strokeColor': {_transparent},
          'strokeWidth': {0.0},
          'textTracking': {0.0},
          'textSize': {20.0},
        },
      ),
    ]) {
      test('The callbacks receive the values of $name, $renderer', () async {
        var received = <String, Set<Object?>>{};
        var drawable = create(
          text,
          _callbacks((name, info) {
            expect(info.endValue, info.startValue);
            (received[name] ??= {}).add(info.startValue);
          }),
        )..setProgress(progress);
        await _render(drawable);
        expect(received, expected);
      });
    }

    for (var MapEntry(key: name, value: file) in _files.entries) {
      test('The callbacks that return the value they receive draw $name as it '
          'is, $renderer', () async {
        var original = create(file(_noOffsets));
        var drawable = create(file(_noOffsets), _callbacks((_, _) {}));
        for (var progress in _progresses) {
          await _expectSame(drawable, original, progress);
        }
      });

      for (var MapEntry(key: property, value: (relative, offsets))
          in _relatives.entries) {
        test('A relative $property of zero draws $name as it is, '
            '$renderer', () async {
          var original = create(file(_noOffsets));
          var drawable = create(file(_noOffsets), [relative(0)]);
          for (var progress in _progresses) {
            await _expectSame(drawable, original, progress);
          }
        });

        test('A relative $property is added to the one of $name, '
            '$renderer', () async {
          var original = create(file(_noOffsets));
          var expected = create(file(offsets));
          var drawable = create(file(_noOffsets), [relative(3)]);
          for (var progress in _progresses) {
            await _expectSame(drawable, expected, progress);
            original.setProgress(progress);
            expect(
              listEquals(await _render(drawable), await _render(original)),
              isFalse,
            );
          }
        });
      }
    }
  }

  for (var (name, cache) in const [
    ('without a cache', null),
    ('with RenderCache.drawingCommands', RenderCache.drawingCommands),
    ('with RenderCache.raster', RenderCache.raster),
  ]) {
    for (var animated in [
      'an animated document',
      'an animated range animator',
    ]) {
      var file = _files[animated]!;
      for (var MapEntry(key: property, value: (relative, offsets))
          in _relatives.entries) {
        testWidgets('A Lottie widget follows $animated with a relative '
            '$property, $name', (tester) async {
          var actual = await _play(tester, file(_noOffsets), cache, [
            relative(3),
          ]);
          var expected = await _play(
            tester,
            file(offsets),
            cache,
            [],
            remounts: true,
          );
          for (var (i, frame) in actual.indexed) {
            expect(listEquals(frame, expected[i]), isTrue, reason: 'frame $i');
          }
        });
      }
    }
  }
}

/// A callback for each property of a text, that returns the value it receives.
List<ValueDelegate> _callbacks(
  void Function(String name, LottieFrameInfo<Object> info) onCall,
) {
  T Function(LottieFrameInfo<T>) callback<T extends Object>(String name) =>
      (info) {
        onCall(name, info);
        return info.startValue!;
      };
  return [
    ValueDelegate.color(_path, callback: callback('color')),
    ValueDelegate.strokeColor(_path, callback: callback('strokeColor')),
    ValueDelegate.strokeWidth(_path, callback: callback('strokeWidth')),
    ValueDelegate.textTracking(_path, callback: callback('textTracking')),
    ValueDelegate.textSize(_path, callback: callback('textSize')),
  ];
}

Future<void> _expectSame(
  LottieDrawable drawable,
  LottieDrawable expected,
  double progress,
) async {
  drawable.setProgress(progress);
  expected.setProgress(progress);
  expect(
    listEquals(await _render(drawable), await _render(expected)),
    isTrue,
    reason: 'at $progress',
  );
}

Future<Uint8List> _render(LottieDrawable drawable) async {
  var recorder = PictureRecorder();
  drawable.draw(Canvas(recorder), const Rect.fromLTWH(0, 0, 200, 100));
  return _bytes(await recorder.endRecording().toImage(200, 100));
}

Future<Uint8List> _bytes(Image image) async =>
    (await image.toByteData())!.buffer.asUint8List();

/// The frames of a widget that plays, then goes back. It stays mounted, unless
/// it [remounts] at each frame.
Future<List<Uint8List>> _play(
  WidgetTester tester,
  _Json text,
  RenderCache? cache,
  List<ValueDelegate> values, {
  bool remounts = false,
}) async {
  var composition = _composition(text);
  var delegates = LottieDelegates(values: values);
  var frames = <Uint8List>[];
  for (var progress in [..._progresses, 0.2]) {
    await tester.pumpWidget(
      Center(
        child: RepaintBoundary(
          child: Lottie(
            composition: composition,
            controller: AlwaysStoppedAnimation(progress),
            renderCache: cache,
            delegates: delegates,
          ),
        ),
      ),
    );
    var boundary = tester.renderObject<RenderRepaintBoundary>(
      find.ancestor(
        of: find.byType(Lottie),
        matching: find.byType(RepaintBoundary),
      ),
    );
    frames.add(
      (await tester.runAsync(() async => _bytes(await boundary.toImage())))!,
    );
    if (remounts) await tester.pumpWidget(const SizedBox());
  }
  await tester.pumpWidget(const SizedBox());
  return frames;
}

typedef _Offsets = ({double size, double strokeWidth, double tracking});

_Json _fixed(Object value) => {'a': 0, 'k': value};

_Json _animated(List<num> from, List<num> to) => {
  'a': 1,
  'k': [
    {
      't': 0,
      's': from,
      'e': to,
      'i': {'x': 0.7, 'y': 0.7},
      'o': {'x': 0.3, 'y': 0.3},
    },
    {'t': 60},
  ],
};

_Json _document(
  _Offsets offsets, {
  double size = 20,
  List<num> color = const [0, 0, 1],
  double strokeWidth = 2,
  bool isPlain = false,
}) => {
  's': size + offsets.size,
  'f': 'Ahem',
  't': 'AB',
  'j': 0,
  'tr': 50 + (offsets.tracking * 10).round(),
  'lh': 24,
  'ls': 0,
  if (!isPlain) ...{
    'fc': color,
    'sc': [0, 1, 0],
    'sw': strokeWidth + offsets.strokeWidth,
  } else if (offsets.strokeWidth != 0)
    'sw': offsets.strokeWidth,
  'of': true,
};

/// The [animator] applies to the character at [rangeStart], and its tracking to
/// the whole text.
_Json _textData(
  List<_Json> documents, {
  _Json? animator,
  int rangeStart = 0,
}) => {
  'd': {
    'k': [
      for (var (i, document) in documents.indexed) {'t': i * 30, 's': document},
    ],
  },
  'p': const <String, Object>{},
  'm': {
    'g': 1,
    'a': _fixed([0, 0]),
  },
  'a': [
    if (animator != null)
      {
        's': {
          't': 0,
          's': _fixed(rangeStart),
          'e': _fixed(rangeStart + 1),
          'r': 2,
        },
        'a': animator,
      },
  ],
};

LottieComposition _composition(_Json text, {bool glyphs = false}) =>
    LottieComposition.parseJsonBytes(
      utf8.encode(
        jsonEncode({
          'v': '5.5.7',
          'fr': 30,
          'ip': 0,
          'op': 60,
          'w': 200,
          'h': 100,
          'assets': const <Object>[],
          'fonts': {
            'list': [
              {
                'fName': 'Ahem',
                'fFamily': 'Ahem',
                'fStyle': 'Regular',
                'ascent': 75,
              },
            ],
          },
          if (glyphs) 'chars': [_glyph('A', 80), _glyph('B', 60)],
          'layers': [
            {
              'ty': 5,
              'nm': 'Text',
              'ind': 1,
              'ip': 0,
              'op': 60,
              'st': 0,
              'ks': {
                'p': _fixed([10, 60]),
              },
              't': text,
            },
          ],
        }),
      ),
    );

/// A rectangle as the outline of [character].
_Json _glyph(String character, double width) => {
  'ch': character,
  'size': 20,
  'style': 'Regular',
  'w': width,
  'fFamily': 'Ahem',
  'data': {
    'shapes': [
      {
        'ty': 'gr',
        'it': [
          {
            'ty': 'sh',
            'ks': _fixed({
              'c': true,
              'v': [
                [5, -70],
                [width - 5, -70],
                [width - 5, 0],
                [5, 0],
              ],
              'i': List.filled(4, [0, 0]),
              'o': List.filled(4, [0, 0]),
            }),
          },
        ],
      },
    ],
  },
};
