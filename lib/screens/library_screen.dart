import 'package:flutter/material.dart';

import '../models/ai_model.dart';
import '../models/job.dart';
import '../state/lumio_controller.dart';
import '../theme/app_theme.dart';
import '../widgets/job_image.dart';
import '../widgets/model_art.dart';
import '../widgets/ui.dart';

class LibraryScreen extends StatefulWidget {
  const LibraryScreen({
    required this.controller,
    required this.onCreate,
    required this.onShowProgress,
    required this.onOpenImage,
    required this.onSaveImage,
    super.key,
  });

  final LumioController controller;
  final VoidCallback onCreate;
  final VoidCallback onShowProgress;
  final ValueChanged<Job> onOpenImage;
  final ValueChanged<Job> onSaveImage;

  @override
  State<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends State<LibraryScreen> {
  static const _all = 'all';
  static const _gridPadding = 16.0;
  static const _gridSpacing = 12.0;

  final _search = TextEditingController();
  bool _searchOpen = false;
  bool _compact = false;
  String _filter = _all;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _toggleSearch() => setState(() {
    _searchOpen = !_searchOpen;
    if (!_searchOpen) _search.clear();
  });

  @override
  Widget build(BuildContext context) {
    final history = widget.controller.history;
    final query = _search.text.trim().toLowerCase();

    final counts = <String, int>{};
    for (final job in history) {
      counts.update(job.modelId, (n) => n + 1, ifAbsent: () => 1);
    }
    // Only offer filters for models that actually have images.
    final filterModels = [
      for (final model in [...AiModel.all, AiModel.sana])
        if (counts.containsKey(model.id)) model,
    ];
    final filter = counts.containsKey(_filter) ? _filter : _all;
    // Show the in-progress tile only where the new image will land.
    final busy =
        widget.controller.busy &&
        query.isEmpty &&
        (filter == _all || filter == widget.controller.model.id);
    final visible = [
      for (final job in history)
        if ((filter == _all || job.modelId == filter) &&
            (query.isEmpty || job.prompt.toLowerCase().contains(query)))
          job,
    ];

    // Decode thumbnails at tile size instead of full resolution.
    final columns = _compact ? 3 : 2;
    final tileWidth =
        (MediaQuery.sizeOf(context).width -
            _gridPadding * 2 -
            _gridSpacing * (columns - 1)) /
        columns;
    final cacheWidth = (tileWidth * MediaQuery.devicePixelRatioOf(context))
        .round();

    return CustomScrollView(
      slivers: [
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: ScreenTitle(
                        'Library',
                        subtitle:
                            '${history.length} ${history.length == 1 ? 'image' : 'images'} · ${formatBytes(widget.controller.storageBytes)}',
                      ),
                    ),
                    IconSquareButton(
                      icon: _searchOpen
                          ? Icons.close_rounded
                          : Icons.search_rounded,
                      tooltip: _searchOpen ? 'Close search' : 'Search prompts',
                      active: _searchOpen,
                      onPressed: history.isEmpty ? null : _toggleSearch,
                    ),
                    const SizedBox(width: 10),
                    IconSquareButton(
                      icon: _compact
                          ? Icons.grid_view_rounded
                          : Icons.apps_rounded,
                      tooltip: _compact ? 'Larger tiles' : 'Smaller tiles',
                      onPressed: history.isEmpty
                          ? null
                          : () => setState(() => _compact = !_compact),
                    ),
                  ],
                ),
                if (_searchOpen) ...[
                  const SizedBox(height: 14),
                  TextField(
                    controller: _search,
                    autofocus: true,
                    onChanged: (_) => setState(() {}),
                    textInputAction: TextInputAction.search,
                    decoration: const InputDecoration(
                      hintText: 'Search prompts…',
                      prefixIcon: Icon(Icons.search_rounded, size: 20),
                      contentPadding: EdgeInsets.symmetric(vertical: 12),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
        if (filterModels.length > 1)
          SliverPersistentHeader(
            pinned: true,
            delegate: _FilterBarDelegate(
              ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 10,
                ),
                children: [
                  _FilterChip(
                    label: 'All',
                    count: history.length,
                    selected: filter == _all,
                    onTap: () => setState(() => _filter = _all),
                  ),
                  for (final model in filterModels) ...[
                    const SizedBox(width: 8),
                    _FilterChip(
                      label: model.shortName,
                      modelId: model.id,
                      count: counts[model.id]!,
                      selected: filter == model.id,
                      onTap: () => setState(() => _filter = model.id),
                    ),
                  ],
                ],
              ),
            ),
          ),
        if (history.isEmpty && !busy)
          SliverFillRemaining(
            hasScrollBody: false,
            child: _EmptyLibrary(onCreate: widget.onCreate),
          )
        else if (visible.isEmpty && !busy)
          SliverFillRemaining(
            hasScrollBody: false,
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'No images match “${_search.text.trim()}”.',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextButton(
                      onPressed: () => setState(_search.clear),
                      child: const Text('Clear search'),
                    ),
                  ],
                ),
              ),
            ),
          )
        else
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(
              _gridPadding,
              8,
              _gridPadding,
              24,
            ),
            sliver: SliverGrid.builder(
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: columns,
                mainAxisSpacing: _gridSpacing,
                crossAxisSpacing: _gridSpacing,
                childAspectRatio: _compact ? 0.8 : 0.85,
              ),
              itemCount: visible.length + (busy ? 1 : 0),
              itemBuilder: (context, index) {
                if (busy && index == 0) {
                  return _PendingTile(
                    controller: widget.controller,
                    onTap: widget.onShowProgress,
                  );
                }
                final job = visible[index - (busy ? 1 : 0)];
                return _ImageTile(
                  key: ValueKey(job.id),
                  job: job,
                  baseUrl: widget.controller.api.baseUrl,
                  cacheWidth: cacheWidth,
                  showSave: !_compact,
                  onTap: () => widget.onOpenImage(job),
                  onSave: () => widget.onSaveImage(job),
                );
              },
            ),
          ),
      ],
    );
  }
}

class _ImageTile extends StatelessWidget {
  const _ImageTile({
    required this.job,
    required this.baseUrl,
    required this.cacheWidth,
    required this.showSave,
    required this.onTap,
    required this.onSave,
    super.key,
  });

  final Job job;
  final String baseUrl;
  final int cacheWidth;
  final bool showSave;
  final VoidCallback onTap;
  final VoidCallback onSave;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(18),
      child: Stack(
        fit: StackFit.expand,
        children: [
          JobImage(job: job, baseUrl: baseUrl, cacheWidth: cacheWidth),
          // Ink must sit above the image to be visible.
          Material(
            type: MaterialType.transparency,
            child: Semantics(
              button: true,
              label: job.prompt.isEmpty
                  ? 'Open image'
                  : 'Open image: ${job.prompt}',
              excludeSemantics: true,
              child: InkWell(onTap: onTap),
            ),
          ),
          if (showSave)
            Positioned(
              right: 8,
              bottom: 8,
              child: IconButton(
                tooltip: 'Save to gallery',
                onPressed: onSave,
                icon: const Icon(Icons.download_rounded, size: 18),
                style: IconButton.styleFrom(
                  backgroundColor: Colors.black.withValues(alpha: 0.6),
                  foregroundColor: Colors.white,
                  fixedSize: const Size.square(36),
                  minimumSize: const Size.square(36),
                  side: BorderSide(color: Colors.white.withValues(alpha: 0.2)),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _EmptyLibrary extends StatelessWidget {
  const _EmptyLibrary({required this.onCreate});

  final VoidCallback onCreate;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                color: AppColors.surfaceElevated,
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.border),
              ),
              child: const Icon(
                Icons.photo_library_outlined,
                size: 28,
                color: AppColors.textMuted,
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'Your images will live here',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'Everything you generate is saved to this phone automatically.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.textSecondary, fontSize: 14),
            ),
            const SizedBox(height: 20),
            FilledButton.icon(
              onPressed: onCreate,
              icon: const Icon(Icons.auto_awesome_rounded, size: 18),
              label: const Text('Create an image'),
            ),
          ],
        ),
      ),
    );
  }
}

class _FilterBarDelegate extends SliverPersistentHeaderDelegate {
  const _FilterBarDelegate(this.child);

  final Widget child;

  @override
  double get minExtent => 60;

  @override
  double get maxExtent => 60;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) => ColoredBox(color: AppColors.scaffoldBackground, child: child);

  @override
  bool shouldRebuild(covariant _FilterBarDelegate oldDelegate) =>
      oldDelegate.child != child;
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.count,
    required this.selected,
    required this.onTap,
    this.modelId,
  });

  final String label;
  final int count;
  final bool selected;
  final VoidCallback onTap;
  final String? modelId;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(20);
    final foreground = selected ? Colors.white : AppColors.textSecondary;
    final model = modelId;
    return Semantics(
      button: true,
      selected: selected,
      label: '$label, $count images',
      excludeSemantics: true,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: onTap,
          borderRadius: radius,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            padding: EdgeInsets.fromLTRB(model == null ? 14 : 5, 4, 6, 4),
            decoration: BoxDecoration(
              color: selected ? AppColors.accent : AppColors.surfaceCard,
              borderRadius: radius,
              border: Border.all(
                color: selected ? AppColors.accent : AppColors.border,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (model != null) ...[
                  ModelThumbnail(
                    modelId: model,
                    width: 26,
                    height: 26,
                    borderRadius: 13,
                  ),
                  const SizedBox(width: 8),
                ],
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                    color: foreground,
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  constraints: const BoxConstraints(minWidth: 24),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 7,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: selected
                        ? Colors.white.withValues(alpha: 0.22)
                        : AppColors.surfaceElevated,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    '$count',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: foreground,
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

/// Placeholder for the image that is still rendering.
class _PendingTile extends StatelessWidget {
  const _PendingTile({required this.controller, required this.onTap});

  final LumioController controller;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final total = controller.totalSteps;
    // Indeterminate until the first step arrives.
    final progress = total > 0 && controller.completedSteps > 0
        ? controller.completedSteps / total
        : null;
    return Semantics(
      button: true,
      label: 'Image in progress. Open progress.',
      excludeSemantics: true,
      child: Material(
        borderRadius: BorderRadius.circular(18),
        clipBehavior: Clip.antiAlias,
        color: AppColors.surfaceCard,
        child: InkWell(
          onTap: onTap,
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: RadialGradient(
                center: const Alignment(-0.4, -0.5),
                radius: 1.2,
                colors: [
                  AppColors.accent.withValues(alpha: 0.35),
                  AppColors.surfaceCard,
                ],
              ),
              border: Border.all(color: AppColors.border),
              borderRadius: BorderRadius.circular(18),
            ),
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox.square(
                    dimension: 36,
                    child: CircularProgressIndicator(
                      value: progress,
                      strokeWidth: 3,
                      backgroundColor: AppColors.surfaceElevated,
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Creating…',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  if (total > 0) ...[
                    const SizedBox(height: 2),
                    Text(
                      'Step ${controller.completedSteps} of $total',
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
