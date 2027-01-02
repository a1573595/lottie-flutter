import 'dart:convert';
import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lottie/lottie.dart';

typedef _Json = Map<String, Object>;

const _fillPath = ['Layer', 'Group', 'Fill'];
const _red = ColorFilter.mode(Color(0xffff0000), BlendMode.srcIn);
const _area = Rect.fromLTWH(0, 0, 100, 100);

void main() {
  for (var (name, effects, delegates) in [
    ('a blur', [_blur], <ValueDelegate>[]),
    ('a shadow', [_shadow], <ValueDelegate>[]),
    ('a Fill effect', [_fillEffect], <ValueDelegate>[]),
    (
      'a blur delegate',
      <_Json>[],
      [
        ValueDelegate.blurRadius(const ['Layer'], value: 3),
      ],
    ),
  ]) {
    group('On a fill with $name', () {
      var composition = _composition(effects);

      LottieDelegates withFilter(ValueDelegate<ColorFilter>? filter) =>
          LottieDelegates(values: [...delegates, ?filter]);

      LottieDrawable create([ValueDelegate<ColorFilter>? filter]) =>
          LottieDrawable(composition, delegates: withFilter(filter))
            ..setProgress(0);

      for (var (kind, filter) in [
        ('value', () => ValueDelegate.colorFilter(_fillPath, value: _red)),
        (
          'callback',
          () => ValueDelegate.colorFilter(_fillPath, callback: (_) => _red),
        ),
      ]) {
        test('a color filter $kind that is removed leaves no trace', () async {
          var drawable = create(filter());
          await _render(drawable);
          drawable.delegates = withFilter(null);
          await _expectSame(drawable, create());
        });

        test('a color filter $kind can be set again', () async {
          var drawable = create(filter());
          drawable.delegates = withFilter(null);
          await _render(drawable);
          drawable.delegates = withFilter(filter());
          await _expectSame(drawable, create(filter()));
          // The Fill effect covers the color filter.
          expect(
            listEquals(await _render(drawable), await _render(create())),
            effects.contains(_fillEffect),
          );
        });
      }

      test('a color filter without a value has no effect', () async {
        await _expectSame(
          create(ValueDelegate.colorFilter(_fillPath)),
          create(),
        );
      });
    });
  }
}

Future<void> _expectSame(LottieDrawable actual, LottieDrawable expected) async {
  expect(_buffers(actual), _buffers(expected));
  expect(listEquals(await _render(actual), await _render(expected)), isTrue);
}

int _buffers(LottieDrawable drawable) {
  var canvas = _BufferCountingCanvas();
  drawable.draw(canvas, _area);
  return canvas.buffers;
}

class _BufferCountingCanvas extends TestRecordingCanvas {
  int get buffers =>
      invocations.where((i) => i.invocation.memberName == #saveLayer).length;

  @override
  Rect getLocalClipBounds() => _area;
}

Future<Uint8List> _render(LottieDrawable drawable) async {
  var recorder = PictureRecorder();
  drawable.draw(Canvas(recorder), _area);
  var image = await recorder.endRecording().toImage(100, 100);
  return (await image.toByteData())!.buffer.asUint8List();
}

_Json _fixed(Object value) => {'a': 0, 'k': value};

final _blur = <String, Object>{
  'ty': 29,
  'nm': 'Gaussian Blur',
  'en': 1,
  'ef': [
    {'ty': 0, 'nm': 'Blurriness', 'v': _fixed(12)},
    {'ty': 7, 'nm': 'Blur Dimensions', 'v': _fixed(1)},
    {'ty': 7, 'nm': 'Repeat Edge Pixels', 'v': _fixed(0)},
  ],
};

final _shadow = <String, Object>{
  'ty': 25,
  'nm': 'Drop Shadow',
  'en': 1,
  'ef': [
    {
      'ty': 2,
      'nm': 'Shadow Color',
      'v': _fixed([0, 0, 0, 1]),
    },
    {'ty': 0, 'nm': 'Opacity', 'v': _fixed(200)},
    {'ty': 1, 'nm': 'Direction', 'v': _fixed(135)},
    {'ty': 0, 'nm': 'Distance', 'v': _fixed(8)},
    {'ty': 0, 'nm': 'Softness', 'v': _fixed(10)},
    {'ty': 7, 'nm': 'Shadow Only', 'v': _fixed(0)},
  ],
};

final _fillEffect = <String, Object>{
  'ty': 21,
  'nm': 'Fill',
  'en': 1,
  'ef': [
    {'ty': 10, 'nm': 'Fill Mask', 'v': _fixed(0)},
    {'ty': 7, 'nm': 'All Masks', 'v': _fixed(0)},
    {
      'ty': 2,
      'nm': 'Color',
      'v': _fixed([0, 1, 0, 1]),
    },
    {'ty': 7, 'nm': 'Invert', 'v': _fixed(0)},
    {'ty': 0, 'nm': 'Horizontal Feather', 'v': _fixed(0)},
    {'ty': 0, 'nm': 'Vertical Feather', 'v': _fixed(0)},
    {'ty': 0, 'nm': 'Opacity', 'v': _fixed(1)},
  ],
};

LottieComposition _composition(List<_Json> effects) =>
    LottieComposition.parseJsonBytes(
      utf8.encode(
        jsonEncode({
          'v': '5.7.0',
          'fr': 30,
          'ip': 0,
          'op': 60,
          'w': 100,
          'h': 100,
          'assets': <Object>[],
          'layers': [
            {
              'ty': 4,
              'nm': 'Layer',
              'ind': 1,
              'ip': 0,
              'op': 60,
              'ks': {'r': _fixed(20)},
              'ef': effects,
              'shapes': [
                {
                  'ty': 'gr',
                  'nm': 'Group',
                  'it': [
                    {
                      'ty': 'rc',
                      'd': 1,
                      'p': _fixed([60, 30]),
                      's': _fixed([30, 20]),
                      'r': _fixed(0),
                    },
                    {
                      'ty': 'fl',
                      'nm': 'Fill',
                      'c': _fixed([0, 0, 1, 1]),
                      'o': _fixed(100),
                    },
                    {'ty': 'tr'},
                  ],
                },
              ],
            },
          ],
        }),
      ),
    );
