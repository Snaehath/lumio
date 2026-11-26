import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Image placeholder shown while a generation runs: a softly drifting glow
/// inside a frame of the final aspect ratio, a shimmering title and a slim
/// step progress bar.
class GeneratingView extends StatefulWidget {
  const GeneratingView({
    required this.aspectRatio,
    required this.completedSteps,
    required this.totalSteps,
    required this.statusMessage,
    required this.prompt,
    super.key,
  });

  final double aspectRatio;
  final int completedSteps;
  final int totalSteps;
  final String statusMessage;
  final String prompt;

  @override
  State<GeneratingView> createState() => _GeneratingViewState();
}

class _GeneratingViewState extends State<GeneratingView>
    with SingleTickerProviderStateMixin {
  late final _animation = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 6),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _animation.stop();
    } else if (!_animation.isAnimating) {
      _animation.repeat();
    }
  }

  @override
  void dispose() {
    _animation.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final total = widget.totalSteps;
    final progress = total > 0
        ? (widget.completedSteps / total).clamp(0.0, 1.0)
        : 0.0;
    final maxFrameHeight = MediaQuery.sizeOf(context).height * 0.5;

    return Semantics(
      liveRegion: true,
      label:
          'Creating image. ${widget.statusMessage} ${(progress * 100).round()} percent.',
      excludeSemantics: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _ShimmerText('Creating image', animation: _animation),
          const SizedBox(height: 14),
          Center(
            child: ConstrainedBox(
              constraints: BoxConstraints(maxHeight: maxFrameHeight),
              child: AspectRatio(
                aspectRatio: widget.aspectRatio,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(24),
                  child: RepaintBoundary(
                    child: CustomPaint(painter: _GlowPainter(_animation)),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(
                child: Text(
                  widget.statusMessage,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
              if (total > 0)
                Text(
                  'Step ${widget.completedSteps} of $total',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textSecondary,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: TweenAnimationBuilder<double>(
              tween: Tween(end: progress),
              duration: const Duration(milliseconds: 400),
              builder: (context, value, _) =>
                  LinearProgressIndicator(value: value, minHeight: 4),
            ),
          ),
          if (widget.prompt.isNotEmpty) ...[
            const SizedBox(height: 22),
            Text(
              widget.prompt,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 14,
                height: 1.45,
                color: AppColors.textMuted,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _ShimmerText extends StatelessWidget {
  const _ShimmerText(this.text, {required this.animation});

  final String text;
  final Animation<double> animation;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: animation,
      builder: (context, child) {
        // Sweep the highlight across twice per animation cycle.
        final t = (animation.value * 2) % 1;
        return ShaderMask(
          blendMode: BlendMode.srcIn,
          shaderCallback: (bounds) => LinearGradient(
            colors: const [
              AppColors.textMuted,
              AppColors.textPrimary,
              AppColors.textMuted,
            ],
            stops: [t - 0.3, t, t + 0.3].map((s) => s.clamp(0.0, 1.0)).toList(),
          ).createShader(bounds),
          child: child,
        );
      },
      child: Text(
        text,
        style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
      ),
    );
  }
}

/// Three large soft colour fields drifting slowly over a dark card — the
/// "image coming into focus" placeholder. Repaints straight from the
/// animation, without rebuilding widgets.
class _GlowPainter extends CustomPainter {
  _GlowPainter(this.animation) : super(repaint: animation);

  final Animation<double> animation;

  static const _blobs = [
    (Color(0xFFFF6A1A), 0.0, 0.5), // brand orange
    (Color(0xFFE2557A), 2.1, 0.32), // warm rose
    (Color(0xFFFFC38A), 4.2, 0.28), // soft peach
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(rect, Paint()..color = AppColors.surfaceCard);

    final t = animation.value * 2 * math.pi;
    final radius = size.longestSide * 0.6;
    for (final (color, phase, alpha) in _blobs) {
      final center = Offset(
        size.width * (0.5 + 0.32 * math.cos(t + phase)),
        size.height * (0.5 + 0.28 * math.sin(t * 2 + phase)),
      );
      canvas.drawCircle(
        center,
        radius,
        Paint()
          ..shader = RadialGradient(
            colors: [
              color.withValues(alpha: alpha),
              color.withValues(alpha: 0),
            ],
          ).createShader(Rect.fromCircle(center: center, radius: radius)),
      );
    }

    // A faint diagonal light sweep, like the frame is developing.
    final sweep = (animation.value * 1.6 % 1.6) - 0.3;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Colors.white.withValues(alpha: 0),
            Colors.white.withValues(alpha: 0.07),
            Colors.white.withValues(alpha: 0),
          ],
          stops: [
            (sweep - 0.15).clamp(0.0, 1.0),
            sweep.clamp(0.0, 1.0),
            (sweep + 0.15).clamp(0.0, 1.0),
          ],
        ).createShader(rect),
    );
  }

  @override
  bool shouldRepaint(covariant _GlowPainter oldDelegate) =>
      oldDelegate.animation != animation;
}
