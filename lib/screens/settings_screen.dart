import 'package:flutter/material.dart';

import '../models/ai_model.dart';
import '../state/lumio_controller.dart';
import '../theme/app_theme.dart';
import '../widgets/model_art.dart';
import '../widgets/ui.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({
    required this.controller,
    required this.onClearHistory,
    super.key,
  });

  final LumioController controller;
  final VoidCallback onClearHistory;

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late final _url = TextEditingController(text: widget.controller.api.baseUrl);
  String? _urlError;

  @override
  void dispose() {
    _url.dispose();
    super.dispose();
  }

  Future<void> _saveUrl() async {
    FocusScope.of(context).unfocus();
    final error = LumioController.validateServerUrl(_url.text);
    setState(() => _urlError = error);
    if (error != null) return;
    await widget.controller.setServerUrl(_url.text);
    if (mounted) _url.text = widget.controller.api.baseUrl;
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    final status = c.connection;
    final checking = status == ConnectionStatus.checking;
    final count = c.history.length;

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
      children: [
        const ScreenTitle('Settings'),
        const SizedBox(height: 24),
        const _Label('SERVER'),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextField(
                controller: _url,
                keyboardType: TextInputType.url,
                autocorrect: false,
                textInputAction: TextInputAction.done,
                onSubmitted: (_) => _saveUrl(),
                onChanged: (_) {
                  if (_urlError != null) setState(() => _urlError = null);
                },
                decoration: InputDecoration(
                  labelText: 'Lumio API address',
                  hintText: 'http://192.168.1.10:8000',
                  errorText: _urlError,
                  prefixIcon: const Icon(Icons.dns_outlined),
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  StatusDot(
                    status.color,
                    glow: status == ConnectionStatus.ready,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      status.detail,
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: checking ? null : _saveUrl,
                  child: const Text('Save & test connection'),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 28),
        _Label(
          'MODELS',
          trailing: TextButton.icon(
            onPressed: checking ? null : c.checkServer,
            icon: const Icon(Icons.refresh_rounded, size: 18),
            label: Text(checking ? 'Checking…' : 'Refresh'),
          ),
        ),
        AppCard(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
          child: Column(
            children: [
              for (final model in AiModel.all) ...[
                if (model != AiModel.all.first) const Divider(),
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  child: Row(
                    children: [
                      ModelThumbnail(
                        modelId: model.id,
                        width: 40,
                        height: 40,
                        borderRadius: 10,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Wrap(
                              spacing: 6,
                              runSpacing: 4,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                Text(
                                  model.name,
                                  style: const TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                                if (model.hasLora) const LoraBadge(),
                              ],
                            ),
                            const SizedBox(height: 2),
                            Text(
                              model.backend,
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppColors.textMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                      _Availability(
                        status: status,
                        available: c.isModelAvailable(model),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 28),
        const _Label('STORAGE'),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '$count ${count == 1 ? 'image' : 'images'} · ${formatBytes(c.storageBytes)}',
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Generated images are saved on this phone. Clearing them does not delete anything on the generator PC.',
                style: TextStyle(
                  fontSize: 13,
                  height: 1.4,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 14),
              OutlinedButton.icon(
                onPressed: count > 0 ? widget.onClearHistory : null,
                icon: const Icon(Icons.delete_outline_rounded, size: 18),
                label: const Text('Clear library'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.danger,
                  side: const BorderSide(color: AppColors.dangerBorder),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 32),
        const Center(
          child: Text(
            'Lumio v1.0.0 · Local ComfyUI client',
            style: TextStyle(fontSize: 12, color: AppColors.textMuted),
          ),
        ),
      ],
    );
  }
}

class _Label extends StatelessWidget {
  const _Label(this.text, {this.trailing});

  final String text;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(left: 4, bottom: 8),
    child: SizedBox(
      height: 36,
      child: Row(
        children: [
          Expanded(
            child: Text(
              text,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w800,
                letterSpacing: 1.2,
                color: AppColors.textMuted,
              ),
            ),
          ),
          ?trailing,
        ],
      ),
    ),
  );
}

class _Availability extends StatelessWidget {
  const _Availability({required this.status, required this.available});

  final ConnectionStatus status;
  final bool available;

  @override
  Widget build(BuildContext context) {
    final (label, color) = switch (status) {
      ConnectionStatus.checking => ('Checking…', AppColors.textMuted),
      ConnectionStatus.offline => ('Offline', AppColors.danger),
      _ when available => ('Ready', AppColors.success),
      _ => ('Unavailable', AppColors.warning),
    };
    return Text(
      label,
      style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: color),
    );
  }
}
