import 'package:flutter/material.dart';

import '../models/ai_model.dart';
import '../theme/app_theme.dart';
import 'model_art.dart';
import 'ui.dart';

class ModelCard extends StatelessWidget {
  const ModelCard({
    required this.model,
    required this.selected,
    required this.onTap,
    this.available = true,
    super.key,
  });

  final AiModel model;
  final bool selected;
  final bool available;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(18);
    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: onTap,
          borderRadius: radius,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.surfaceCard,
              borderRadius: radius,
              border: Border.all(
                color: selected ? AppColors.accent : AppColors.border,
                width: selected ? 1.6 : 1,
              ),
              boxShadow: selected
                  ? [
                      BoxShadow(
                        color: AppColors.accent.withValues(alpha: 0.16),
                        blurRadius: 12,
                        offset: const Offset(0, 3),
                      ),
                    ]
                  : null,
            ),
            child: Row(
              children: [
                Opacity(
                  opacity: available ? 1 : 0.5,
                  child: ModelThumbnail(
                    modelId: model.id,
                    width: 76,
                    height: 54,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              model.name,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                                color: AppColors.textPrimary,
                              ),
                            ),
                          ),
                          if (model.hasLora) ...[
                            const SizedBox(width: 8),
                            const LoraBadge(),
                          ],
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        available
                            ? model.subtitle
                            : 'Unavailable · ComfyUI offline',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                          color: available
                              ? AppColors.textSecondary
                              : AppColors.warning,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  width: 24,
                  height: 24,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: selected ? AppColors.accent : Colors.transparent,
                    border: selected
                        ? null
                        : Border.all(color: AppColors.textMuted, width: 1.5),
                  ),
                  child: selected
                      ? const Icon(
                          Icons.check_rounded,
                          size: 16,
                          color: Colors.white,
                        )
                      : null,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
