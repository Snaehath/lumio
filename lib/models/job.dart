import 'aspect.dart';

/// A generation job as returned by the API, plus local fields
/// (`image_path`, `bytes`) once it has been saved to the device.
typedef Job = Map<String, dynamic>;

extension JobFields on Job {
  String get id => this['id']?.toString() ?? '';
  String get prompt => this['prompt'] as String? ?? '';
  String get modelId => this['model'] as String? ?? 'moss';
  String? get status => this['status'] as String?;
  bool get isFinished => status == 'completed' || status == 'failed';
  AspectOption get aspect =>
      AspectOption.fromApi(this['aspect_ratio'] as String?);
  int? get steps => _int('steps');
  int get completedSteps => _int('completed_steps') ?? 0;
  int? get width => _int('width');
  int? get height => _int('height');
  String? get imagePath => this['image_path'] as String?;
  String? get imageUrl => this['image_url'] as String?;
  int get bytes => _int('bytes') ?? 0;

  int? _int(String key) => (this[key] as num?)?.toInt();
}
