/// Aspect ratios supported by the Lumio API (`square`, `portrait`, `landscape`).
enum AspectOption {
  square('1:1', 1),
  portrait('9:16', 9 / 16),
  landscape('16:9', 16 / 9);

  const AspectOption(this.label, this.value);

  final String label;
  final double value;

  /// Parses API values as well as legacy UI labels stored in older history.
  static AspectOption fromApi(String? value) => switch (value) {
    'portrait' || '9:16' => portrait,
    'landscape' || '16:9' || '3:2' => landscape,
    _ => square,
  };
}
