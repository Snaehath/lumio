import 'dart:io';

import 'package:flutter/material.dart';
import 'package:gal/gal.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/ai_model.dart';
import '../models/aspect.dart';
import '../models/job.dart';
import '../models/prompt_template.dart';
import '../services/history_store.dart';
import '../services/lumio_api.dart';
import '../theme/app_theme.dart';

enum ConnectionStatus {
  checking('Checking…', 'Checking the connection…', AppColors.warning),
  offline(
    'Offline',
    "Can't reach the Lumio API at this address.",
    AppColors.danger,
  ),
  comfyOffline(
    'ComfyUI offline',
    "API reachable, but ComfyUI isn't running.",
    AppColors.warning,
  ),
  ready('ComfyUI · Local', 'Connected. ComfyUI is ready.', AppColors.success);

  const ConnectionStatus(this.label, this.detail, this.color);

  final String label;
  final String detail;
  final Color color;
}

/// Single source of truth for the app: server connection, generation
/// settings, in-flight progress and the local image library.
class LumioController extends ChangeNotifier {
  LumioController() : api = LumioApi(defaultServerUrl) {
    prompt.addListener(_onPromptEdited);
  }

  static const defaultServerUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://192.168.29.196:8000',
  );
  static const maxPromptLength = 1000;
  static const _serverKey = 'api_base_url';
  static const _minPromptLength = 3;

  final LumioApi api;
  final prompt = TextEditingController();
  final _store = HistoryStore();
  bool _disposed = false;

  // Connection
  ConnectionStatus _connection = ConnectionStatus.checking;
  Set<String> _availableModels = const {};
  int _checkToken = 0;

  // Generation settings
  AiModel _model = AiModel.moss;
  int _steps = AiModel.moss.defaultSteps;
  AspectOption _aspect = AspectOption.square;

  // In-flight generation
  bool _busy = false;
  String _statusMessage = '';
  int _completedSteps = 0;
  int _totalSteps = 0;
  String? _error;

  List<Job> _history = const [];

  ConnectionStatus get connection => _connection;
  AiModel get model => _model;
  int get steps => _steps;
  AspectOption get aspect => _aspect;
  bool get busy => _busy;
  String get statusMessage => _statusMessage;
  int get completedSteps => _completedSteps;
  int get totalSteps => _totalSteps;
  String? get error => _error;
  List<Job> get history => _history;
  int get storageBytes => _history.fold(0, (sum, job) => sum + job.bytes);

  /// Only reports a model as unavailable once the API has said so.
  bool isModelAvailable(AiModel model) => switch (_connection) {
    ConnectionStatus.checking || ConnectionStatus.offline => true,
    _ => _availableModels.contains(model.id),
  };

  Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(_serverKey);
    if (saved != null && saved.isNotEmpty) api.baseUrl = saved;
    _history = await _store.load();
    _notify();
    await checkServer();
  }

  // ---- Server -------------------------------------------------------------

  Future<void> checkServer() async {
    final token = ++_checkToken;
    _connection = ConnectionStatus.checking;
    _notify();
    final models = await api.fetchAvailableModels();
    if (token != _checkToken) return; // A newer check superseded this one.
    _availableModels = models ?? const {};
    _connection = models == null
        ? ConnectionStatus.offline
        : AiModel.all.any((m) => models.contains(m.id))
        ? ConnectionStatus.ready
        : ConnectionStatus.comfyOffline;
    _notify();
  }

  static String? validateServerUrl(String raw) {
    final uri = Uri.tryParse(normalizeServerUrl(raw));
    if (raw.trim().isEmpty) return 'Enter the address of your Lumio API.';
    if (uri == null || uri.host.isEmpty) {
      return 'That address does not look right.';
    }
    return null;
  }

  static String normalizeServerUrl(String raw) {
    var url = raw.trim();
    if (!url.contains('://')) url = 'http://$url';
    while (url.endsWith('/')) {
      url = url.substring(0, url.length - 1);
    }
    return url;
  }

  Future<void> setServerUrl(String raw) async {
    api.baseUrl = normalizeServerUrl(raw);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_serverKey, api.baseUrl);
    await checkServer();
  }

  // ---- Settings -----------------------------------------------------------

  void selectModel(AiModel model) {
    if (_busy || model == _model) return;
    _model = model;
    _steps = model.defaultSteps;
    _notify();
  }

  void setSteps(int steps) {
    if (_busy || !_model.supportedSteps.contains(steps)) return;
    _steps = steps;
    _notify();
  }

  void setAspect(AspectOption aspect) {
    if (_busy) return;
    _aspect = aspect;
    _notify();
  }

  void applyTemplate(PromptTemplate template) {
    if (_busy) return;
    prompt.text = template.prompt;
    _aspect = template.aspect;
    _notify();
  }

  void reuse(Job job) {
    if (_busy) return;
    prompt.text = job.prompt;
    _aspect = job.aspect;
    final model = AiModel.byId(job.modelId);
    _model = AiModel.all.contains(model) ? model : AiModel.moss;
    final steps = job.steps;
    _steps = steps != null && _model.supportedSteps.contains(steps)
        ? steps
        : _model.defaultSteps;
    _error = null;
    _notify();
  }

  void clearError() {
    if (_error == null || _busy) return;
    _error = null;
    _notify();
  }

  void _onPromptEdited() => clearError();

  // ---- Generation ---------------------------------------------------------

  /// Runs a generation and returns the saved job, or `null` on failure
  /// (in which case [error] explains why).
  Future<Job?> generate() async {
    if (_busy) return null;
    final text = prompt.text.trim();
    if (text.length < _minPromptLength) {
      _error = 'Add a little more detail to your prompt.';
      _notify();
      return null;
    }

    final model = _model;
    final steps = _steps;
    final aspect = _aspect;
    _busy = true;
    _error = null;
    _setProgress('Starting ${model.name}…', 0, steps);

    try {
      var job = await api.createJob(
        prompt: text,
        model: model.id,
        aspect: aspect,
        steps: steps,
      );
      if (!job.isFinished) {
        job = await api.watchJob(
          job.id,
          onUpdate: (update) => _setProgress(
            update.status == 'queued'
                ? 'Waiting for ComfyUI…'
                : 'Rendering with ${model.name}…',
            update.completedSteps,
            update.steps ?? steps,
          ),
          onReconnect: () =>
              _setProgress('Reconnecting…', _completedSteps, _totalSteps),
        );
      }
      if (job.status == 'failed') {
        throw ApiException(job['error']?.toString() ?? 'Generation failed.');
      }
      _setProgress('Saving to this phone…', _totalSteps, _totalSteps);
      return await _remember({
        'prompt': text,
        'model': model.id,
        'aspect_ratio': aspect.name,
        'steps': steps,
        ...job,
      });
    } catch (e) {
      _error = describeError(e);
      return null;
    } finally {
      _busy = false;
      _notify();
    }
  }

  void _setProgress(String message, int completed, int total) {
    _statusMessage = message;
    _completedSteps = completed;
    _totalSteps = total;
    _notify();
  }

  /// Downloads and stores the image. If that fails the job is still returned
  /// (viewable from the server) but without an `image_path`.
  Future<Job> _remember(Job job) async {
    try {
      final entry = await _store.storeImage(job, await api.downloadImage(job));
      _history = [
        entry,
        for (final item in _history)
          if (item.id != entry.id) item,
      ];
      await _store.save(_history);
      return entry;
    } catch (_) {
      return job;
    }
  }

  // ---- Library ------------------------------------------------------------

  Future<void> deleteJob(Job job) async {
    await _store.deleteFiles([job]);
    _history = [
      for (final item in _history)
        if (item.id != job.id) item,
    ];
    await _store.save(_history);
    _notify();
  }

  Future<void> clearHistory() async {
    await _store.deleteFiles(_history);
    _history = const [];
    await _store.save(_history);
    _notify();
  }

  Future<void> saveToGallery(Job job) async {
    if (!await Gal.hasAccess() && !await Gal.requestAccess()) {
      throw const ApiException('Allow photo access to save images.');
    }
    final path = job.imagePath;
    if (path != null && await File(path).exists()) {
      await Gal.putImage(path);
    } else {
      await Gal.putImageBytes(
        await api.downloadImage(job),
        name: 'lumio-${job.id}',
      );
    }
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    prompt.dispose();
    api.close();
    super.dispose();
  }
}
