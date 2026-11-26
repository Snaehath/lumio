import 'package:flutter/material.dart';

import '../models/ai_model.dart';
import '../models/job.dart';
import '../theme/app_theme.dart';
import '../widgets/job_image.dart';
import '../widgets/ui.dart';

class ImageDetailScreen extends StatelessWidget {
  const ImageDetailScreen({
    required this.job,
    required this.baseUrl,
    required this.onSave,
    required this.onDelete,
    required this.onReuse,
    super.key,
  });

  final Job job;
  final String baseUrl;
  final VoidCallback onSave;
  final Future<bool> Function() onDelete;
  final VoidCallback onReuse;

  @override
  Widget build(BuildContext context) {
    final width = job.width;
    final height = job.height;
    final steps = job.steps;

    return Scaffold(
      appBar: AppBar(
        title: Text(AiModel.byId(job.modelId).name),
        actions: [
          if (job.imagePath != null)
            IconButton(
              tooltip: 'Delete image',
              icon: const Icon(
                Icons.delete_outline_rounded,
                color: AppColors.danger,
              ),
              onPressed: () async {
                if (await onDelete() && context.mounted) Navigator.pop(context);
              },
            ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: InteractiveViewer(
              maxScale: 5,
              child: Center(
                child: JobImage(
                  job: job,
                  baseUrl: baseUrl,
                  fit: BoxFit.contain,
                ),
              ),
            ),
          ),
          DecoratedBox(
            decoration: const BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
              border: Border(top: BorderSide(color: AppColors.border)),
            ),
            child: SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxHeight: 110),
                      child: SingleChildScrollView(
                        child: SelectableText(
                          job.prompt.isEmpty ? 'Untitled image' : job.prompt,
                          style: const TextStyle(
                            fontSize: 15,
                            height: 1.4,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        if (width != null && height != null)
                          _DetailChip('$width × $height'),
                        if (steps != null) _DetailChip('$steps steps'),
                        _DetailChip(job.aspect.label),
                      ],
                    ),
                    const SizedBox(height: 18),
                    Row(
                      children: [
                        Expanded(
                          child: GradientButton(
                            label: 'Save',
                            icon: Icons.download_rounded,
                            height: 48,
                            onPressed: onSave,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: onReuse,
                            icon: const Icon(Icons.replay_rounded, size: 18),
                            label: const Text('Reuse prompt'),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DetailChip extends StatelessWidget {
  const _DetailChip(this.label);

  final String label;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
    decoration: BoxDecoration(
      color: AppColors.surfaceElevated,
      borderRadius: BorderRadius.circular(10),
      border: Border.all(color: AppColors.border),
    ),
    child: Text(
      label,
      style: const TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w600,
        color: AppColors.textSecondary,
      ),
    ),
  );
}
