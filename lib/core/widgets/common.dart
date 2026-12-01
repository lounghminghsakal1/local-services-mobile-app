import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../error/failure.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import 'skeleton.dart';

// ---------------------------------------------------------------------------
// Buttons
// ---------------------------------------------------------------------------

/// Shrinks its child slightly while pressed, so taps feel physical.
class Pressable extends StatefulWidget {
  const Pressable({super.key, required this.child, this.enabled = true, this.scale = 0.97});
  final Widget child;
  final bool enabled;
  final double scale;

  @override
  State<Pressable> createState() => _PressableState();
}

class _PressableState extends State<Pressable> {
  bool _down = false;

  void _set(bool v) {
    if (widget.enabled && _down != v) setState(() => _down = v);
  }

  @override
  Widget build(BuildContext context) {
    return Listener(
      onPointerDown: (_) => _set(true),
      onPointerUp: (_) => _set(false),
      onPointerCancel: (_) => _set(false),
      child: AnimatedScale(
        scale: _down ? widget.scale : 1,
        duration: const Duration(milliseconds: 110),
        curve: Curves.easeOut,
        child: widget.child,
      ),
    );
  }
}

/// Runs [action] with a light tap haptic (null stays null so buttons still disable).
VoidCallback? withHaptic(VoidCallback? action, {bool strong = false}) => action == null
    ? null
    : () {
        strong ? HapticFeedback.mediumImpact() : HapticFeedback.selectionClick();
        action();
      };

/// Full-width filled button (54 px, radius 14) with a loading state.
class PrimaryButton extends StatelessWidget {
  const PrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.loading = false,
    this.icon,
    this.color,
    this.foreground,
    this.height = 54,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool loading;
  final IconData? icon;
  final Color? color;
  final Color? foreground;
  final double height;

  @override
  Widget build(BuildContext context) {
    final fg = foreground ?? Colors.white;
    final enabled = !loading && onPressed != null;
    return Pressable(
      enabled: enabled,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        width: double.infinity,
        height: height,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(AppRadius.md),
          // Soft coloured glow under the main action.
          boxShadow: enabled
              ? [
                  BoxShadow(
                    color: (color ?? AppColors.iris).withValues(alpha: 0.28),
                    blurRadius: 18,
                    offset: const Offset(0, 8),
                  ),
                ]
              : const [],
        ),
        child: FilledButton(
          onPressed: loading ? null : withHaptic(onPressed, strong: true),
          style: FilledButton.styleFrom(
            backgroundColor: color ?? AppColors.iris,
            foregroundColor: fg,
            minimumSize: Size(64, height),
          ),
          child: loading
              ? SizedBox.square(dimension: 22, child: CircularProgressIndicator(strokeWidth: 2.4, color: fg))
              : Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (icon != null) ...[Icon(icon, size: 20), const SizedBox(width: 8)],
                    Flexible(child: Text(label, overflow: TextOverflow.ellipsis)),
                  ],
                ),
        ),
      ),
    );
  }
}

/// Full-width white button with a hairline border. Pass [color] for a tinted
/// variant (e.g. `AppColors.coralText` for "Cancel booking").
class SecondaryButton extends StatelessWidget {
  const SecondaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.color,
    this.loading = false,
    this.height = 54,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final Color? color;
  final bool loading;
  final double height;

  @override
  Widget build(BuildContext context) {
    final fg = color ?? AppColors.ink;
    final border = color == null
        ? AppColors.line
        : (color == AppColors.coralText ? AppColors.coralLine : color!.withValues(alpha: 0.35));
    return Pressable(
      enabled: !loading && onPressed != null,
      child: SizedBox(
        width: double.infinity,
        height: height,
        child: OutlinedButton(
          onPressed: loading ? null : withHaptic(onPressed),
          style: OutlinedButton.styleFrom(
            foregroundColor: fg,
            side: BorderSide(color: border, width: 1.5),
            minimumSize: Size(64, height),
          ),
          child: loading
              ? SizedBox.square(dimension: 20, child: CircularProgressIndicator(strokeWidth: 2.2, color: fg))
              : Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (icon != null) ...[Icon(icon, size: 20), const SizedBox(width: 8)],
                    Flexible(child: Text(label, overflow: TextOverflow.ellipsis)),
                  ],
                ),
        ),
      ),
    );
  }
}

/// 44 × 44 rounded back button. [dark] for use on Iris / Ink headers.
class BackBox extends StatelessWidget {
  const BackBox({super.key, this.onTap, this.dark = false});
  final VoidCallback? onTap;
  final bool dark;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Back',
      child: Material(
        color: dark ? Colors.white.withValues(alpha: 0.14) : Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          side: dark ? BorderSide.none : const BorderSide(color: AppColors.line),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(AppRadius.md),
          onTap: onTap ?? () => Navigator.of(context).maybePop(),
          child: SizedBox.square(
            dimension: 44,
            child: Icon(Icons.chevron_left_rounded, size: 26, color: dark ? Colors.white : AppColors.ink),
          ),
        ),
      ),
    );
  }
}

/// Screen header from the designs: back box, title (+ subtitle), optional trailing widget.
/// Use as `Scaffold(appBar: TopBar(...))`.
class TopBar extends StatelessWidget implements PreferredSizeWidget {
  const TopBar({super.key, required this.title, this.subtitle, this.trailing, this.onBack, this.showBack = true});
  final String title;
  final String? subtitle;
  final Widget? trailing;
  final VoidCallback? onBack;
  final bool showBack;

  @override
  Size get preferredSize => Size.fromHeight(subtitle == null ? 68 : 74);

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 6),
        child: Row(
          children: [
            if (showBack) ...[BackBox(onTap: onBack), const SizedBox(width: 14)],
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: showBack ? 20 : 28,
                      fontWeight: FontWeight.w800,
                      letterSpacing: showBack ? -0.4 : -0.7,
                    ),
                  ),
                  if (subtitle != null) Text(subtitle!, style: const TextStyle(fontSize: 13, color: AppColors.muted)),
                ],
              ),
            ),
            ?trailing,
          ],
        ),
      ),
    );
  }
}

/// Small square icon button (44 px) used in headers.
class SquareIconButton extends StatelessWidget {
  const SquareIconButton({
    super.key,
    required this.icon,
    required this.onTap,
    required this.tooltip,
    this.background = AppColors.iris,
    this.foreground = Colors.white,
  });
  final IconData icon;
  final VoidCallback? onTap;
  final String tooltip;
  final Color background;
  final Color foreground;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: background,
        borderRadius: BorderRadius.circular(AppRadius.md),
        child: InkWell(
          borderRadius: BorderRadius.circular(AppRadius.md),
          onTap: onTap,
          child: SizedBox.square(dimension: 44, child: Icon(icon, color: foreground)),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Surfaces
// ---------------------------------------------------------------------------

/// White rounded card (radius 20) with a hairline border.
class AppCard extends StatelessWidget {
  const AppCard({
    super.key,
    required this.child,
    this.padding,
    this.onTap,
    this.color,
    this.borderColor,
    this.borderWidth = 1,
    this.radius = AppRadius.lg,
  });

  final Widget child;
  final EdgeInsetsGeometry? padding;
  final VoidCallback? onTap;
  final Color? color;
  final Color? borderColor;
  final double borderWidth;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final card = Material(
      color: color ?? Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(radius),
        side: borderColor == Colors.transparent
            ? BorderSide.none
            : BorderSide(color: borderColor ?? AppColors.line, width: borderWidth),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: withHaptic(onTap),
        child: Padding(padding: padding ?? const EdgeInsets.all(AppSpacing.lg), child: child),
      ),
    );
    return onTap == null ? card : Pressable(scale: 0.985, child: card);
  }
}

enum Tone { iris, coral, mint, neutral, dark }

extension ToneColors on Tone {
  Color get bg => switch (this) {
    Tone.iris => AppColors.irisTint,
    Tone.coral => AppColors.coralTint,
    Tone.mint => AppColors.mintTint,
    Tone.neutral => AppColors.neutralTint,
    Tone.dark => AppColors.ink,
  };

  Color get fg => switch (this) {
    Tone.iris => AppColors.irisDark,
    Tone.coral => AppColors.coralText,
    Tone.mint => AppColors.mintText,
    Tone.neutral => AppColors.muted,
    Tone.dark => Colors.white,
  };

  /// Solid accent for icons / dots.
  Color get solid => switch (this) {
    Tone.iris => AppColors.iris,
    Tone.coral => AppColors.coral,
    Tone.mint => AppColors.mint,
    Tone.neutral => AppColors.muted,
    Tone.dark => AppColors.ink,
  };
}

/// Rounded status pill: tint background, dark readable text.
class Pill extends StatelessWidget {
  const Pill({super.key, required this.label, this.tone = Tone.neutral, this.icon, this.upper = false});
  final String label;
  final Tone tone;
  final IconData? icon;

  /// Small uppercase variant ("REPEAT CUSTOMER").
  final bool upper;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: upper ? 9 : 10, vertical: upper ? 5 : 6),
      decoration: BoxDecoration(color: tone.bg, borderRadius: BorderRadius.circular(100)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[Icon(icon, size: 13, color: tone.fg), const SizedBox(width: 5)],
          Text(
            upper ? label.toUpperCase() : label,
            style: TextStyle(
              color: tone.fg,
              fontSize: upper ? 11 : 12,
              fontWeight: FontWeight.w800,
              letterSpacing: upper ? 0.4 : 0,
            ),
          ),
        ],
      ),
    );
  }
}

/// Round avatar with initials on a tint.
class InitialsAvatar extends StatelessWidget {
  const InitialsAvatar(this.name, {super.key, this.size = 44, this.tone = Tone.iris, this.solid = false});
  final String name;
  final double size;
  final Tone tone;

  /// Solid fill (e.g. Iris circle with white letter).
  final bool solid;

  @override
  Widget build(BuildContext context) {
    final bg = solid ? tone.solid : tone.bg;
    final fg = solid ? (tone == Tone.coral ? AppColors.ink : Colors.white) : tone.solid;
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: bg, shape: BoxShape.circle),
      child: Text(
        Fmt.initials(name),
        style: TextStyle(color: fg, fontWeight: FontWeight.w800, fontSize: size * 0.38),
      ),
    );
  }
}

/// Rounded tinted square with an icon.
class IconTile extends StatelessWidget {
  const IconTile({super.key, required this.icon, this.tone = Tone.iris, this.size = 44, this.solid = false});
  final IconData icon;
  final Tone tone;
  final double size;
  final bool solid;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(color: solid ? tone.solid : tone.bg, borderRadius: BorderRadius.circular(size * 0.32)),
      child: Icon(icon, size: size * 0.5, color: solid ? (tone == Tone.coral ? AppColors.ink : Colors.white) : tone.fg),
    );
  }
}

class SectionTitle extends StatelessWidget {
  const SectionTitle(this.title, {super.key, this.trailing, this.padding});
  final String title;
  final Widget? trailing;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: padding ?? const EdgeInsets.only(bottom: AppSpacing.md),
      child: Row(
        children: [
          Expanded(
            child: Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
          ),
          ?trailing,
        ],
      ),
    );
  }
}

/// Grey info strip at the bottom of a screen.
class InfoNote extends StatelessWidget {
  const InfoNote(this.text, {super.key, this.icon = Icons.info_outline_rounded, this.tone = Tone.neutral});
  final String text;
  final IconData icon;
  final Tone tone;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: tone.bg, borderRadius: BorderRadius.circular(16)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: tone.fg),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: TextStyle(fontSize: 13, height: 1.45, color: tone == Tone.neutral ? AppColors.muted : tone.fg),
            ),
          ),
        ],
      ),
    );
  }
}

/// Three-step progress bar (Accepted / On the job / Done, or 1 of 2).
class StepBar extends StatelessWidget {
  const StepBar({super.key, required this.count, required this.done, this.color = AppColors.iris, this.labels});
  final int count;

  /// How many segments are filled.
  final int done;
  final Color color;
  final List<String>? labels;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (var i = 0; i < count; i++) ...[
          if (i > 0) const SizedBox(width: 6),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  height: 6,
                  decoration: BoxDecoration(
                    color: i < done ? color : AppColors.lineStrong,
                    borderRadius: BorderRadius.circular(6),
                  ),
                ),
                if (labels != null) ...[
                  const SizedBox(height: 6),
                  Text(
                    labels![i],
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: i == done - 1 ? FontWeight.w800 : FontWeight.w600,
                      color: i < done ? AppColors.ink : AppColors.muted,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ],
    );
  }
}

/// Pill-style segmented control (Active · 3 | Past).
class SegmentedTabs extends StatelessWidget {
  const SegmentedTabs({super.key, required this.labels, required this.index, required this.onChanged});
  final List<String> labels;
  final int index;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(color: AppColors.fog, borderRadius: BorderRadius.circular(AppRadius.md)),
      child: Row(
        children: [
          for (var i = 0; i < labels.length; i++) ...[
            if (i > 0) const SizedBox(width: 4),
            Expanded(
              child: Semantics(
                button: true,
                selected: i == index,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () {
                    if (i != index) HapticFeedback.selectionClick();
                    onChanged(i);
                  },
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    height: 40,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: i == index ? Colors.white : Colors.transparent,
                      borderRadius: BorderRadius.circular(11),
                      boxShadow: i == index
                          ? [
                              BoxShadow(
                                color: AppColors.ink.withValues(alpha: 0.08),
                                blurRadius: 6,
                                offset: const Offset(0, 2),
                              ),
                            ]
                          : null,
                    ),
                    child: Text(
                      labels[i],
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: i == index ? FontWeight.w700 : FontWeight.w600,
                        color: i == index ? AppColors.ink : AppColors.muted,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class NavItem {
  const NavItem(this.icon, this.activeIcon, this.label, {this.badge = 0});
  final IconData icon;
  final IconData activeIcon;
  final String label;
  final int badge;
}

/// Bottom navigation matching the designs: icon + label, coloured when active, coral badge.
class AppNavBar extends StatelessWidget {
  const AppNavBar({
    super.key,
    required this.items,
    required this.index,
    required this.onTap,
    this.activeColor = AppColors.iris,
  });

  final List<NavItem> items;
  final int index;
  final ValueChanged<int> onTap;
  final Color activeColor;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: Colors.white,
        border: const Border(top: BorderSide(color: AppColors.line)),
        boxShadow: [
          BoxShadow(color: AppColors.ink.withValues(alpha: 0.04), blurRadius: 16, offset: const Offset(0, -4)),
        ],
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 70,
          child: Row(
            children: [
              for (var i = 0; i < items.length; i++)
                Expanded(
                  child: Semantics(
                    button: true,
                    selected: i == index,
                    label: items[i].label,
                    excludeSemantics: true,
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () {
                        if (i != index) HapticFeedback.selectionClick();
                        onTap(i);
                      },
                      child: _NavTab(item: items[i], active: i == index, color: activeColor),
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

class _NavTab extends StatelessWidget {
  const _NavTab({required this.item, required this.active, required this.color});
  final NavItem item;
  final bool active;
  final Color color;

  @override
  Widget build(BuildContext context) {
    const curve = Curves.easeOutCubic;
    const duration = Duration(milliseconds: 240);
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        // Soft pill that grows behind the active icon.
        AnimatedContainer(
          duration: duration,
          curve: curve,
          width: active ? 58 : 40,
          height: 32,
          decoration: BoxDecoration(
            color: active ? color.withValues(alpha: 0.11) : Colors.transparent,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Center(
            child: Badge(
              isLabelVisible: item.badge > 0,
              backgroundColor: AppColors.coral,
              textColor: AppColors.ink,
              label: Text('${item.badge}', style: const TextStyle(fontWeight: FontWeight.w800)),
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 180),
                transitionBuilder: (child, a) =>
                    ScaleTransition(scale: Tween(begin: 0.8, end: 1.0).animate(a), child: child),
                child: Icon(
                  active ? item.activeIcon : item.icon,
                  key: ValueKey(active),
                  color: active ? color : AppColors.muted,
                  size: 24,
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 4),
        AnimatedDefaultTextStyle(
          duration: duration,
          curve: curve,
          style: TextStyle(
            fontFamily: DefaultTextStyle.of(context).style.fontFamily,
            fontSize: 12,
            fontWeight: active ? FontWeight.w800 : FontWeight.w600,
            color: active ? color : AppColors.muted,
          ),
          child: Text(item.label),
        ),
      ],
    );
  }
}

/// White bottom bar that keeps the primary action above the system inset.
class BottomActionBar extends StatelessWidget {
  const BottomActionBar({super.key, required this.child, this.rounded = false, this.border = true});
  final Widget child;
  final bool rounded;
  final bool border;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        border: border && !rounded ? const Border(top: BorderSide(color: AppColors.line)) : null,
        borderRadius: rounded ? const BorderRadius.vertical(top: Radius.circular(24)) : null,
        boxShadow: rounded
            ? [BoxShadow(color: AppColors.ink.withValues(alpha: 0.06), blurRadius: 24, offset: const Offset(0, -8))]
            : null,
      ),
      child: SafeArea(
        top: false,
        child: Padding(padding: const EdgeInsets.fromLTRB(20, 14, 20, 14), child: child),
      ),
    );
  }
}

/// A column that fills the screen (so `Spacer` pushes buttons to the bottom)
/// but scrolls instead of overflowing on short phones or with the keyboard open.
class FillScroll extends StatelessWidget {
  const FillScroll({super.key, required this.child, this.padding = EdgeInsets.zero});
  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        padding: padding,
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: (constraints.maxHeight - padding.vertical).clamp(0, double.infinity)),
          child: IntrinsicHeight(child: child),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// States
// ---------------------------------------------------------------------------

class EmptyState extends StatelessWidget {
  const EmptyState({super.key, required this.icon, required this.title, this.message, this.action});
  final IconData icon;
  final String title;
  final String? message;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xxl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 96,
              height: 96,
              decoration: const BoxDecoration(color: AppColors.fog, shape: BoxShape.circle),
              child: Icon(icon, size: 42, color: AppColors.faint),
            ),
            const SizedBox(height: 18),
            Text(
              title,
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
              textAlign: TextAlign.center,
            ),
            if (message != null) ...[
              const SizedBox(height: 6),
              Text(
                message!,
                style: const TextStyle(fontSize: 14, color: AppColors.muted, height: 1.5),
                textAlign: TextAlign.center,
              ),
            ],
            if (action != null) ...[const SizedBox(height: 20), action!],
          ],
        ),
      ),
    );
  }
}

class ErrorView extends StatelessWidget {
  const ErrorView({super.key, required this.error, this.onRetry});
  final Object error;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final f = Failure.from(error);
    return EmptyState(
      icon: f.kind == FailureKind.network ? Icons.wifi_off_rounded : Icons.error_outline_rounded,
      title: f.kind == FailureKind.network ? "Can't reach the server" : 'Something went wrong',
      message: f.message,
      action: onRetry == null
          ? null
          : SizedBox(
              width: 180,
              child: SecondaryButton(label: 'Try again', icon: Icons.refresh_rounded, onPressed: onRetry, height: 48),
            ),
    );
  }
}

class LoadingView extends StatelessWidget {
  const LoadingView({super.key}) : cards = 0;

  /// Shimmering placeholder cards instead of a spinner (lists: home, bookings, jobs).
  const LoadingView.cards({super.key, this.cards = 4});
  final int cards;

  @override
  Widget build(BuildContext context) =>
      cards > 0 ? SkeletonCards(count: cards) : const Center(child: CircularProgressIndicator());
}

/// Inline coral banner for form-level errors.
class ErrorBanner extends StatelessWidget {
  const ErrorBanner(this.message, {super.key});
  final String message;

  @override
  Widget build(BuildContext context) {
    return InfoNote(message, icon: Icons.error_outline_rounded, tone: Tone.coral);
  }
}

void showSnack(BuildContext context, String message, {bool error = false}) {
  final messenger = ScaffoldMessenger.maybeOf(context);
  if (messenger == null) return;
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message), backgroundColor: error ? AppColors.coralText : AppColors.ink));
}

Future<bool> confirmAction(
  BuildContext context, {
  required String title,
  required String message,
  required String confirmLabel,
  String cancelLabel = 'Keep it',
  bool destructive = false,
}) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(title),
      content: Text(message),
      actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      actions: [
        TextButton(
          style: TextButton.styleFrom(foregroundColor: AppColors.ink),
          onPressed: () => Navigator.pop(context, false),
          child: Text(cancelLabel),
        ),
        FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: destructive ? AppColors.coralText : AppColors.iris,
            minimumSize: const Size(64, 46),
          ),
          onPressed: () => Navigator.pop(context, true),
          child: Text(confirmLabel),
        ),
      ],
    ),
  );
  return result ?? false;
}
