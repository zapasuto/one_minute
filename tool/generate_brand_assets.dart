import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:image/image.dart' as img;

const _size = 1024;

const _dark = _Rgba(0x22, 0x28, 0x31, 0xff);
const _yellow = _Rgba(0xff, 0xd5, 0x4f, 0xff);
const _orange = _Rgba(0xff, 0x8a, 0x00, 0xff);
const _red = _Rgba(0xff, 0x52, 0x52, 0xff);
const _white = _Rgba(0xff, 0xff, 0xff, 0xff);
const _transparent = _Rgba(0x00, 0x00, 0x00, 0x00);

void main() {
  final outputs = <_BrandAsset>[
    _BrandAsset(
      path: 'assets/branding/app_icon.png',
      background: _white,
      symbolScale: 1,
      monochrome: false,
      expectOpaque: true,
    ),
    _BrandAsset(
      path: 'assets/branding/app_icon_foreground.png',
      background: _transparent,
      symbolScale: 1,
      monochrome: false,
      expectOpaque: false,
    ),
    _BrandAsset(
      path: 'assets/branding/app_icon_monochrome.png',
      background: _transparent,
      symbolScale: 1,
      monochrome: true,
      expectOpaque: false,
    ),
    _BrandAsset(
      path: 'assets/branding/splash_icon.png',
      background: _transparent,
      symbolScale: 0.78,
      monochrome: false,
      expectOpaque: false,
    ),
  ];

  for (final output in outputs) {
    final pixels = _renderAsset(output);
    final image = img.Image.fromBytes(
      width: _size,
      height: _size,
      bytes: pixels.buffer,
      numChannels: 4,
      order: img.ChannelOrder.rgba,
    );
    final file = File(output.path);
    file.parent.createSync(recursive: true);
    file.writeAsBytesSync(img.encodePng(image, level: 6));
  }

  for (final output in outputs) {
    _verifyAsset(output);
  }
}

Uint8List _renderAsset(_BrandAsset asset) {
  final pixels = Uint8List(_size * _size * 4);
  for (var i = 0; i < pixels.length; i += 4) {
    pixels[i] = asset.background.r;
    pixels[i + 1] = asset.background.g;
    pixels[i + 2] = asset.background.b;
    pixels[i + 3] = asset.background.a;
  }

  _drawTimerRing(pixels, asset);
  _drawNumeralOne(pixels, asset);

  return pixels;
}

void _drawTimerRing(Uint8List pixels, _BrandAsset asset) {
  const center = _size / 2;
  const outer = 382.0;
  const inner = 300.0;
  final scaledOuter = outer * asset.symbolScale;
  final min = (center - scaledOuter).floor().clamp(0, _size - 1);
  final max = (center + scaledOuter).ceil().clamp(0, _size - 1);

  for (var y = min; y <= max; y++) {
    final dy = (y + 0.5 - center) / asset.symbolScale;
    final dy2 = dy * dy;
    for (var x = min; x <= max; x++) {
      final dx = (x + 0.5 - center) / asset.symbolScale;
      final distance2 = dx * dx + dy2;
      if (distance2 < inner * inner || distance2 > outer * outer) {
        continue;
      }
      if (!asset.monochrome && _isTickGap(dx, dy, distance2)) {
        _paint(pixels, x, y, asset.background);
        continue;
      }
      _paint(pixels, x, y, asset.monochrome ? _dark : _ringColor(dx, dy));
    }
  }
}

bool _isTickGap(double dx, double dy, double distance2) {
  if (distance2 < 316 * 316 || distance2 > 368 * 368) {
    return false;
  }

  final angle = (math.atan2(dy, dx) + math.pi * 2) % (math.pi * 2);
  for (var i = 0; i < 12; i++) {
    final tickAngle = -math.pi / 2 + i * math.pi / 6;
    final normalizedTick = (tickAngle + math.pi * 2) % (math.pi * 2);
    var diff = (angle - normalizedTick).abs();
    if (diff > math.pi) {
      diff = math.pi * 2 - diff;
    }

    final major = i % 3 == 0;
    final width = major ? 0.020 : 0.012;
    final innerDistance = major ? 316.0 : 338.0;
    if (diff < width && distance2 >= innerDistance * innerDistance) {
      return true;
    }
  }

  return false;
}

_Rgba _ringColor(double dx, double dy) {
  var t = math.atan2(dy, dx) + math.pi / 2;
  if (t < 0) {
    t += math.pi * 2;
  }
  t = t / (math.pi * 2);

  if (t < 0.55) {
    return _lerpColor(_yellow, _orange, t / 0.55);
  }
  if (t < 0.84) {
    return _lerpColor(_orange, _red, (t - 0.55) / 0.29);
  }
  return _lerpColor(_red, _yellow, (t - 0.84) / 0.16);
}

void _drawNumeralOne(Uint8List pixels, _BrandAsset asset) {
  const center = _size / 2;
  final minX = (center + (350 - center) * asset.symbolScale).floor().clamp(
    0,
    _size - 1,
  );
  final maxX = (center + (700 - center) * asset.symbolScale).ceil().clamp(
    0,
    _size - 1,
  );
  final minY = (center + (240 - center) * asset.symbolScale).floor().clamp(
    0,
    _size - 1,
  );
  final maxY = (center + (840 - center) * asset.symbolScale).ceil().clamp(
    0,
    _size - 1,
  );

  for (var y = minY; y <= maxY; y++) {
    final designY = (y + 0.5 - center) / asset.symbolScale + center;
    for (var x = minX; x <= maxX; x++) {
      final designX = (x + 0.5 - center) / asset.symbolScale + center;
      if (_isNumeralOne(designX, designY)) {
        _paint(pixels, x, y, _dark);
      }
    }
  }
}

bool _isNumeralOne(double x, double y) {
  final vertical = _roundedRectDistance(x, y, 532, 536, 136, 510, 54) <= 0;
  final topHook = _capsuleDistance(x, y, 432, 350, 532, 276, 44) <= 0;
  final base = _roundedRectDistance(x, y, 532, 754, 286, 108, 42) <= 0;
  final shoulder = _roundedRectDistance(x, y, 502, 328, 96, 76, 30) <= 0;

  return vertical || topHook || base || shoulder;
}

double _roundedRectDistance(
  double x,
  double y,
  double cx,
  double cy,
  double width,
  double height,
  double radius,
) {
  final qx = (x - cx).abs() - width / 2 + radius;
  final qy = (y - cy).abs() - height / 2 + radius;
  final outsideX = math.max(qx, 0.0);
  final outsideY = math.max(qy, 0.0);
  final outside = math.sqrt(outsideX * outsideX + outsideY * outsideY);
  final inside = math.min(math.max(qx, qy), 0.0);
  return outside + inside - radius;
}

double _capsuleDistance(
  double x,
  double y,
  double ax,
  double ay,
  double bx,
  double by,
  double radius,
) {
  final pax = x - ax;
  final pay = y - ay;
  final bax = bx - ax;
  final bay = by - ay;
  final h = ((pax * bax + pay * bay) / (bax * bax + bay * bay)).clamp(0.0, 1.0);
  final closestX = ax + bax * h;
  final closestY = ay + bay * h;
  final dx = x - closestX;
  final dy = y - closestY;
  return math.sqrt(dx * dx + dy * dy) - radius;
}

_Rgba _lerpColor(_Rgba a, _Rgba b, double t) {
  final clamped = t.clamp(0.0, 1.0);
  return _Rgba(
    (a.r + (b.r - a.r) * clamped).round(),
    (a.g + (b.g - a.g) * clamped).round(),
    (a.b + (b.b - a.b) * clamped).round(),
    (a.a + (b.a - a.a) * clamped).round(),
  );
}

void _paint(Uint8List pixels, int x, int y, _Rgba color) {
  final index = (y * _size + x) * 4;
  pixels[index] = color.r;
  pixels[index + 1] = color.g;
  pixels[index + 2] = color.b;
  pixels[index + 3] = color.a;
}

void _verifyAsset(_BrandAsset output) {
  final file = File(output.path);
  if (!file.existsSync()) {
    throw StateError('${output.path} was not generated.');
  }

  final image = img.decodePng(file.readAsBytesSync());
  if (image == null) {
    throw StateError('${output.path} is not a PNG.');
  }

  if (image.width != _size || image.height != _size) {
    throw StateError(
      '${output.path} must be ${_size}x$_size, '
      'but was ${image.width}x${image.height}.',
    );
  }

  var hasTransparentPixel = false;
  var hasVisiblePixel = false;

  final pixels = image.getRange(0, 0, image.width, image.height);
  while (pixels.moveNext()) {
    final pixel = pixels.current;
    if (pixel.a < pixel.maxChannelValue) {
      hasTransparentPixel = true;
    }
    if (pixel.a > 0) {
      hasVisiblePixel = true;
    }
  }

  if (output.expectOpaque && hasTransparentPixel) {
    throw StateError('${output.path} must be opaque.');
  }
  if (!output.expectOpaque && !hasTransparentPixel) {
    throw StateError('${output.path} must contain transparency.');
  }
  if (!hasVisiblePixel) {
    throw StateError('${output.path} must contain visible pixels.');
  }
}

class _BrandAsset {
  const _BrandAsset({
    required this.path,
    required this.background,
    required this.symbolScale,
    required this.monochrome,
    required this.expectOpaque,
  });

  final String path;
  final _Rgba background;
  final double symbolScale;
  final bool monochrome;
  final bool expectOpaque;
}

class _Rgba {
  const _Rgba(this.r, this.g, this.b, this.a);

  final int r;
  final int g;
  final int b;
  final int a;
}
