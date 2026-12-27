import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../constants/colors.dart';
import '../constants/motion.dart';
import '../models/lesson.dart';

/// Scales its child down slightly on press with an eased release and optional
/// light haptic tap. Honors [shouldReduceMotion].
class PressableScale extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final double scale;
  final bool enableHaptic;
  final BorderRadius? borderRadius;

  const PressableScale({
    super.key,
    required this.child,
    this.onTap,
    this.onLongPress,
    this.scale = kPressScale,
    this.enableHaptic = true,
    this.borderRadius,
  });

  @override
  State<PressableScale> createState() => _PressableScaleState();
}

class _PressableScaleState extends State<PressableScale> {
  bool _pressed = false;

  bool get _interactive => widget.onTap != null || widget.onLongPress != null;

  void _setPressed(bool value) {
    if (_pressed == value || !mounted) return;
    setState(() => _pressed = value);
  }

  void _handleTap() {
    if (widget.enableHaptic) {
      HapticFeedback.lightImpact();
    }
    widget.onTap?.call();
  }

  @override
  Widget build(BuildContext context) {
    final reduce = shouldReduceMotion(context);
    final duration = reduce
        ? Duration.zero
        : Duration(milliseconds: _pressed ? 120 : 160);
    final targetScale = (!_interactive || reduce || !_pressed)
        ? 1.0
        : widget.scale;

    final scaled = AnimatedScale(
      scale: targetScale,
      duration: duration,
      curve: kEaseOut,
      child: widget.child,
    );

    if (!_interactive) return scaled;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => _setPressed(true),
      onTapUp: (_) => _setPressed(false),
      onTapCancel: () => _setPressed(false),
      onTap: widget.onTap == null ? null : _handleTap,
      onLongPress: widget.onLongPress,
      child: widget.borderRadius != null
          ? ClipRRect(borderRadius: widget.borderRadius!, child: scaled)
          : scaled,
    );
  }
}

/// iOS-style rounded surface card with a crisp 0.5px hairline border.
class InsetCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry? margin;
  final double borderRadius;
  final Color? backgroundColor;
  final Color? borderColor;
  final double borderWidth;
  final VoidCallback? onTap;
  final bool enableHaptic;

  const InsetCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.margin,
    this.borderRadius = 20,
    this.backgroundColor,
    this.borderColor,
    this.borderWidth = 0.5,
    this.onTap,
    this.enableHaptic = true,
  });

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final radius = BorderRadius.circular(borderRadius);
    final card = Container(
      margin: onTap == null ? margin : null,
      padding: padding,
      decoration: BoxDecoration(
        color: backgroundColor ?? palette.surface,
        borderRadius: radius,
        border: Border.all(
          color: borderColor ?? palette.border,
          width: borderWidth,
        ),
      ),
      child: child,
    );

    if (onTap == null) return card;

    final pressable = PressableScale(
      onTap: onTap,
      enableHaptic: enableHaptic,
      borderRadius: radius,
      child: card,
    );
    return margin != null
        ? Padding(padding: margin!, child: pressable)
        : pressable;
  }
}

/// Category pill using CupertinoIcons and theme-aware WCAG AA tint pairs.
class PillarChip extends StatelessWidget {
  final String category;
  final bool compact;

  const PillarChip({
    super.key,
    required this.category,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final meta = metaFor(category);
    final accent = meta.accentFor(palette.isDark);
    final bg = meta.bgFor(palette.isDark);

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 8 : 10,
        vertical: compact ? 3 : 4,
      ),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            meta.icon,
            size: compact ? 11 : 12,
            color: accent,
          ),
          const SizedBox(width: 4),
          Text(
            meta.shortLabel,
            style: TextStyle(
              fontSize: compact ? 11 : 12,
              fontWeight: FontWeight.w600,
              color: accent,
              height: 1.1,
            ),
          ),
        ],
      ),
    );
  }
}

/// Descriptor for a single item inside [FrostedPillNavBar].
class PillNavItem {
  final IconData icon;
  final IconData activeIcon;
  final String label;

  const PillNavItem({
    required this.icon,
    required this.activeIcon,
    required this.label,
  });
}

/// Floating translucent pill tab bar with 0.5px hairline border,
/// BackdropFilter blur (sigma 18), and solid fallback under reduced motion.
class FrostedPillNavBar extends StatelessWidget {
  final List<PillNavItem> items;
  final int currentIndex;
  final ValueChanged<int> onTap;

  const FrostedPillNavBar({
    super.key,
    required this.items,
    required this.currentIndex,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final reduce = shouldReduceMotion(context);
    final radius = BorderRadius.circular(32);

    final fillColor = reduce
        ? palette.surface
        : palette.surface.withValues(alpha: palette.isDark ? 0.78 : 0.84);

    final barContent = Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
      decoration: BoxDecoration(
        color: fillColor,
        borderRadius: radius,
        border: Border.all(color: palette.border, width: 0.5),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: palette.isDark ? 0.35 : 0.08),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.max,
        children: [
          for (int i = 0; i < items.length; i++)
            Expanded(
              child: _PillNavButton(
                item: items[i],
                selected: i == currentIndex,
                onTap: () => onTap(i),
              ),
            ),
        ],
      ),
    );

    final clipped = ClipRRect(
      borderRadius: radius,
      child: reduce
          ? barContent
          : BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
              child: barContent,
            ),
    );

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
        child: clipped,
      ),
    );
  }
}

class _PillNavButton extends StatelessWidget {
  final PillNavItem item;
  final bool selected;
  final VoidCallback onTap;

  const _PillNavButton({
    required this.item,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final color = selected ? palette.primary : palette.textSecondary;

    return Semantics(
      button: true,
      selected: selected,
      label: item.label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minWidth: 44, minHeight: 48),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: selected ? palette.primaryPale : Colors.transparent,
              borderRadius: BorderRadius.circular(26),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  selected ? item.activeIcon : item.icon,
                  size: 20,
                  color: color,
                ),
                const SizedBox(height: 2),
                Text(
                  item.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                    color: color,
                    height: 1.1,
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

/// Crisp concentric botanical progress ring:
/// outer arc tracks stage progress, inner arc tracks daily goal progress.
class GrowthRing extends StatelessWidget {
  final double stageProgress;
  final double dailyProgress;
  final double size;
  final double strokeWidth;
  final String? centerText;
  final String? centerSubtext;
  final Widget? child;

  const GrowthRing({
    super.key,
    required this.stageProgress,
    required this.dailyProgress,
    this.size = 92,
    this.strokeWidth = 6,
    this.centerText,
    this.centerSubtext,
    this.child,
  });

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final reduce = shouldReduceMotion(context);
    final duration = reduce ? Duration.zero : const Duration(milliseconds: 220);

    final targetStage = stageProgress.clamp(0.0, 1.0).toDouble();
    final targetDaily = dailyProgress.clamp(0.0, 1.0).toDouble();

    Widget centerContent() {
      if (child != null) return child!;
      if (centerText == null) return const SizedBox.shrink();
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            centerText!,
            style: TextStyle(
              fontSize: size * 0.22,
              fontWeight: FontWeight.w700,
              color: palette.textPrimary,
              height: 1.05,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          if (centerSubtext != null) ...[
            const SizedBox(height: 1),
            Text(
              centerSubtext!,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w500,
                color: palette.textSecondary,
                height: 1.05,
              ),
            ),
          ],
        ],
      );
    }

    return SizedBox(
      width: size,
      height: size,
      child: TweenAnimationBuilder<double>(
        tween: Tween<double>(begin: 0, end: targetStage),
        duration: duration,
        curve: kEaseOut,
        builder: (context, animatedStage, _) {
          return TweenAnimationBuilder<double>(
            tween: Tween<double>(begin: 0, end: targetDaily),
            duration: duration,
            curve: kEaseOut,
            builder: (context, animatedDaily, staticChild) {
              return CustomPaint(
                painter: _GrowthRingPainter(
                  stageProgress: animatedStage,
                  dailyProgress: animatedDaily,
                  strokeWidth: strokeWidth,
                  outerColor: palette.primary,
                  innerColor: palette.primaryLight,
                  trackColor: palette.border,
                ),
                child: Center(child: staticChild),
              );
            },
            child: centerContent(),
          );
        },
      ),
    );
  }
}

class _GrowthRingPainter extends CustomPainter {
  final double stageProgress;
  final double dailyProgress;
  final double strokeWidth;
  final Color outerColor;
  final Color innerColor;
  final Color trackColor;

  _GrowthRingPainter({
    required this.stageProgress,
    required this.dailyProgress,
    required this.strokeWidth,
    required this.outerColor,
    required this.innerColor,
    required this.trackColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final outerRadius = (math.min(size.width, size.height) - strokeWidth) / 2;
    final gap = strokeWidth * 0.65;
    final innerRadius = math.max(0.0, outerRadius - strokeWidth - gap);

    const startAngle = -math.pi / 2;

    Paint strokePaint(Color color) => Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round
      ..isAntiAlias = true;

    // Outer track + arc (stage progress)
    canvas.drawCircle(center, outerRadius, strokePaint(trackColor));
    if (stageProgress > 0) {
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: outerRadius),
        startAngle,
        2 * math.pi * stageProgress,
        false,
        strokePaint(outerColor),
      );
    }

    // Inner track + arc (daily goal progress)
    if (innerRadius > strokeWidth) {
      canvas.drawCircle(
        center,
        innerRadius,
        strokePaint(trackColor.withValues(alpha: 0.65)),
      );
      if (dailyProgress > 0) {
        canvas.drawArc(
          Rect.fromCircle(center: center, radius: innerRadius),
          startAngle,
          2 * math.pi * dailyProgress,
          false,
          strokePaint(innerColor),
        );
      }
    }
  }

  @override
  bool shouldRepaint(_GrowthRingPainter oldDelegate) {
    return oldDelegate.stageProgress != stageProgress ||
        oldDelegate.dailyProgress != dailyProgress ||
        oldDelegate.strokeWidth != strokeWidth ||
        oldDelegate.outerColor != outerColor ||
        oldDelegate.innerColor != innerColor ||
        oldDelegate.trackColor != trackColor;
  }
}
