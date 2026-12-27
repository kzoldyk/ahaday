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

/// Quiet editorial category label: muted dot + small neutral text.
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
    final dotColor = meta.accentFor(palette.isDark);

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 8 : 10,
        vertical: compact ? 4 : 5,
      ),
      decoration: BoxDecoration(
        color: palette.primaryPale,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: compact ? 6 : 7,
            height: compact ? 6 : 7,
            decoration: BoxDecoration(
              color: dotColor,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 6),
          Text(
            meta.shortLabel,
            style: TextStyle(
              fontSize: compact ? 11 : 12,
              fontWeight: FontWeight.w600,
              color: palette.textSecondary,
              height: 1.1,
            ),
          ),
        ],
      ),
    );
  }
}

/// Descriptor for a single item inside [DockedTabBar].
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

/// Crisp docked iOS-style bottom tab bar with translucent BackdropFilter
/// (solid fallback for reduced motion), 0.5px top hairline border, and
/// SafeArea padding. Active item uses sharp filled icon + primary ink.
class DockedTabBar extends StatelessWidget {
  final List<PillNavItem> items;
  final int currentIndex;
  final ValueChanged<int> onTap;

  const DockedTabBar({
    super.key,
    required this.items,
    required this.currentIndex,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final reduce = shouldReduceMotion(context);
    final fillColor = reduce
        ? palette.bg
        : palette.bg.withValues(alpha: palette.isDark ? 0.88 : 0.90);

    final bar = DecoratedBox(
      decoration: BoxDecoration(
        color: fillColor,
        border: Border(
          top: BorderSide(color: palette.border, width: 0.5),
        ),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 58,
          child: Row(
            children: [
              for (int i = 0; i < items.length; i++)
                Expanded(
                  child: _DockedTabButton(
                    item: items[i],
                    selected: i == currentIndex,
                    onTap: () => onTap(i),
                  ),
                ),
            ],
          ),
        ),
      ),
    );

    if (reduce) return bar;
    return ClipRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
        child: bar,
      ),
    );
  }
}

class _DockedTabButton extends StatelessWidget {
  final PillNavItem item;
  final bool selected;
  final VoidCallback onTap;

  const _DockedTabButton({
    required this.item,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final color = selected ? palette.primary : palette.textTertiary;

    return Semantics(
      button: true,
      selected: selected,
      label: item.label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minWidth: 44, minHeight: 48),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                selected ? item.activeIcon : item.icon,
                size: 22,
                color: color,
              ),
              const SizedBox(height: 3),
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
    );
  }
}

/// Clean single-arc progress ring for daily goal tracking.
/// Uses the quiet [AppPalette.accent] emerald stroke on a hairline track.
class GrowthRing extends StatelessWidget {
  final double progress;
  final double size;
  final double strokeWidth;
  final String? centerText;
  final String? centerSubtext;
  final Widget? child;

  const GrowthRing({
    super.key,
    required this.progress,
    this.size = 84,
    this.strokeWidth = 5,
    this.centerText,
    this.centerSubtext,
    this.child,
  });

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final reduce = shouldReduceMotion(context);
    final duration = reduce ? Duration.zero : const Duration(milliseconds: 220);
    final target = progress.clamp(0.0, 1.0).toDouble();

    Widget centerContent() {
      if (child != null) return child!;
      if (centerText == null) return const SizedBox.shrink();
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            centerText!,
            style: TextStyle(
              fontSize: size * 0.24,
              fontWeight: FontWeight.w700,
              color: palette.textPrimary,
              height: 1.05,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          if (centerSubtext != null) ...[
            const SizedBox(height: 2),
            Text(
              centerSubtext!,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w500,
                color: palette.textTertiary,
                height: 1.05,
                fontFeatures: const [FontFeature.tabularFigures()],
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
        tween: Tween<double>(begin: 0, end: target),
        duration: duration,
        curve: kEaseOut,
        builder: (context, animatedProgress, staticChild) {
          return CustomPaint(
            painter: _GrowthRingPainter(
              progress: animatedProgress,
              strokeWidth: strokeWidth,
              arcColor: palette.accent,
              trackColor: palette.border,
            ),
            child: Center(child: staticChild),
          );
        },
        child: centerContent(),
      ),
    );
  }
}

class _GrowthRingPainter extends CustomPainter {
  final double progress;
  final double strokeWidth;
  final Color arcColor;
  final Color trackColor;

  _GrowthRingPainter({
    required this.progress,
    required this.strokeWidth,
    required this.arcColor,
    required this.trackColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (math.min(size.width, size.height) - strokeWidth) / 2;
    const startAngle = -math.pi / 2;

    Paint strokePaint(Color color) => Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round
      ..isAntiAlias = true;

    canvas.drawCircle(center, radius, strokePaint(trackColor));
    if (progress > 0) {
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        startAngle,
        2 * math.pi * progress,
        false,
        strokePaint(arcColor),
      );
    }
  }

  @override
  bool shouldRepaint(_GrowthRingPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.strokeWidth != strokeWidth ||
        oldDelegate.arcColor != arcColor ||
        oldDelegate.trackColor != trackColor;
  }
}
