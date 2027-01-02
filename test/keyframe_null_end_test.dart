import 'dart:convert';
import 'dart:typed_data';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:lottie/lottie.dart';

typedef _Json = Map<String, Object?>;

_Json _value(Object? k) => {'a': 0, 'k': k};

_Json _rect({_Json? position, _Json? size}) => {
  'ty': 'rc',
  'p': position ?? _value([50, 50]),
  's': size ?? _value([20, 20]),
  'r': _value(0),
};

_Json _fill([_Json? color]) => {
  'ty': 'fl',
  'c': color ?? _value([1, 0, 0, 1]),
  'o': _value(100),
};

_Json _layer(int type, _Json content, {_Json transform = const {}}) => {
  'ty': type,
  'ip': 0,
  'op': 60,
  'st': 0,
  'ks': transform,
  ...content,
};

_Json _shapes(
  List<_Json> shapes, {
  _Json transform = const {},
  _Json other = const {},
}) =>
    _composition(_layer(4, {'shapes': shapes, ...other}, transform: transform));

_Json _composition(_Json layer, {_Json other = const {}}) => {
  'v': '5.5.7',
  'fr': 30,
  'ip': 0,
  'op': 60,
  'w': 100,
  'h': 100,
  'layers': [layer],
  ...other,
};

List<Object?> _square(num margin) => [
  {
    'c': true,
    'v': [
      [margin, margin],
      [100 - margin, margin],
      [100 - margin, 100 - margin],
      [margin, 100 - margin],
    ],
    'i': List.filled(4, [0, 0]),
    'o': List.filled(4, [0, 0]),
  },
];

_Json _text(String text) => {
  's': 20,
  'f': 'Font',
  't': text,
  'j': 0,
  'tr': 0,
  'lh': 24,
  'ls': 0,
  'fc': [1, 0, 0],
};

/// The animations of a property, each with its values at three keyframes.
final _animations =
    <String, (_Json Function(_Json property), List<Object> values)>{
      'a rotation': (
        (property) => _shapes(
          [
            _rect(position: _value([20, 0])),
            _fill(),
          ],
          transform: {
            'p': _value([50, 50]),
            'r': property,
          },
        ),
        [
          [0],
          [90],
          [45],
        ],
      ),
      'an opacity': (
        (property) => _shapes([_rect(), _fill()], transform: {'o': property}),
        [
          [100],
          [20],
          [60],
        ],
      ),
      'a scale': (
        (property) => _shapes([_rect(), _fill()], transform: {'s': property}),
        [
          [50, 50],
          [120, 80],
          [30, 30],
        ],
      ),
      'a position': (
        (property) => _shapes(
          [
            _rect(position: _value([0, 0])),
            _fill(),
          ],
          transform: {'p': property},
        ),
        [
          [20, 20],
          [80, 70],
          [40, 80],
        ],
      ),
      'an anchor point': (
        (property) => _shapes(
          [
            _rect(position: _value([70, 50])),
            _fill(),
          ],
          transform: {'a': property},
        ),
        [
          [0, 0],
          [30, 20],
          [10, 30],
        ],
      ),
      'the x of a split position': (
        (property) => _shapes(
          [
            _rect(position: _value([0, 0])),
            _fill(),
          ],
          transform: {
            'p': {'s': true, 'x': property, 'y': _value(50)},
          },
        ),
        [
          [20],
          [80],
          [40],
        ],
      ),
      'the position of a rectangle': (
        (property) => _shapes([_rect(position: property), _fill()]),
        [
          [20, 20],
          [80, 70],
          [40, 80],
        ],
      ),
      'the size of a rectangle': (
        (property) => _shapes([_rect(size: property), _fill()]),
        [
          [20, 20],
          [60, 40],
          [30, 70],
        ],
      ),
      'a color': (
        (property) => _shapes([_rect(), _fill(property)]),
        [
          [1, 0, 0, 1],
          [0, 0, 1, 1],
          [0, 1, 0, 1],
        ],
      ),
      'the color of a Fill effect': (
        (property) => _shapes(
          [_rect(), _fill()],
          other: {
            'ef': [
              {
                'ty': 21,
                'ef': [
                  for (var i = 0; i < 7; i++)
                    {
                      'v': switch (i) {
                        2 => property,
                        6 => _value(1),
                        _ => _value(0),
                      },
                    },
                ],
              },
            ],
          },
        ),
        [
          [1, 1, 0, 1],
          [0, 0, 1, 1],
          [0, 1, 0, 1],
        ],
      ),
      'the orientation of a 3D layer': (
        (property) => _shapes(
          [
            _rect(position: _value([20, 0])),
            _fill(),
          ],
          transform: {
            'p': _value([50, 50, 0]),
            'rx': _value(0),
            'or': property,
          },
        ),
        [
          [0, 0, 0],
          [0, 0, 90],
          [0, 0, 45],
        ],
      ),
      'a gradient': (
        (property) => _shapes([
          _rect(size: _value([80, 80])),
          {
            'ty': 'gf',
            'o': _value(100),
            'g': {'p': 2, 'k': property},
            's': _value([10, 50]),
            'e': _value([90, 50]),
            't': 1,
          },
        ]),
        [
          [0, 1, 0, 0, 1, 1, 0, 0],
          [0, 0, 0, 1, 1, 0, 1, 1],
          [0, 1, 0, 1, 1, 1, 0, 1],
        ],
      ),
      'a path': (
        (property) => _shapes([
          {'ty': 'sh', 'ks': property},
          _fill(),
        ]),
        [_square(30), _square(10), _square(40)],
      ),
      'the path of a mask': (
        (property) => _shapes(
          [
            _rect(size: _value([90, 90])),
            _fill(),
          ],
          other: {
            'hasMask': true,
            'masksProperties': [
              {'inv': false, 'mode': 'a', 'pt': property, 'o': _value(100)},
            ],
          },
        ),
        [_square(30), _square(10), _square(40)],
      ),
      'a time remapping': (
        (property) => _composition(
          _layer(0, {'refId': 'comp', 'w': 100, 'h': 100, 'tm': property}),
          other: {
            'assets': [
              {
                'id': 'comp',
                'layers': [
                  _layer(
                    4,
                    {
                      'shapes': [_rect(), _fill()],
                    },
                    transform: {
                      'r': {
                        'a': 1,
                        'k': [
                          {
                            't': 0,
                            's': [0],
                          },
                          {
                            't': 60,
                            's': [45],
                          },
                        ],
                      },
                    },
                  ),
                ],
              },
            ],
          },
        ),
        [
          [0],
          [1.9],
          [0.5],
        ],
      ),
      'a text': (
        (property) => _composition(
          _layer(
            5,
            {
              't': {'d': property, 'p': <String, Object?>{}, 'a': <Object?>[]},
            },
            transform: {
              'p': _value([5, 60]),
            },
          ),
          other: {
            'fonts': {
              'list': [
                {
                  'fName': 'Font',
                  'fFamily': 'Font',
                  'fStyle': 'Regular',
                  'ascent': 75,
                },
              ],
            },
          },
        ),
        [_text('M'), _text('MMM'), _text('MM')],
      ),
    };

_Json _keyframes(List<Object> values, _Json other) => {
  'a': 1,
  'k': [
    for (var (i, value) in values.indexed) {'t': i * 20, 's': value, ...other},
  ],
};

Future<Uint8List> _render(LottieDrawable drawable, int frame) async {
  drawable.setProgress(frame / 60);
  var recorder = PictureRecorder();
  drawable.draw(Canvas(recorder), const Rect.fromLTWH(0, 0, 100, 100));
  var image = await recorder.endRecording().toImage(100, 100);
  var bytes = (await image.toByteData())!.buffer.asUint8List();
  image.dispose();
  return bytes;
}

Future<List<Uint8List>> _frames(_Json json) async {
  var composition = await LottieComposition.fromBytes(
    utf8.encode(jsonEncode(json)),
  );
  var drawable = LottieDrawable(composition);
  return [
    for (var frame in [0, 10, 20, 30, 40, 50]) await _render(drawable, frame),
  ];
}

Color _colorAt(Uint8List pixels, int x, int y) {
  var i = (y * 100 + x) * 4;
  return Color.fromARGB(pixels[i + 3], pixels[i], pixels[i + 1], pixels[i + 2]);
}

void main() {
  for (var MapEntry(key: name, value: (animation, values))
      in _animations.entries) {
    for (var (description, other) in [
      ('', <String, Object?>{}),
      (' that holds its value', {'h': 1}),
    ]) {
      test(
        'A null end value is like no end value in $name$description',
        () async {
          var expected = await _frames(animation(_keyframes(values, other)));
          expect(expected[2], isNot(expected[0]));

          var actual = await _frames(
            animation(_keyframes(values, {...other, 'e': null})),
          );
          for (var i = 0; i < expected.length; i++) {
            expect(actual[i], expected[i], reason: 'frame ${i * 10}');
          }
        },
      );
    }
  }

  test('A position with a null end value moves to the next keyframe', () async {
    var (animation, values) = _animations['a position']!;
    var frames = await _frames(animation(_keyframes(values, {'e': null})));

    for (var (i, (x, y)) in [
      (20, 20),
      (50, 45),
      (80, 70),
      (60, 75),
      (40, 80),
      (40, 80),
    ].indexed) {
      expect(
        _colorAt(frames[i], x, y),
        const Color(0xffff0000),
        reason: 'frame ${i * 10}',
      );
    }
  });
}
