import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/job.dart';

/// Persists generated images on the device and their metadata in prefs.
class HistoryStore {
  static const _key = 'generation_history';

  Future<List<Job>> load() async {
    final prefs = await SharedPreferences.getInstance();
    final entries = <Job>[];
    for (final value in prefs.getStringList(_key) ?? const <String>[]) {
      try {
        final job = jsonDecode(value) as Job;
        final path = job.imagePath;
        if (path == null) continue;
        final file = File(path);
        if (!await file.exists()) continue;
        // Older entries predate the cached size field.
        if (job.bytes == 0) job['bytes'] = await file.length();
        entries.add(job);
      } catch (_) {
        // Skip corrupt entries.
      }
    }
    return entries;
  }

  Future<void> save(List<Job> history) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_key, [
      for (final job in history) jsonEncode(job),
    ]);
  }

  Future<Job> storeImage(Job job, Uint8List bytes) async {
    final documents = await getApplicationDocumentsDirectory();
    final sep = Platform.pathSeparator;
    final folder = Directory('${documents.path}${sep}lumio_history');
    await folder.create(recursive: true);
    final file = File('${folder.path}$sep${job.id}.png');
    await file.writeAsBytes(bytes, flush: true);
    return {...job, 'image_path': file.path, 'bytes': bytes.length};
  }

  Future<void> deleteFiles(Iterable<Job> jobs) async {
    for (final path in jobs.map((job) => job.imagePath).nonNulls.toSet()) {
      try {
        await File(path).delete();
      } on FileSystemException {
        // Already gone.
      }
    }
  }
}
