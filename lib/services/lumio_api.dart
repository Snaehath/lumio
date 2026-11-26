import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import '../models/aspect.dart';
import '../models/job.dart';

class ApiException implements Exception {
  const ApiException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Turns any error into a short, user-facing sentence.
String describeError(Object error) => switch (error) {
  ApiException(:final message) => message,
  TimeoutException() => 'The server took too long to respond.',
  SocketException() || http.ClientException() =>
    "Couldn't reach the Lumio API. Check the server address in Settings.",
  _ => error.toString().replaceFirst('Exception: ', ''),
};

/// Thin client for the local Lumio (sana-ai-image) FastAPI server.
class LumioApi {
  LumioApi(this.baseUrl);

  static const _shortTimeout = Duration(seconds: 5);
  static const _maxWatchAttempts = 5;

  String baseUrl;
  final _client = http.Client();

  Uri _uri(String path) => Uri.parse('$baseUrl$path');

  /// Returns `null` when the API is unreachable, otherwise the ids of the
  /// models the server reports as available right now.
  Future<Set<String>?> fetchAvailableModels() async {
    try {
      final health = await _client
          .get(_uri('/api/health'))
          .timeout(_shortTimeout);
      if (health.statusCode != 200 ||
          (jsonDecode(health.body) as Map)['status'] != 'ok') {
        return null;
      }
      final models = await _client
          .get(_uri('/api/models'))
          .timeout(_shortTimeout);
      if (models.statusCode != 200) return const {};
      return {
        for (final model in jsonDecode(models.body) as List)
          if (model is Map && model['available'] == true) model['id'] as String,
      };
    } catch (_) {
      return null;
    }
  }

  Future<Job> createJob({
    required String prompt,
    required String model,
    required AspectOption aspect,
    required int steps,
  }) async {
    final response = await _client
        .post(
          _uri('/api/jobs'),
          headers: const {'Content-Type': 'application/json'},
          body: jsonEncode({
            'prompt': prompt,
            'model': model,
            'aspect_ratio': aspect.name,
            'steps': steps,
          }),
        )
        .timeout(const Duration(seconds: 30));
    if (response.statusCode != 202) throw ApiException(_detail(response.body));
    return jsonDecode(response.body) as Job;
  }

  /// Follows the job's server-sent events until it completes or fails,
  /// reconnecting with exponential backoff if the stream drops.
  Future<Job> watchJob(
    String id, {
    required void Function(Job job) onUpdate,
    void Function()? onReconnect,
  }) async {
    for (var attempt = 1; ; attempt++) {
      try {
        final streamed = await _streamJob(id, onUpdate);
        if (streamed != null) return streamed;

        // The stream closed without a final state: poll once before retrying.
        final check = await _client
            .get(_uri('/api/jobs/$id'))
            .timeout(_shortTimeout);
        if (check.statusCode == 200) {
          final job = jsonDecode(check.body) as Job;
          if (job.isFinished) return job;
        }
        throw const ApiException('Generation updates stopped unexpectedly.');
      } catch (_) {
        if (attempt >= _maxWatchAttempts) rethrow;
        onReconnect?.call();
        await Future<void>.delayed(Duration(seconds: 1 << (attempt - 1)));
      }
    }
  }

  Future<Job?> _streamJob(String id, void Function(Job job) onUpdate) async {
    final client = http.Client();
    try {
      final response = await client
          .send(http.Request('GET', _uri('/api/jobs/$id/events')))
          .timeout(_shortTimeout);
      if (response.statusCode != 200) {
        throw ApiException(
          'Could not follow generation updates (${response.statusCode}).',
        );
      }
      final lines = response.stream
          .transform(utf8.decoder)
          .transform(const LineSplitter());
      await for (final line in lines) {
        if (!line.startsWith('data:')) continue;
        final job = jsonDecode(line.substring(5).trim()) as Job;
        onUpdate(job);
        if (job.isFinished) return job;
      }
      return null;
    } finally {
      client.close();
    }
  }

  Future<Uint8List> downloadImage(Job job) async {
    final path = job.imageUrl;
    if (path == null) {
      throw const ApiException('This image has no download link.');
    }
    final response = await _client
        .get(_uri(path))
        .timeout(const Duration(seconds: 60));
    if (response.statusCode != 200) {
      throw ApiException(
        'Could not download the image (${response.statusCode}).',
      );
    }
    return response.bodyBytes;
  }

  void close() => _client.close();

  /// Extracts FastAPI's `detail`, including pydantic validation lists.
  static String _detail(String body) {
    try {
      final detail = (jsonDecode(body) as Map)['detail'];
      if (detail is List && detail.isNotEmpty && detail.first is Map) {
        final message = (detail.first as Map)['msg']?.toString();
        if (message != null) return message.replaceFirst('Value error, ', '');
      }
      return detail?.toString() ?? 'Request failed.';
    } catch (_) {
      return 'Could not reach the Lumio API.';
    }
  }
}
