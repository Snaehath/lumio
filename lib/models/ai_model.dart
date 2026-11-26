/// Models exposed by the Lumio API. Step counts mirror the server-side
/// validation in the sana-ai-image API (`GenerateRequest.validate_model_steps`).
class AiModel {
  const AiModel({
    required this.id,
    required this.name,
    required this.shortName,
    required this.tagline,
    required this.supportedSteps,
    required this.description,
    required this.backend,
    this.hasLora = false,
  });

  final String id;
  final String name;
  final String shortName;
  final String tagline;

  /// First entry is the default.
  final List<int> supportedSteps;
  final String description;
  final String backend;
  final bool hasLora;

  int get defaultSteps => supportedSteps.first;
  String get subtitle => '$tagline · $defaultSteps Steps';

  static String stepLabel(int steps) => steps <= 8 ? 'Optimized' : 'Quality';

  static const moss = AiModel(
    id: 'moss',
    name: 'MOSS Image',
    shortName: 'MOSS',
    tagline: 'Fast',
    hasLora: true,
    supportedSteps: [8, 25],
    description:
        'The 8-step LoRA is the fastest option. 25 steps uses the full base model for extra detail.',
    backend: 'ComfyUI · 8-step LoRA',
  );

  static const fibo2 = AiModel(
    id: 'fibo2',
    name: 'Fibo2 Image',
    shortName: 'Fibo2',
    tagline: 'High Quality',
    supportedSteps: [25],
    description: 'Runs at a fixed 25 steps for high-quality detail.',
    backend: 'ComfyUI · FIBO 2.0 dev',
  );

  static const qwenImage = AiModel(
    id: 'qwen_image',
    name: 'Qwen Image',
    shortName: 'Qwen',
    tagline: 'Versatile',
    supportedSteps: [25],
    description:
        'Runs at a fixed 25 steps. A strong all-rounder for any subject.',
    backend: 'ComfyUI · Qwen Image 2.1',
  );

  /// Legacy direct pipeline. Not selectable; only labels older history items.
  static const sana = AiModel(
    id: 'sana',
    name: 'SANA',
    shortName: 'SANA',
    tagline: 'Local',
    supportedSteps: [30, 20],
    description: 'Direct SANA 1.5 pipeline.',
    backend: 'Local PyTorch',
  );

  static const all = [moss, fibo2, qwenImage];

  static AiModel byId(String id) => id == sana.id
      ? sana
      : all.firstWhere((m) => m.id == id, orElse: () => moss);
}
