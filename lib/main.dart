import 'package:flutter/material.dart';

import 'models/job.dart';
import 'screens/create_screen.dart';
import 'screens/generate_screen.dart';
import 'screens/image_detail_screen.dart';
import 'screens/library_screen.dart';
import 'screens/settings_screen.dart';
import 'services/lumio_api.dart';
import 'state/lumio_controller.dart';
import 'theme/app_theme.dart';
import 'widgets/ui.dart';

void main() => runApp(const LumioApp());

class LumioApp extends StatelessWidget {
  const LumioApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Lumio',
    debugShowCheckedModeBanner: false,
    theme: buildLumioTheme(),
    home: const StudioPage(),
  );
}

/// Hosts the three tabs and owns navigation, dialogs and snackbars.
/// All app state lives in [LumioController].
class StudioPage extends StatefulWidget {
  const StudioPage({super.key});

  @override
  State<StudioPage> createState() => _StudioPageState();
}

class _StudioPageState extends State<StudioPage> {
  final _controller = LumioController();
  int _tab = 0;

  @override
  void initState() {
    super.initState();
    _controller.init();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _selectTab(int index) => setState(() => _tab = index);

  void _openGenerate() {
    _controller.clearError();
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) =>
            GenerateScreen(controller: _controller, onGenerate: _generate),
      ),
    );
  }

  Future<void> _generate() async {
    final job = await _controller.generate();
    if (job == null || !mounted) return;
    if (job.imagePath == null) {
      showSnack(
        context,
        'Image created, but it could not be saved to this phone.',
      );
    }
    await _openImage(job);
  }

  Future<void> _openImage(Job job) => Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => ImageDetailScreen(
        job: job,
        baseUrl: _controller.api.baseUrl,
        onSave: () => _save(job),
        onDelete: () => _delete(job),
        onReuse: () => _reuse(job),
      ),
    ),
  );

  void _reuse(Job job) {
    _controller.reuse(job);
    // Return to the tabs first so Generate screens never stack up.
    Navigator.of(context).popUntil((route) => route.isFirst);
    _openGenerate();
  }

  Future<bool> _delete(Job job) async {
    final confirmed = await showConfirmDialog(
      context,
      title: 'Delete this image?',
      message: 'This removes the saved copy from this phone.',
      confirmLabel: 'Delete',
    );
    if (!confirmed) return false;
    await _controller.deleteJob(job);
    if (mounted) showSnack(context, 'Image deleted');
    return true;
  }

  Future<void> _clearHistory() async {
    final confirmed = await showConfirmDialog(
      context,
      title: 'Clear your library?',
      message:
          'This removes every saved image from this phone. Files on the generator PC are not affected.',
      confirmLabel: 'Clear all',
    );
    if (!confirmed) return;
    await _controller.clearHistory();
    if (mounted) showSnack(context, 'Library cleared');
  }

  Future<void> _save(Job job) async {
    try {
      await _controller.saveToGallery(job);
      if (mounted) showSnack(context, 'Saved to your gallery');
    } catch (e) {
      if (mounted) showSnack(context, describeError(e));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: ListenableBuilder(
          listenable: _controller,
          builder: (context, _) => IndexedStack(
            index: _tab,
            children: [
              CreateScreen(
                controller: _controller,
                onCreate: _openGenerate,
                onOpenSettings: () => _selectTab(2),
              ),
              LibraryScreen(
                controller: _controller,
                onCreate: () => _selectTab(0),
                onShowProgress: _openGenerate,
                onOpenImage: _openImage,
                onSaveImage: _save,
              ),
              SettingsScreen(
                controller: _controller,
                onClearHistory: _clearHistory,
              ),
            ],
          ),
        ),
      ),
      bottomNavigationBar: _NavBar(selected: _tab, onSelected: _selectTab),
    );
  }
}

class _NavBar extends StatelessWidget {
  const _NavBar({required this.selected, required this.onSelected});

  final int selected;
  final ValueChanged<int> onSelected;

  static const _items = [
    (Icons.home_rounded, 'Create'),
    (Icons.photo_library_outlined, 'Gallery'),
    (Icons.settings_outlined, 'Settings'),
  ];

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(top: BorderSide(color: AppColors.border, width: 0.8)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Row(
            children: [
              for (final (index, (icon, label)) in _items.indexed)
                Expanded(
                  child: Center(
                    heightFactor: 1,
                    child: _NavItem(
                      icon: icon,
                      label: label,
                      selected: index == selected,
                      onTap: () => onSelected(index),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = selected ? AppColors.accent : AppColors.textMuted;
    final radius = BorderRadius.circular(20);
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: radius,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
          decoration: BoxDecoration(
            color: selected ? AppColors.accentSoft : Colors.transparent,
            borderRadius: radius,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 24, color: color),
              const SizedBox(height: 3),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  color: selected ? AppColors.accentLight : AppColors.textMuted,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
