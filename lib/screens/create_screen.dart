import 'package:flutter/material.dart';

import '../models/ai_model.dart';
import '../state/lumio_controller.dart';
import '../theme/app_theme.dart';
import '../widgets/brand_logo.dart';
import '../widgets/model_art.dart';
import '../widgets/model_card.dart';
import '../widgets/ui.dart';

/// Home tab. On normal phones everything fits on one screen (the hero
/// absorbs the spare height); on very short screens or with large text it
/// falls back to a scrolling layout.
class CreateScreen extends StatelessWidget {
  const CreateScreen({
    required this.controller,
    required this.onCreate,
    required this.onOpenSettings,
    super.key,
  });

  final LumioController controller;
  final VoidCallback onCreate;
  final VoidCallback onOpenSettings;

  static const _minFitHeight = 600.0;

  @override
  Widget build(BuildContext context) {
    final bottom = _ModelPicker(controller: controller, onCreate: onCreate);
    return LayoutBuilder(
      builder: (context, constraints) {
        final textScale = MediaQuery.textScalerOf(context).scale(1);
        final fits =
            constraints.maxHeight >= _minFitHeight * textScale.clamp(1.0, 2.0);
        final hero = _Hero(
          status: controller.connection,
          onCheckServer: controller.checkServer,
          onOpenSettings: onOpenSettings,
        );
        if (fits) {
          return Column(
            children: [
              Expanded(child: hero),
              bottom,
            ],
          );
        }
        return SingleChildScrollView(
          child: Column(
            children: [
              SizedBox(height: 300, child: hero),
              bottom,
            ],
          ),
        );
      },
    );
  }
}

class _Hero extends StatelessWidget {
  const _Hero({
    required this.status,
    required this.onCheckServer,
    required this.onOpenSettings,
  });

  final ConnectionStatus status;
  final VoidCallback onCheckServer;
  final VoidCallback onOpenSettings;

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        const HeroArtwork(),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 10, 8, 0),
              child: Row(
                children: [
                  const LumioLogo(size: 30),
                  const SizedBox(width: 10),
                  const Text(
                    'Lumio',
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.8,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Align(
                      alignment: Alignment.centerRight,
                      child: _StatusPill(status: status, onTap: onCheckServer),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Settings',
                    onPressed: onOpenSettings,
                    icon: const Icon(Icons.settings_outlined),
                  ),
                ],
              ),
            ),
            Expanded(
              child: Align(
                alignment: Alignment.bottomLeft,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Shrinks on short screens instead of overflowing.
                      Flexible(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.bottomLeft,
                          child: Text(
                            'Create\nstunning images\non your device',
                            style: TextStyle(
                              fontSize: 32,
                              height: 1.1,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -1,
                              color: Colors.white,
                              shadows: [
                                Shadow(
                                  color: Colors.black.withValues(alpha: 0.4),
                                  blurRadius: 16,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Container(
                        width: 44,
                        height: 3,
                        decoration: BoxDecoration(
                          gradient: AppColors.accentGradient,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'High-quality image generation\nwith local ComfyUI workflows.',
                        style: TextStyle(
                          fontSize: 14,
                          height: 1.4,
                          color: Colors.white.withValues(alpha: 0.8),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _ModelPicker extends StatelessWidget {
  const _ModelPicker({required this.controller, required this.onCreate});

  final LumioController controller;
  final VoidCallback onCreate;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SectionTitle('Select a model'),
          for (final model in AiModel.all)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: ModelCard(
                model: model,
                selected: controller.model == model,
                available: controller.isModelAvailable(model),
                onTap: () => controller.selectModel(model),
              ),
            ),
          const SizedBox(height: 6),
          GradientButton(
            label: controller.busy ? 'View progress' : 'Create Image',
            icon: controller.busy
                ? Icons.hourglass_top_rounded
                : Icons.auto_awesome_rounded,
            trailingIcon: Icons.chevron_right_rounded,
            onPressed: onCreate,
          ),
        ],
      ),
    );
  }
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({required this.status, required this.onTap});

  final ConnectionStatus status;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: '${status.detail} Tap to check again.',
      child: Semantics(
        button: true,
        label: 'Server status: ${status.label}',
        excludeSemantics: true,
        child: InkWell(
          onTap: status == ConnectionStatus.checking ? null : onTap,
          borderRadius: BorderRadius.circular(20),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
            decoration: BoxDecoration(
              color: AppColors.surfaceElevated.withValues(alpha: 0.85),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppColors.border),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                StatusDot(status.color, glow: status == ConnectionStatus.ready),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    status.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
