import 'package:flutter/widgets.dart';

import 'aspect.dart';

class PromptTemplate {
  const PromptTemplate({
    required this.title,
    required this.icon,
    required this.aspect,
    required this.prompt,
  });

  final String title;
  final IconData icon;
  final AspectOption aspect;
  final String prompt;
}
