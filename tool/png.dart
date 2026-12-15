import 'dart:io';
import 'dart:typed_data';

/// Encodes [rgba] (`width * height * 4` bytes, row by row) as a PNG.
///
/// With [alpha] the file is a 32-bit PNG; without it the alpha channel is
/// dropped and the file is a 24-bit PNG, which is what Google Play wants for
/// screenshots and the feature graphic.
Uint8List encodePng(
  int width,
  int height,
  Uint8List rgba, {
  required bool alpha,
}) {
  final channels = alpha ? 4 : 3;
  final raw = Uint8List(height * (width * channels + 1));
  var out = 0;
  for (var y = 0; y < height; y++) {
    raw[out++] = 0; // no filter
    for (var x = 0; x < width; x++) {
      for (var k = 0; k < channels; k++) {
        raw[out++] = rgba[(y * width + x) * 4 + k];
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
