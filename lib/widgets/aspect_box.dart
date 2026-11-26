import 'package:flutter/material.dart';

import '../models/aspect.dart';
import '../theme/app_theme.dart';

class AspectBox extends StatelessWidget {
  const AspectBox({
    required this.option,
    required this.selected,
    required this.onTap,
    super.key,
  });

  final AspectOption option;
  final bool selected;
  final VoidCallback? onTap;

  static const _iconSide = 22.0;

  @override
  Widget build(BuildContext context) {
    final ratio = option.value;
    final color = selected ? AppColors.accent : AppColors.textMuted;
    final radius = BorderRadius.circular(16);

    return Semantics(
      button: true,
      selected: selected,
      label: 'Aspect ratio ${option.label}',
      excludeSemantics: true,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: onTap,
          borderRadius: radius,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            padding: const EdgeInsets.symmetric(vertical: 14),
            decoration: BoxDecoration(
              color: selected ? AppColors.accentSoft : AppColors.surfaceCard,
              borderRadius: radius,
              border: Border.all(
                color: selected ? AppColors.accent : AppColors.border,
                width: selected ? 1.6 : 1,
              ),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox.square(
                  dimension: _iconSide,
                  child: Center(
                    child: Container(
                      width: ratio >= 1 ? _iconSide : _iconSide * ratio,
                      height: ratio >= 1 ? _iconSide / ratio : _iconSide,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(4),
                        border: Border.all(color: color, width: 1.6),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  option.label,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: selected
                        ? AppColors.accentLight
                        : AppColors.textSecondary,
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
