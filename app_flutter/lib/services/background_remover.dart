import 'dart:isolate';
import 'dart:typed_data';

import 'package:image/image.dart' as img;

/// Quita el fondo uniforme de una foto de la moto y devuelve un PNG con
/// transparencia, o `null` si no se pudo (formato no soportado, imagen sin
/// fondo claro...).
///
/// Corre en un isolate aparte para no congelar la interfaz, y reduce la imagen
/// a [maxSide] px: con fotos de 12 MP el algoritmo anterior usaba cientos de MB
/// en el hilo principal, y iOS puede cerrar la app por memoria.
Future<Uint8List?> removeBackgroundPng(
  Uint8List encoded, {
  int maxSide = 1024,
}) => Isolate.run(() => removeBackgroundSync(encoded, maxSide: maxSide));

const _floodThreshold = 80;
const _islandThreshold = 40;

Uint8List? removeBackgroundSync(Uint8List encoded, {int maxSide = 1024}) {
  var image = img.decodeImage(encoded);
  if (image == null) return null;

  if (image.width > maxSide || image.height > maxSide) {
    image = image.width >= image.height
        ? img.copyResize(image, width: maxSide)
        : img.copyResize(image, height: maxSide);
  }

  final w = image.width;
  final h = image.height;
  final n = w * h;
  if (n == 0) return null;

  // Bytes RGBA planos (las JPEG vienen sin canal alfa).
  final rgba = Uint8List.fromList(
    image.convert(numChannels: 4).getBytes(order: img.ChannelOrder.rgba),
  );
  if (rgba.length != n * 4) return null;

  // Color de fondo: promedio de las 4 esquinas.
  final corners = [0, w - 1, (h - 1) * w, n - 1];
  var br = 0, bg = 0, bb = 0;
  for (final c in corners) {
    br += rgba[c * 4];
    bg += rgba[c * 4 + 1];
    bb += rgba[c * 4 + 2];
  }
  br ~/= 4;
  bg ~/= 4;
  bb ~/= 4;

  int distance(int i) =>
      (rgba[i * 4] - br).abs() +
      (rgba[i * 4 + 1] - bg).abs() +
      (rgba[i * 4 + 2] - bb).abs();

  // 1) Flood-fill desde todo el borde: quita el fondo conectado a los bordes.
  final removed = Uint8List(n);
  final stack = Int32List(n);
  var top = 0;
  void push(int i) {
    if (removed[i] == 1 || distance(i) >= _floodThreshold) return;
    removed[i] = 1;
    stack[top++] = i;
  }

  for (var x = 0; x < w; x++) {
    push(x);
    push((h - 1) * w + x);
  }
  for (var y = 0; y < h; y++) {
    push(y * w);
    push(y * w + w - 1);
  }
  var removedCount = 0;
  while (top > 0) {
    final i = stack[--top];
    removedCount++;
    final x = i % w;
    if (x + 1 < w) push(i + 1);
    if (x > 0) push(i - 1);
    if (i + w < n) push(i + w);
    if (i - w >= 0) push(i - w);
  }

  // Si casi todo es "fondo", la foto no tenía un fondo separable.
  if (removedCount > n * 0.97) return null;

  // 2) Islas pequeñas de fondo (huecos entre radios, etc.) con umbral estricto.
  final label = Int32List(n)..fillRange(0, n, -1);
  final sizes = <int>[];
  for (var start = 0; start < n; start++) {
    if (label[start] != -1 ||
        removed[start] == 1 ||
        distance(start) >= _islandThreshold) {
      continue;
    }
    final id = sizes.length;
    var size = 0;
    top = 0;
    label[start] = id;
    stack[top++] = start;
    while (top > 0) {
      final i = stack[--top];
      size++;
      final x = i % w;
      for (final j in [
        if (x + 1 < w) i + 1,
        if (x > 0) i - 1,
        if (i + w < n) i + w,
        if (i - w >= 0) i - w,
      ]) {
        if (label[j] != -1 ||
            removed[j] == 1 ||
            distance(j) >= _islandThreshold) {
          continue;
        }
        label[j] = id;
        stack[top++] = j;
      }
    }
    sizes.add(size);
  }
  final smallIsland = n ~/ 50;
  for (var i = 0; i < n; i++) {
    final id = label[i];
    if (removed[i] == 1 || (id >= 0 && sizes[id] < smallIsland)) {
      rgba[i * 4 + 3] = 0;
    }
  }

  final result = img.Image.fromBytes(
    width: w,
    height: h,
    bytes: rgba.buffer,
    numChannels: 4,
    order: img.ChannelOrder.rgba,
  );
  return Uint8List.fromList(img.encodePng(result));
}
