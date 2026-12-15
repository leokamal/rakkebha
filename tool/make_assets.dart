// Generates every sound and icon of the game from code, so the project ships no
// third-party art or audio. Run from the project root:
//
//     dart run tool/make_assets.dart          # everything
//     dart run tool/make_assets.dart store    # only the Google Play graphics
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

void main(List<String> args) {
  if (!args.contains('store')) {
    _makeSounds();
    _makeIcons();
  }
  _makeStoreGraphics();
}

// ---------------------------------------------------------------------------
// Sounds

const _rate = 22050;

/// A note: when it starts, how long it rings, its pitch (optionally sliding to
/// [endHz]) and how loud it is.
class _Note {
  const _Note(this.start, this.length, this.hz, {this.endHz, this.gain = 0.5});

  final double start;
  final double length;
  final double hz;
  final double? endHz;
  final double gain;
}

double _semitones(double hz, num steps) => hz * pow(2, steps / 12).toDouble();

void _makeSounds() {
  const c5 = 523.25;
  List<_Note> arpeggio(double base, List<int> steps, {double gap = 0.065}) => [
    for (var i = 0; i < steps.length; i++)
      _Note(i * gap, 0.32, _semitones(base, steps[i]), gain: 0.34),
  ];

  final sounds = <String, List<_Note>>{
    'pickup': [const _Note(0, 0.07, 620, endHz: 900, gain: 0.25)],
    'place': [
      const _Note(0, 0.12, 220, endHz: 110, gain: 0.8),
      const _Note(0, 0.03, 1300, endHz: 600, gain: 0.2),
    ],
    'clear1': arpeggio(c5, [0, 4, 7]),
    'clear2': arpeggio(_semitones(c5, 2), [0, 4, 7, 12]),
    'clear3': arpeggio(_semitones(c5, 4), [0, 4, 7, 12, 16]),
    'clear4': arpeggio(_semitones(c5, 7), [0, 4, 7, 12, 16, 19]),
    'allClear': arpeggio(c5, [0, 7, 12, 16, 19, 24, 19, 24], gap: 0.09),
    'gameOver': arpeggio(_semitones(c5, -5), [7, 3, 0, -5], gap: 0.17),
  };

  Directory('assets/sounds').createSync(recursive: true);
  for (final MapEntry(key: name, value: notes) in sounds.entries) {
    File('assets/sounds/$name.wav').writeAsBytesSync(_wav(_render(notes)));
  }
}

Float64List _render(List<_Note> notes) {
  final end = notes.map((n) => n.start + n.length).reduce(max);
  final samples = Float64List((end * _rate).ceil());
  for (final note in notes) {
    final first = (note.start * _rate).round();
    final count = (note.length * _rate).round();
    var phase = 0.0;
    for (var i = 0; i < count && first + i < samples.length; i++) {
      final t = i / count;
      final hz = note.hz + ((note.endHz ?? note.hz) - note.hz) * t;
      phase += 2 * pi * hz / _rate;
      // Quick attack, exponential tail, forced to zero at the end.
      final envelope = min(1.0, i / (_rate * 0.004)) * exp(-4 * t) * (1 - t);
      samples[first + i] +=
          (sin(phase) + 0.28 * sin(2 * phase)) * envelope * note.gain;
    }
  }
  return samples;
}

Uint8List _wav(Float64List samples) {
  final data = ByteData(44 + samples.length * 2);
  void text(int offset, String value) {
    for (var i = 0; i < value.length; i++) {
      data.setUint8(offset + i, value.codeUnitAt(i));
    }
  }

  text(0, 'RIFF');
  data.setUint32(4, 36 + samples.length * 2, Endian.little);
  text(8, 'WAVE');
  text(12, 'fmt ');
  data
    ..setUint32(16, 16, Endian.little)
    ..setUint16(20, 1, Endian.little) // PCM
    ..setUint16(22, 1, Endian.little) // mono
    ..setUint32(24, _rate, Endian.little)
    ..setUint32(28, _rate * 2, Endian.little)
    ..setUint16(32, 2, Endian.little)
    ..setUint16(34, 16, Endian.little);
  text(36, 'data');
  data.setUint32(40, samples.length * 2, Endian.little);
  for (var i = 0; i < samples.length; i++) {
    data.setInt16(
      44 + i * 2,
      (samples[i].clamp(-1.0, 1.0) * 32767).round(),
      Endian.little,
    );
  }
  return data.buffer.asUint8List();
}

// ---------------------------------------------------------------------------
// Icons

typedef _Rgb = (int, int, int);

const _top = (0x1B, 0x6B, 0x78);
const _bottom = (0x0A, 0x22, 0x30);
const _coral = (0xFF, 0x5D, 0x5D);
const _saffron = (0xFF, 0xD2, 0x3F);
const _mint = (0x53, 0xD8, 0x6A);
const _sky = (0x32, 0xC5, 0xE8);

/// 3x3 cluster of interlocking pieces.
const _cluster = [
  [_coral, _saffron, _saffron],
  [_coral, _coral, _sky],
  [_mint, _sky, _sky],
];

enum _Backdrop { none, rounded, full }

class _Canvas {
  _Canvas(int size) : this.rect(size, size);

  _Canvas.rect(this.width, this.height)
    : rgba = Uint8List(width * height * 4);

  final int width;
  final int height;
  final Uint8List rgba;

  /// Fills a rounded rectangle with anti-aliased edges. [color] receives the
  /// vertical position inside the rectangle, 0 at the top and 1 at the bottom.
  void roundRect(
    double left,
    double top,
    double width,
    double height,
    double radius,
    _Rgb Function(double v) color, {
    double opacity = 1,
  }) {
    final cx = left + width / 2;
    final cy = top + height / 2;
    final y0 = max(0, top.floor() - 1);
    final y1 = min(this.height, (top + height).ceil() + 1);
    final x0 = max(0, left.floor() - 1);
    final x1 = min(this.width, (left + width).ceil() + 1);
    for (var y = y0; y < y1; y++) {
      final rgb = color(((y + 0.5 - top) / height).clamp(0.0, 1.0));
      for (var x = x0; x < x1; x++) {
        final dx = (x + 0.5 - cx).abs() - (width / 2 - radius);
        final dy = (y + 0.5 - cy).abs() - (height / 2 - radius);
        final outside = sqrt(pow(max(dx, 0), 2) + pow(max(dy, 0), 2));
        final distance = outside + min(max(dx, dy), 0) - radius;
        final alpha = (0.5 - distance).clamp(0.0, 1.0) * opacity;
        if (alpha > 0) _blend(x, y, rgb, alpha);
      }
    }
  }

  void _blend(int x, int y, _Rgb rgb, double alpha) {
    final i = (y * width + x) * 4;
    final under = rgba[i + 3] / 255;
    final out = alpha + under * (1 - alpha);
    final source = [rgb.$1, rgb.$2, rgb.$3];
    for (var k = 0; k < 3; k++) {
      rgba[i +
          k] = ((source[k] * alpha + rgba[i + k] * under * (1 - alpha)) / out)
          .round();
    }
    rgba[i + 3] = (out * 255).round();
  }
}

_Rgb _mix(_Rgb a, _Rgb b, double t) => (
  (a.$1 + (b.$1 - a.$1) * t).round(),
  (a.$2 + (b.$2 - a.$2) * t).round(),
  (a.$3 + (b.$3 - a.$3) * t).round(),
);

/// [content] is the width of the block cluster as a share of the icon.
_Canvas _icon(int size, _Backdrop backdrop, {double content = 0.68}) {
  final canvas = _Canvas(size);
  final s = size.toDouble();
  if (backdrop != _Backdrop.none) {
    canvas.roundRect(
      0,
      0,
      s,
      s,
      backdrop == _Backdrop.rounded ? s * 0.22 : 0,
      (v) => _mix(_top, _bottom, v),
    );
  }

  final cell = s * content / 3;
  final origin = (s - cell * 3) / 2;
  _drawCluster(canvas, origin, origin, cell);
  return canvas;
}

const _white = (255, 255, 255);
const _black = (0, 0, 0);

/// Draws one glossy block in the square whose top left corner is ([left],
/// [top]) and whose side is [cell].
void _drawBlock(
  _Canvas canvas,
  double left,
  double top,
  double cell,
  _Rgb color, {
  double opacity = 1,
}) {
  final x = left + cell * 0.035;
  final y = top + cell * 0.035;
  final side = cell * 0.93;
  canvas
    ..roundRect(
      x,
      y,
      side,
      side,
      side * 0.2,
      (_) => _mix(color, _black, 0.32),
      opacity: opacity,
    )
    ..roundRect(
      x + side * 0.06,
      y + side * 0.04,
      side * 0.88,
      side * 0.83,
      side * 0.16,
      (v) => _mix(_mix(color, _white, 0.3), color, v),
      opacity: opacity,
    )
    ..roundRect(
      x + side * 0.18,
      y + side * 0.13,
      side * 0.3,
      side * 0.12,
      side * 0.06,
      (_) => _white,
      opacity: 0.55 * opacity,
    );
}

/// The 3x3 cluster of interlocking pieces, [cell] pixels per block.
void _drawCluster(_Canvas canvas, double left, double top, double cell) {
  for (var r = 0; r < 3; r++) {
    for (var c = 0; c < 3; c++) {
      _drawBlock(canvas, left + c * cell, top + r * cell, cell, _cluster[r][c]);
    }
  }
}

void _write(String path, _Canvas canvas, {bool alpha = true}) {
  File(path)
    ..createSync(recursive: true)
    ..writeAsBytesSync(_png(canvas, alpha: alpha));
}

void _makeIcons() {
  const densities = {
    'mdpi': 1.0,
    'hdpi': 1.5,
    'xhdpi': 2.0,
    'xxhdpi': 3.0,
    'xxxhdpi': 4.0,
  };
  const res = 'android/app/src/main/res';
  for (final MapEntry(key: name, value: scale) in densities.entries) {
    _write(
      '$res/mipmap-$name/ic_launcher.png',
      _icon((48 * scale).round(), _Backdrop.rounded),
    );
    // Adaptive icon layer: 108dp, of which launchers may mask all but 66dp.
    _write(
      '$res/mipmap-$name/ic_launcher_foreground.png',
      _icon((108 * scale).round(), _Backdrop.none, content: 0.48),
    );
  }

  // iOS icons must be opaque; the file name gives the size.
  final ios = Directory('ios/Runner/Assets.xcassets/AppIcon.appiconset');
  final pattern = RegExp(r'Icon-App-([\d.]+)x[\d.]+@(\d)x\.png$');
  for (final file in ios.listSync().whereType<File>()) {
    final match = pattern.firstMatch(file.path);
    if (match == null) continue;
    final size = (double.parse(match[1]!) * int.parse(match[2]!)).round();
    _write(file.path, _icon(size, _Backdrop.full), alpha: false);
  }

  for (final size in [192, 512]) {
    _write('web/icons/Icon-$size.png', _icon(size, _Backdrop.rounded));
    _write(
      'web/icons/Icon-maskable-$size.png',
      _icon(size, _Backdrop.full, content: 0.56),
    );
  }
  _write('web/favicon.png', _icon(32, _Backdrop.rounded, content: 0.8));
}

// ---------------------------------------------------------------------------
// Google Play listing graphics (written to store/, never bundled in the app)

void _makeStoreGraphics() {
  // Hi-res icon: 512x512, 32-bit PNG, full square (Play rounds the corners).
  _write('store/icon-512.png', _icon(512, _Backdrop.full));

  // Feature graphic: exactly 1024x500, 24-bit PNG without transparency.
  const width = 1024;
  const height = 500;
  final canvas = _Canvas.rect(width, height)
    ..roundRect(
      0,
      0,
      width.toDouble(),
      height.toDouble(),
      0,
      (v) => _mix(_top, _bottom, v),
    );

  // A faint 8-row board behind the pieces. Rows are 62.5px, so 16 columns.
  const board = 62.5;
  for (var r = 0; r < 8; r++) {
    for (var c = 0; c < 16; c++) {
      canvas.roundRect(
        c * board + 3,
        r * board + 3,
        board - 6,
        board - 6,
        board * 0.16,
        (_) => _white,
        opacity: 0.055,
      );
    }
  }

  // A few cleared-line blocks scattered around the hero cluster.
  const scattered = [
    (1, 1, _saffron),
    (2, 5, _sky),
    (0, 6, _mint),
    (13, 1, _coral),
    (14, 5, _mint),
    (12, 6, _saffron),
    (15, 3, _sky),
    (0, 3, _coral),
  ];
  for (final (c, r, color) in scattered) {
    _drawBlock(canvas, c * board, r * board, board, color, opacity: 0.85);
  }

  // The hero cluster, centred.
  const cell = 138.0;
  _drawCluster(canvas, (width - cell * 3) / 2, (height - cell * 3) / 2, cell);
  _write('store/feature-graphic.png', canvas, alpha: false);
}

Uint8List _png(_Canvas canvas, {required bool alpha}) {
  final width = canvas.width;
  final height = canvas.height;
  final channels = alpha ? 4 : 3;
  final raw = Uint8List(height * (width * channels + 1));
  var out = 0;
  for (var y = 0; y < height; y++) {
    raw[out++] = 0; // no filter
    for (var x = 0; x < width; x++) {
      for (var k = 0; k < channels; k++) {
        raw[out++] = canvas.rgba[(y * width + x) * 4 + k];
      }
    }
  }

  final header = ByteData(13)
    ..setUint32(0, width)
    ..setUint32(4, height)
    ..setUint8(8, 8)
    ..setUint8(9, alpha ? 6 : 2);

  final bytes = BytesBuilder()..add([137, 80, 78, 71, 13, 10, 26, 10]);
  void chunk(String type, List<int> data) {
    final body = [...type.codeUnits, ...data];
    bytes
      ..add((ByteData(4)..setUint32(0, data.length)).buffer.asUint8List())
      ..add(body)
      ..add((ByteData(4)..setUint32(0, _crc(body))).buffer.asUint8List());
  }

  chunk('IHDR', header.buffer.asUint8List());
  chunk('IDAT', zlib.encode(raw));
  chunk('IEND', const []);
  return bytes.toBytes();
}

int _crc(List<int> data) {
  var crc = 0xFFFFFFFF;
  for (final byte in data) {
    crc ^= byte;
    for (var i = 0; i < 8; i++) {
      crc = (crc & 1) == 1 ? (crc >> 1) ^ 0xEDB88320 : crc >> 1;
    }
  }
  return crc ^ 0xFFFFFFFF;
}
