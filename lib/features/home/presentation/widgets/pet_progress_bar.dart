import 'package:flutter/material.dart';
import 'package:pawpal/core/theme/app_theme.dart';

/// Daily-care progress bar with a sliding pet-emoji thumb at the leading
/// edge of the filled track. The thumb stays fully inside the track bounds
/// from 0% (left edge) to 100% (right edge).
class PetProgressBar extends StatelessWidget {
  const PetProgressBar({
    super.key,
    required this.progress,
    required this.emoji,
    this.height = 36,
    this.thumbSize = 30,
  });

  final double progress;
  final String emoji;
  final double height;
  final double thumbSize;

  @override
  Widget build(BuildContext context) {
    final target = progress.clamp(0.0, 1.0);
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;

    return Semantics(
      label: 'Daily care progress',
      value: '${(target * 100).round()}%',
      child: TweenAnimationBuilder<double>(
        tween: Tween(end: target),
        duration: reduceMotion ? Duration.zero : const Duration(milliseconds: 300),
        curve: Curves.easeOutCubic,
        builder: (context, value, _) {
          return SizedBox(
            height: height,
            child: LayoutBuilder(
              builder: (context, constraints) {
                final trackWidth = constraints.maxWidth;
                final thumbX = (trackWidth - thumbSize) * value;
                return Stack(
                  children: [
                    Positioned(
                      left: 0,
                      right: 0,
                      top: (height - 10) / 2,
                      height: 10,
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(9999),
                        child: ColoredBox(color: context.appColors.surfacePeach),
                      ),
                    ),
                    Positioned(
                      key: const Key('pet-progress-fill'),
                      left: 0,
                      top: (height - 10) / 2,
                      width: trackWidth * value,
                      height: 10,
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(9999),
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: context.appColors.primary,
                            gradient: LinearGradient(
                              colors: [
                                context.appColors.primary,
                                context.appColors.primary.withValues(alpha: 0.65),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                    Positioned(
                      left: thumbX,
                      top: (height - thumbSize) / 2,
                      width: thumbSize,
                      height: thumbSize,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: context.appColors.surfaceCard,
                          border: Border.all(color: context.appColors.primary, width: 1.5),
                          boxShadow: context.appColors.shadowCompact,
                        ),
                        child: Center(
                          child: Text(emoji, style: const TextStyle(fontSize: 16)),
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          );
        },
      ),
    );
  }
}
