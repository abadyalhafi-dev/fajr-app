import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import 'drawings.dart';

/// Building blocks shared by all screens.

/// The purple patterned block at the top of a screen.
class TopBlock extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  const TopBlock({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.fromLTRB(24, 14, 24, 22),
  });

  @override
  Widget build(BuildContext context) => ClipRRect(
        borderRadius: const BorderRadius.vertical(bottom: Radius.circular(36)),
        child: ColoredBox(
          color: context.palette.top,
          child: Stack(
            children: [
              // On its own layer, so the ticking clock doesn't redraw it.
              const Positioned.fill(
                child: RepaintBoundary(
                    child: CustomPaint(painter: PatternPainter())),
              ),
              SafeArea(
                bottom: false,
                child: Padding(
                  padding: padding,
                  child: SizedBox(width: double.infinity, child: child),
                ),
              ),
            ],
          ),
        ),
      );
}

/// Screen title in the decorative font.
class ScreenTitle extends StatelessWidget {
  final String text;
  final double size;
  final TextAlign? align;
  const ScreenTitle(this.text, {super.key, this.size = 28, this.align});

  @override
  Widget build(BuildContext context) => Semantics(
        header: true,
        child: Text(text,
            textAlign: align,
            style: TextStyle(
                fontFamily: AppTheme.headingFont,
                fontWeight: FontWeight.w600,
                fontSize: size,
                height: 1.25,
                color: Palette.onTop)),
      );
}

class AppCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  const AppCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
  });

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        color: p.card,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: p.edge),
      ),
      child: child,
    );
  }
}

class CardTitle extends StatelessWidget {
  final String text;
  const CardTitle(this.text, {super.key});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 12, bottom: 6),
        child: Semantics(
          header: true,
          child: Text(text,
              style: TextStyle(
                  fontSize: 17,
                  height: 1.3,
                  fontWeight: FontWeight.w800,
                  color: context.palette.brand)),
        ),
      );
}

/// One line of a settings card: icon, words, and a control at the end.
class SettingRow extends StatelessWidget {
  final Widget? leading;
  final String title;
  final String? subtitle;
  final Widget? trailing;
  final bool bold;
  final bool divider;
  final VoidCallback? onTap;
  const SettingRow({
    super.key,
    this.leading,
    required this.title,
    this.subtitle,
    this.trailing,
    this.bold = false,
    this.divider = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final row = Container(
      constraints: BoxConstraints(minHeight: subtitle == null ? 52 : 64),
      padding: const EdgeInsets.symmetric(vertical: 4),
      decoration: divider
          ? BoxDecoration(border: Border(top: BorderSide(color: p.edge)))
          : null,
      child: Row(
        children: [
          if (leading != null) ...[leading!, const SizedBox(width: 14)],
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: TextStyle(
                        fontSize: 18,
                        height: 1.3,
                        fontWeight: bold ? FontWeight.w700 : FontWeight.w500,
                        color: p.text)),
                if (subtitle != null)
                  Text(subtitle!,
                      style: TextStyle(
                          fontSize: 14, height: 1.35, color: p.muted)),
              ],
            ),
          ),
          if (trailing != null) ...[const SizedBox(width: 12), trailing!],
        ],
      ),
    );
    if (onTap == null) return row;
    return Material(
      type: MaterialType.transparency,
      child: InkWell(
          onTap: onTap, borderRadius: BorderRadius.circular(12), child: row),
    );
  }
}

class AppSwitch extends StatelessWidget {
  final bool value;
  final String label; // read aloud by the phone's screen reader
  final ValueChanged<bool> onChanged;
  const AppSwitch(
      {super.key,
      required this.value,
      required this.label,
      required this.onChanged});

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Semantics(
      toggled: value,
      label: label,
      button: true,
      excludeSemantics: true,
      onTap: () => onChanged(!value),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => onChanged(!value),
        child: SizedBox(
          width: 52,
          height: 48,
          child: Center(
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 160),
              width: 52,
              height: 30,
              padding: const EdgeInsets.all(3),
              alignment: value
                  ? AlignmentDirectional.centerEnd
                  : AlignmentDirectional.centerStart,
              decoration: BoxDecoration(
                color: value ? p.switchOn : p.soft,
                borderRadius: BorderRadius.circular(15),
              ),
              child: Container(
                width: 24,
                height: 24,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: value ? Colors.white : p.muted,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A slider with the amber star as its handle.
class StarSlider extends StatelessWidget {
  final double value;
  final double min;
  final double max;
  final int divisions;
  final String Function(double) describe; // for the screen reader
  final ValueChanged<double> onChanged;
  final ValueChanged<double> onChangeEnd;
  const StarSlider({
    super.key,
    required this.value,
    required this.min,
    required this.max,
    required this.divisions,
    required this.describe,
    required this.onChanged,
    required this.onChangeEnd,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return SliderTheme(
      data: SliderThemeData(
        trackHeight: 6,
        activeTrackColor: p.line,
        inactiveTrackColor: p.soft,
        activeTickMarkColor: Colors.transparent,
        inactiveTickMarkColor: Colors.transparent,
        overlayColor: p.amber.withValues(alpha: 0.18),
        thumbColor: p.amber,
        thumbShape: _StarThumb(p.amber, p.card),
        showValueIndicator: ShowValueIndicator.never,
      ),
      child: Slider(
        value: value.clamp(min, max).toDouble(),
        min: min,
        max: max,
        divisions: divisions,
        semanticFormatterCallback: describe,
        onChanged: onChanged,
        onChangeEnd: onChangeEnd,
      ),
    );
  }
}

class _StarThumb extends SliderComponentShape {
  final Color color;
  final Color edge;
  const _StarThumb(this.color, this.edge);

  @override
  Size getPreferredSize(bool isEnabled, bool isDiscrete) =>
      const Size.square(28);

  @override
  void paint(
    PaintingContext context,
    Offset center, {
    required Animation<double> activationAnimation,
    required Animation<double> enableAnimation,
    required bool isDiscrete,
    required TextPainter labelPainter,
    required RenderBox parentBox,
    required SliderThemeData sliderTheme,
    required TextDirection textDirection,
    required double value,
    required double textScaleFactor,
    required Size sizeWithOverflow,
  }) =>
      drawStar(context.canvas, center, 14,
          fill: color, stroke: edge, strokeWidth: 2);
}

/// A square soft button holding one icon.
class IconTile extends StatelessWidget {
  final AppIcons icon;
  final String label;
  final VoidCallback onTap;
  final bool onTop; // true on the purple block
  const IconTile(
      {super.key,
      required this.icon,
      required this.label,
      required this.onTap,
      this.onTop = false});

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      onTap: onTap,
      child: Material(
        color: onTop ? Colors.white.withValues(alpha: 0.14) : p.soft,
        borderRadius: BorderRadius.circular(14),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: SizedBox.square(
            dimension: 46,
            child: Center(
              child: AppIcon(icon,
                  size: 22,
                  strokeWidth: onTop ? 2.2 : 1.9,
                  color: onTop ? Palette.onTop : p.strong),
            ),
          ),
        ),
      ),
    );
  }
}

/// A wide rounded button, filled or outlined.
class PillButton extends StatelessWidget {
  final String text;
  final AppIcons? icon;
  final bool filled;
  final bool busy;
  final VoidCallback? onTap;
  const PillButton(
      {super.key,
      required this.text,
      this.icon,
      this.filled = false,
      this.busy = false,
      required this.onTap});

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final color = filled ? p.onBrand : p.brand;
    return Material(
      color: filled ? p.brand : Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: filled ? BorderSide.none : BorderSide(color: p.line, width: 1.5),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: busy ? null : onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 50),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (busy) ...[
                SizedBox.square(
                    dimension: 20,
                    child: CircularProgressIndicator(
                        strokeWidth: 2.4, color: color)),
                const SizedBox(width: 10),
              ] else if (icon != null) ...[
                AppIcon(icon!, size: 22, color: color),
                const SizedBox(width: 10),
              ],
              Flexible(
                child: Text(text,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                        fontSize: 17,
                        height: 1.25,
                        fontWeight: FontWeight.w700,
                        color: color)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Minus, number, plus.
class NumberStepper extends StatelessWidget {
  final int value;
  final int min;
  final int max;
  final bool signed; // show + in front of numbers above zero
  final String label;
  final ValueChanged<int> onChanged;
  const NumberStepper({
    super.key,
    required this.value,
    required this.min,
    required this.max,
    required this.label,
    required this.onChanged,
    this.signed = false,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final shown = signed && value > 0 ? '+$value' : '$value';

    Widget button(AppIcons icon, int step) {
      final allowed = value + step >= min && value + step <= max;
      return Semantics(
        button: true,
        label: '$label ${step > 0 ? '+' : '-'}',
        excludeSemantics: true,
        onTap: allowed ? () => onChanged(value + step) : null,
        child: InkWell(
          onTap: allowed ? () => onChanged(value + step) : null,
          child: SizedBox(
            width: 40,
            height: 48,
            child: Center(
              child: AppIcon(icon,
                  size: 20,
                  strokeWidth: 2.4,
                  color: allowed ? p.brand : p.past),
            ),
          ),
        ),
      );
    }

    return Directionality(
      textDirection: TextDirection.ltr,
      child: Material(
        color: p.soft,
        borderRadius: BorderRadius.circular(14),
        clipBehavior: Clip.antiAlias,
        child: SizedBox(
          width: 116,
          height: 48,
          child: Row(
            children: [
              button(AppIcons.minus, -1),
              Expanded(
                child: Semantics(
                  label: '$label $shown',
                  excludeSemantics: true,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(shown,
                        style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                            color: p.strong)),
                  ),
                ),
              ),
              button(AppIcons.plus, 1),
            ],
          ),
        ),
      ),
    );
  }
}

/// Short message at the bottom of the screen.
void showMessage(BuildContext context, String text, {bool isError = false}) {
  final p = context.palette;
  final messenger = ScaffoldMessenger.of(context);
  messenger.hideCurrentSnackBar();
  messenger.showSnackBar(SnackBar(
    content: Text(text,
        style: TextStyle(
            fontSize: 16,
            height: 1.4,
            fontWeight: FontWeight.w700,
            color: isError ? Colors.white : p.onBrand)),
    backgroundColor: isError ? const Color(0xFFB3261E) : p.brand,
    duration: Duration(seconds: isError ? 8 : 5),
  ));
}
