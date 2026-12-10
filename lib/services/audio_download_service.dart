import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';

import '../data/reciters.dart';

class AudioDownloadService {
  AudioDownloadService._();
  static final AudioDownloadService instance = AudioDownloadService._();

  Directory? _baseDir;

  Future<Directory> get _dir async {
    if (_baseDir != null) return _baseDir!;
    final appDir = await getApplicationDocumentsDirectory();
    final audioDir = Directory('${appDir.path}/quran_audio');
    if (!await audioDir.exists()) {
      await audioDir.create(recursive: true);
    }
    _baseDir = audioDir;
    return audioDir;
  }

  File _getFile(Directory base, String reciterId, int surah, int ayah) {
    final s = surah.toString().padLeft(3, '0');
    final a = ayah.toString().padLeft(3, '0');
    return File('${base.path}/${reciterId}_${s}_$a.mp3');
  }

  /// Returns true if the ayah audio is downloaded locally.
  Future<bool> isAyahDownloaded(
      String reciterId, int surah, int ayah) async {
    final base = await _dir;
    final file = _getFile(base, reciterId, surah, ayah);
    return file.existsSync() && file.lengthSync() > 0;
  }

  /// Gets the local file path if available, or the network URL.
  Future<String> getAyahAudioUri(
      Reciter reciter, int surah, int ayah) async {
    final base = await _dir;
    final file = _getFile(base, reciter.id, surah, ayah);
    if (file.existsSync() && file.lengthSync() > 0) {
      return file.path;
    }
    return reciter.ayahUrl(surah, ayah);
  }

  /// Downloads a single verse audio file.
  Future<bool> downloadAyah(
      Reciter reciter, int surah, int ayah) async {
    try {
      final base = await _dir;
      final file = _getFile(base, reciter.id, surah, ayah);
      if (file.existsSync() && file.lengthSync() > 0) return true;

      final url = reciter.ayahUrl(surah, ayah);
      final response =
          await http.get(Uri.parse(url)).timeout(const Duration(seconds: 25));
      if (response.statusCode == 200) {
        await file.writeAsBytes(response.bodyBytes);
        return true;
      }
    } catch (e) {
      debugPrint('Error downloading verse $surah:$ayah: $e');
    }
    return false;
  }

  /// Downloads all verses of a Surah with progress reporting.
  /// [onProgress] receives (downloadedCount, totalVerses).
  Future<int> downloadSurah({
    required Reciter reciter,
    required int surah,
    required int totalVerses,
    void Function(int downloaded, int total)? onProgress,
  }) async {
    int successCount = 0;
    for (int a = 1; a <= totalVerses; a++) {
      final ok = await downloadAyah(reciter, surah, a);
      if (ok) successCount++;
      onProgress?.call(a, totalVerses);
    }
    return successCount;
  }
}
