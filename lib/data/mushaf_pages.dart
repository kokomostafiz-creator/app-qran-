import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/services.dart';

/// Loads the artwork of one Hafs mushaf page (604 pages, King Fahd Complex SVG).
/// Files are stored gzip-compressed as assets/mushaf/hafs/NNN.svgz by tools/build_mushaf_assets.py.
class MushafPages {
  MushafPages._();

  static Future<Uint8List> load(int page) async {
    final name = page.toString().padLeft(3, '0');
    final data = await rootBundle.load('assets/mushaf/hafs/$name.svgz');
    final compressed = data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
    return Uint8List.fromList(gzip.decode(compressed));
  }
}
