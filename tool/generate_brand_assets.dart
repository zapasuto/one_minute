import 'dart:io';

import 'package:image/image.dart' as img;

const _size = 1024;
const _sourcePath = 'assets/branding/app_icon_source.png';
const _appIconPath = 'assets/branding/app_icon.png';
const _foregroundPath = 'assets/branding/app_icon_foreground.png';
const _monochromePath = 'assets/branding/app_icon_monochrome.png';
const _splashPath = 'assets/branding/splash_icon.png';

final _transparent = img.ColorRgba8(0x00, 0x00, 0x00, 0x00);
final _monochromeColor = img.ColorRgba8(0x22, 0x28, 0x31, 0xff);

void main() {
  final sourceFile = File(_sourcePath);
  final source = img.decodePng(sourceFile.readAsBytesSync());
  if (source == null) {
    throw StateError('$_sourcePath is not a valid PNG.');
  }

  final squareSource = _asSquare1024(source);

  _writeImage(_appIconPath, squareSource);
  _writeImage(_foregroundPath, _centeredOnTransparent(squareSource, 840));
  _writeImage(_monochromePath, _monochromeFrom(squareSource, 840));
  _writeImage(_splashPath, _centeredOnTransparent(squareSource, 704));

  _verifyImage(_appIconPath, expectTransparency: false);
  _verifyImage(_foregroundPath, expectTransparency: true);
  _verifyImage(_monochromePath, expectTransparency: true);
  _verifyImage(_splashPath, expectTransparency: true);
}

img.Image _asSquare1024(img.Image source) {
  if (source.width == _size && source.height == _size) {
    return source;
  }

  return img.copyResize(
    source,
    width: _size,
    height: _size,
    interpolation: img.Interpolation.average,
  );
}

img.Image _centeredOnTransparent(img.Image source, int visibleSize) {
  final canvas = img.Image(width: _size, height: _size, numChannels: 4);
  img.fill(canvas, color: _transparent);

  final resized = img.copyResize(
    source,
    width: visibleSize,
    height: visibleSize,
    interpolation: img.Interpolation.average,
  );

  img.compositeImage(
    canvas,
    resized,
    dstX: (_size - visibleSize) ~/ 2,
    dstY: (_size - visibleSize) ~/ 2,
  );

  return canvas;
}

img.Image _monochromeFrom(img.Image source, int visibleSize) {
  final resized = img.copyResize(
    source,
    width: visibleSize,
    height: visibleSize,
    interpolation: img.Interpolation.average,
  );
  final canvas = img.Image(width: _size, height: _size, numChannels: 4);
  img.fill(canvas, color: _transparent);

  final offset = (_size - visibleSize) ~/ 2;
  for (final pixel in resized) {
    if (_isMeaningfulBrandPixel(pixel)) {
      canvas.setPixelRgba(
        offset + pixel.x,
        offset + pixel.y,
        _monochromeColor.r.toInt(),
        _monochromeColor.g.toInt(),
        _monochromeColor.b.toInt(),
        _monochromeColor.a.toInt(),
      );
    }
  }

  return canvas;
}

bool _isMeaningfulBrandPixel(img.Pixel pixel) {
  if (pixel.aNormalized < 0.2) {
    return false;
  }

  final r = pixel.rNormalized;
  final g = pixel.gNormalized;
  final b = pixel.bNormalized;
  final maxChannel = [r, g, b].reduce((a, b) => a > b ? a : b);
  final minChannel = [r, g, b].reduce((a, b) => a < b ? a : b);
  final saturation = maxChannel - minChannel;
  final luminance = 0.2126 * r + 0.7152 * g + 0.0722 * b;

  return saturation > 0.08 || luminance < 0.88;
}

void _writeImage(String path, img.Image image) {
  final file = File(path);
  file.parent.createSync(recursive: true);
  file.writeAsBytesSync(img.encodePng(image, level: 6));
}

void _verifyImage(String path, {required bool expectTransparency}) {
  final file = File(path);
  if (!file.existsSync()) {
    throw StateError('$path was not generated.');
  }

  final image = img.decodePng(file.readAsBytesSync());
  if (image == null) {
    throw StateError('$path is not a valid PNG.');
  }
  if (image.width != _size || image.height != _size) {
    throw StateError('$path must be ${_size}x$_size.');
  }

  var hasTransparentPixel = false;
  var hasVisiblePixel = false;
  for (final pixel in image) {
    if (pixel.a < pixel.maxChannelValue) {
      hasTransparentPixel = true;
    }
    if (pixel.a > 0) {
      hasVisiblePixel = true;
    }
  }

  if (expectTransparency && !hasTransparentPixel) {
    throw StateError('$path must contain transparent padding.');
  }
  if (!expectTransparency && hasTransparentPixel) {
    throw StateError('$path must be opaque.');
  }
  if (!hasVisiblePixel) {
    throw StateError('$path must contain visible pixels.');
  }
}
