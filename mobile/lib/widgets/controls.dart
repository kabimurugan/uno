import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../anim/motion.dart';
import '../theme/app_theme.dart';

enum NeonButtonStyle { primary, secondary, ghost, danger }

class NeonButton extends StatelessWidget {
  const NeonButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.style = NeonButtonStyle.primary,
    this.icon,
    this.expand = false,
    this.enabled = true,
  });

  final String label;
  final VoidCallback? onPressed;
  final NeonButtonStyle style;
  final IconData? icon;
  final bool expand;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final isEnabled = enabled && onPressed != null;
    final (bg, fg, border, glow) = switch (style) {
      NeonButtonStyle.primary => (
        AppTheme.electric,
        AppTheme.navyDeep,
        Colors.transparent,
        AppTheme.electric,
      ),
      NeonButtonStyle.secondary => (
        AppTheme.violet.withValues(alpha: 0.22),
        AppTheme.text,
        AppTheme.violet,
        AppTheme.violet,
      ),
      NeonButtonStyle.ghost => (
        Colors.transparent,
        AppTheme.text,
        AppTheme.outline,
        Colors.transparent,
      ),
      NeonButtonStyle.danger => (
        AppTheme.danger.withValues(alpha: 0.18),
        AppTheme.danger,
        AppTheme.danger,
        AppTheme.danger,
      ),
    };

    final child = AnimatedOpacity(
      duration: AppTheme.durFast,
      opacity: isEnabled ? 1 : 0.45,
      child: Container(
        constraints: const BoxConstraints(minHeight: 44, minWidth: 44),
        padding: const EdgeInsets.symmetric(
          horizontal: AppTheme.spaceMd + 4,
          vertical: AppTheme.spaceSm + 4,
        ),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(AppTheme.radiusMd),
          border: Border.all(color: border, width: 1.2),
          boxShadow: style == NeonButtonStyle.primary && isEnabled
              ? AppTheme.neonGlow(glow, blur: 14)
              : null,
        ),
        child: Row(
          mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (icon != null) ...[
              Icon(icon, size: 18, color: fg),
              const SizedBox(width: AppTheme.spaceSm),
            ],
            Text(
              label,
              style: Theme.of(context).textTheme.labelLarge
                  ?.copyWith(color: fg),
            ),
          ],
        ),
      ),
    );

    return PressScale(
      enabled: isEnabled,
      onTap: onPressed,
      child: expand ? SizedBox(width: double.infinity, child: child) : child,
    );
  }
}

class NeonField extends StatelessWidget {
  const NeonField({
    super.key,
    required this.controller,
    this.label,
    this.hint,
    this.errorText,
    this.maxLength,
    this.textCapitalization = TextCapitalization.none,
    this.keyboardType,
    this.onChanged,
    this.inputFormatters,
  });

  final TextEditingController controller;
  final String? label;
  final String? hint;
  final String? errorText;
  final int? maxLength;
  final TextCapitalization textCapitalization;
  final TextInputType? keyboardType;
  final ValueChanged<String>? onChanged;
  final List<TextInputFormatter>? inputFormatters;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (label != null) ...[
          Text(label!, style: Theme.of(context).textTheme.bodySmall),
          const SizedBox(height: AppTheme.spaceXs),
        ],
        TextField(
          controller: controller,
          maxLength: maxLength,
          textCapitalization: textCapitalization,
          keyboardType: keyboardType,
          onChanged: onChanged,
          inputFormatters: inputFormatters,
          style: Theme.of(context).textTheme.titleMedium,
          cursorColor: AppTheme.electric,
          decoration: InputDecoration(
            hintText: hint,
            errorText: errorText,
            counterText: '',
          ),
        ),
      ],
    );
  }
}

class PlayerBadge extends StatelessWidget {
  const PlayerBadge({
    super.key,
    required this.name,
    required this.cardCount,
    this.isHost = false,
    this.isActive = false,
    this.isYou = false,
    this.compact = false,
  });

  final String name;
  final int cardCount;
  final bool isHost;
  final bool isActive;
  final bool isYou;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final body = Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 8 : 12,
        vertical: compact ? 6 : 8,
      ),
      decoration: BoxDecoration(
        color: AppTheme.navyPanel.withValues(alpha: 0.92),
        borderRadius: BorderRadius.circular(AppTheme.radiusMd),
        border: Border.all(
          color: isActive ? AppTheme.electric : AppTheme.outline,
          width: isActive ? 1.4 : 1,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          CircleAvatar(
            radius: compact ? 10 : 12,
            backgroundColor: isYou
                ? AppTheme.electric
                : AppTheme.violet.withValues(alpha: 0.5),
            child: Text(
              name.isEmpty ? '?' : name[0].toUpperCase(),
              style: TextStyle(
                fontSize: compact ? 10 : 12,
                fontWeight: FontWeight.w700,
                color: AppTheme.navyDeep,
              ),
            ),
          ),
          SizedBox(width: compact ? 6 : 8),
          Flexible(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Flexible(
                      child: Text(
                        name,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: AppTheme.text,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    if (isHost) ...[
                      const SizedBox(width: 4),
                      const Icon(
                        Icons.star_rounded,
                        size: 14,
                        color: AppTheme.warn,
                      ),
                    ],
                  ],
                ),
                Text(
                  '$cardCount cards',
                  style: Theme.of(context).textTheme.bodySmall
                      ?.copyWith(fontSize: 10),
                ),
              ],
            ),
          ),
        ],
      ),
    );

    return ActivePulse(active: isActive, child: body);
  }
}

class ScreenShell extends StatelessWidget {
  const ScreenShell({
    super.key,
    required this.child,
    this.padding,
    this.topTrailing,
  });

  final Widget child;
  final EdgeInsetsGeometry? padding;
  final Widget? topTrailing;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [AppTheme.navyDeep, AppTheme.navy, Color(0xFF0C1230)],
          ),
        ),
        child: SafeArea(
          child: Stack(
            fit: StackFit.expand,
            children: [
              // Soft ambient orbs (static — no continuous paint cost beyond first frame)
              const Positioned(
                left: -40,
                top: -30,
                child: _GlowOrb(color: AppTheme.electric, size: 160),
              ),
              const Positioned(
                right: -50,
                bottom: -40,
                child: _GlowOrb(color: AppTheme.violet, size: 180),
              ),
              Positioned.fill(
                child: Padding(
                  padding:
                      padding ??
                      const EdgeInsets.symmetric(
                        horizontal: AppTheme.spaceLg,
                        vertical: AppTheme.spaceMd,
                      ),
                  child: child,
                ),
              ),
              if (topTrailing != null)
                Positioned(
                  top: AppTheme.spaceSm,
                  right: AppTheme.spaceMd,
                  child: topTrailing!,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _GlowOrb extends StatelessWidget {
  const _GlowOrb({required this.color, required this.size});

  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(
            colors: [color.withValues(alpha: 0.18), color.withValues(alpha: 0)],
          ),
        ),
      ),
    );
  }
}
