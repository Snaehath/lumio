import 'package:flutter/material.dart';

import '../data/prompt_templates.dart';
import '../models/ai_model.dart';
import '../models/aspect.dart';
import '../state/lumio_controller.dart';
import '../theme/app_theme.dart';
import '../widgets/aspect_box.dart';
import '../widgets/generating_view.dart';
import '../widgets/model_art.dart';
import '../widgets/model_card.dart';
import '../widgets/ui.dart';

class GenerateScreen extends StatefulWidget {
  const GenerateScreen({
    required this.controller,
    required this.onGenerate,
    super.key,
  });

  final LumioController controller;
  final Future<void> Function() onGenerate;

  @override
  State<GenerateScreen> createState() => _GenerateScreenState();
}

class _GenerateScreenState extends State<GenerateScreen> {
  final _scroll = ScrollController();

  LumioController get _c => widget.controller;

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _generate() async {
    FocusScope.of(context).unfocus();
    if (_scroll.hasClients) _scroll.jumpTo(0);
    await widget.onGenerate();
  }

  void _showModelPicker() {
    FocusScope.of(context).unfocus();
    showModalBottomSheet<void>(
      context: context,
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SectionTitle('Select model'),
              for (final model in AiModel.all)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: ModelCard(
                    model: model,
                    selected: _c.model == model,
                    available: _c.isModelAvailable(model),
                    onTap: () {
                      _c.selectModel(model);
                      Navigator.pop(sheetContext);
                    },
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _c,
      builder: (context, _) {
        final busy = _c.busy;
        return Scaffold(
          appBar: AppBar(title: Text(busy ? 'Generating' : 'Generate')),
          body: SingleChildScrollView(
            controller: _scroll,
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 300),
              child: busy
                  ? GeneratingView(
                      key: const ValueKey('generating'),
                      aspectRatio: _c.aspect.value,
                      completedSteps: _c.completedSteps,
                      totalSteps: _c.totalSteps,
                      statusMessage: _c.statusMessage,
                      prompt: _c.prompt.text.trim(),
                    )
                  : KeyedSubtree(
                      key: const ValueKey('form'),
                      child: _buildForm(),
                    ),
            ),
          ),
          bottomNavigationBar: _buildBottomBar(busy),
        );
      },
    );
  }

  Widget _buildForm() {
    final model = _c.model;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _ModelSelector(model: model, onTap: _showModelPicker),
        const SizedBox(height: 24),
        ValueListenableBuilder(
          valueListenable: _c.prompt,
          builder: (context, value, _) => SectionTitle(
            'Prompt',
            trailing: Text(
              '${value.text.length} / ${LumioController.maxPromptLength}',
              style: const TextStyle(fontSize: 13, color: AppColors.textMuted),
            ),
          ),
        ),
        TextField(
          controller: _c.prompt,
          minLines: 4,
          maxLines: 7,
          maxLength: LumioController.maxPromptLength,
          textCapitalization: TextCapitalization.sentences,
          style: const TextStyle(
            fontSize: 15,
            height: 1.45,
            color: AppColors.textPrimary,
          ),
          decoration: const InputDecoration(
            hintText:
                'Describe the image you want, e.g. a serene coastal house carved into a cliff, soft morning light…',
            counterText: '',
          ),
        ),
        const SizedBox(height: 14),
        const Text(
          'Need ideas? Try one:',
          style: TextStyle(fontSize: 13, color: AppColors.textMuted),
        ),
        const SizedBox(height: 8),
        SizedBox(
          height: 38,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: promptTemplates.length,
            separatorBuilder: (_, _) => const SizedBox(width: 8),
            itemBuilder: (context, index) {
              final template = promptTemplates[index];
              return ActionChip(
                avatar: Icon(
                  template.icon,
                  size: 16,
                  color: AppColors.accentLight,
                ),
                label: Text(template.title),
                onPressed: () => _c.applyTemplate(template),
                backgroundColor: AppColors.surfaceCard,
                side: const BorderSide(color: AppColors.border),
                shape: const StadiumBorder(),
                labelStyle: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textSecondary,
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 24),
        const SectionTitle('Steps'),
        Row(
          children: [
            for (final (index, steps) in model.supportedSteps.indexed) ...[
              if (index > 0) const SizedBox(width: 12),
              Expanded(
                child: PillButton(
                  label: '$steps (${AiModel.stepLabel(steps)})',
                  selected: _c.steps == steps,
                  onTap: model.supportedSteps.length > 1
                      ? () => _c.setSteps(steps)
                      : null,
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: 10),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Padding(
              padding: EdgeInsets.only(top: 1),
              child: Icon(
                Icons.info_outline_rounded,
                size: 15,
                color: AppColors.textMuted,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                model.description,
                style: const TextStyle(
                  fontSize: 12.5,
                  height: 1.4,
                  color: AppColors.textMuted,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 24),
        const SectionTitle('Aspect Ratio'),
        Row(
          children: [
            for (final option in AspectOption.values) ...[
              if (option != AspectOption.values.first)
                const SizedBox(width: 10),
              Expanded(
                child: AspectBox(
                  option: option,
                  selected: _c.aspect == option,
                  onTap: () => _c.setAspect(option),
                ),
              ),
            ],
          ],
        ),
      ],
    );
  }

  Widget _buildBottomBar(bool busy) {
    final error = _c.error;
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: RadialGradient(
          center: const Alignment(0, 1.6),
          radius: 1.3,
          colors: [
            AppColors.accent.withValues(alpha: busy ? 0.08 : 0.22),
            Colors.transparent,
          ],
        ),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
          child: AnimatedSize(
            duration: const Duration(milliseconds: 250),
            child: busy
                ? const Padding(
                    padding: EdgeInsets.symmetric(vertical: 10),
                    child: Row(
                      children: [
                        Icon(
                          Icons.info_outline_rounded,
                          size: 16,
                          color: AppColors.textMuted,
                        ),
                        SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'You can leave this screen. Your image will open as soon as it is ready.',
                            style: TextStyle(
                              fontSize: 12.5,
                              height: 1.4,
                              color: AppColors.textMuted,
                            ),
                          ),
                        ),
                      ],
                    ),
                  )
                : Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (error != null) ...[
                        ErrorBanner(error),
                        const SizedBox(height: 12),
                      ],
                      GradientButton(
                        label: 'Generate Image',
                        onPressed: _generate,
                      ),
                    ],
                  ),
          ),
        ),
      ),
    );
  }
}

class _ModelSelector extends StatelessWidget {
  const _ModelSelector({required this.model, required this.onTap});

  final AiModel model;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(18);
    return Semantics(
      button: true,
      label: 'Model: ${model.name}. Tap to change.',
      excludeSemantics: true,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: onTap,
          borderRadius: radius,
          child: Ink(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.surfaceCard,
              borderRadius: radius,
              border: Border.all(color: AppColors.border),
            ),
            child: Row(
              children: [
                ModelThumbnail(
                  modelId: model.id,
                  width: 60,
                  height: 44,
                  borderRadius: 10,
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Row(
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
                ),
                const SizedBox(width: 8),
                const Text(
                  'Change',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppColors.accentLight,
                  ),
                ),
                const Icon(
                  Icons.keyboard_arrow_down_rounded,
                  color: AppColors.accentLight,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
