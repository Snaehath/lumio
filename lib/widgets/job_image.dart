import 'dart:io';

import 'package:flutter/material.dart';

import '../models/job.dart';
import '../theme/app_theme.dart';

/// Shows a job's image from local storage, falling back to the server.
/// Pass [cacheWidth] for thumbnails so full-size PNGs aren't decoded.
class JobImage extends StatelessWidget {
  const JobImage({
    required this.job,
    required this.baseUrl,
    this.fit = BoxFit.cover,
    this.cacheWidth,
    super.key,
  });

  final Job job;
  final String baseUrl;
  final BoxFit fit;
  final int? cacheWidth;

  static const Widget _fallback = ColoredBox(
    color: AppColors.surfaceElevated,
    child: Center(
      child: Icon(
        Icons.image_not_supported_outlined,
        color: AppColors.textMuted,
        size: 28,
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final path = job.imagePath;
    if (path != null) {
      return Image.file(
        File(path),
        fit: fit,
        cacheWidth: cacheWidth,
        gaplessPlayback: true,
        errorBuilder: (_, _, _) => _fallback,
      );
    }
    final url = job.imageUrl;
    if (url != null) {
      return Image.network(
        '$baseUrl$url',
        fit: fit,
        cacheWidth: cacheWidth,
        errorBuilder: (_, _, _) => _fallback,
      );
    }
    return _fallback;
  }
}
