import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../anim/motion.dart';
import '../audio/volt_audio.dart';
import '../fx/arena_backdrop.dart';
import '../theme/app_theme.dart';

enum NeonButtonStyle { primary, secondary, ghost, danger, gold }

/// Tactile 2D sculpted game button with top highlight, bottom bevel lip, and press feedback.
class NeonButton extends StatelessWidget {
  const NeonButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.style = NeonButtonStyle.primary,
    this.icon,
    this.expand = false,
    this.enabled = true,
    this.compact = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final NeonButtonStyle style;
  final IconData? icon;
  final bool expand;
  final bool enabled;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final isEnabled = enabled && onPressed != null;
    final (topCol, botCol, lipCol, fg, rim) = switch (style) {
      NeonButtonStyle.primary || NeonButtonStyle.gold => (
        const Color(0xFFF9DC82),
        const Color(0xFFD69A24),
        const Color(0xFF8C5D08),
        const Color(0xFF1A1204),
        const Color(0xFFFFEEB8),
      ),
      NeonButtonStyle.secondary => (
        const Color(0xFF3969E0),
        const Color(0xFF2146A6),
        const Color(0xFF132966),
        AppTheme.text,
        const Color(0xFF7FA3FF),
      ),
      NeonButtonStyle.ghost => (
        const Color(0xFF252E42),
        const Color(0xFF1A2030),
        const Color(0xFF0E121C),
        AppTheme.text,
        AppTheme.bevelTop,
      ),
      NeonButtonStyle.danger => (
        AppTheme.danger,
        AppTheme.dangerDark,
        const Color(0xFF5D0F19),
        Colors.white,
        const Color(0xFFFF8896),
      ),
    };

    final child = AnimatedOpacity(
      duration: AppTheme.durFast,
      opacity: isEnabled ? 1 : 0.42,
      child: Container(
        constraints: BoxConstraints(
          minHeight: compact ? 38 : 44,
          minWidth: 44,
        ),
        padding: EdgeInsets.symmetric(
          horizontal: compact ? AppTheme.spaceMd : AppTheme.spaceMd + 6,
          vertical: compact ? AppTheme.spaceXs + 3 : AppTheme.spaceSm + 4,
        ),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [topCol, botCol],
          ),
          borderRadius: BorderRadius.circular(AppTheme.radiusMd),
          border: Border.all(color: rim.withValues(alpha: 0.7), width: 1.0),
          boxShadow: [
            BoxShadow(
              color: lipCol,
              offset: const Offset(0, 3),
              blurRadius: 0,
            ),
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.42),
              offset: const Offset(0, 6),
              blurRadius: 10,
            ),
          ],
        ),
        child: Row(
          mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (icon != null) ...[
              Icon(icon, size: compact ? 16 : 18, color: fg),
              SizedBox(width: compact ? 6 : AppTheme.spaceSm),
            ],
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.labelLarge?.copyWith(
                  color: fg,
                  fontSize: compact ? 12 : 14,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
          ],
        ),
      ),
    );

    return PressScale(
      enabled: isEnabled,
      onTap: isEnabled
          ? () {
              VoltAudio.tap();
              onPressed?.call();
            }
          : null,
      child: Padding(
        padding: const EdgeInsets.only(bottom: 3),
        child: expand ? SizedBox(width: double.infinity, child: child) : child,
      ),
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
    this.prefixIcon,
    this.suffix,
    this.textAlign = TextAlign.start,
    this.style,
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
  final IconData? prefixIcon;
  final Widget? suffix;
  final TextAlign textAlign;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (label != null) ...[
          Text(
            label!,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: AppTheme.textDim,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: AppTheme.spaceXs),
        ],
        TextField(
          controller: controller,
          maxLength: maxLength,
          textCapitalization: textCapitalization,
          keyboardType: keyboardType,
          onChanged: onChanged,
          inputFormatters: inputFormatters,
          textAlign: textAlign,
          style: style ?? Theme.of(context).textTheme.titleMedium,
          cursorColor: AppTheme.gold,
          decoration: InputDecoration(
            hintText: hint,
            errorText: errorText,
            counterText: '',
            prefixIcon: prefixIcon != null
                ? Icon(prefixIcon, size: 18, color: AppTheme.textDim)
                : null,
            suffixIcon: suffix,
          ),
        ),
      ],
    );
  }
}

/// Sculpted metallic gamer avatar emblem.
class AvatarBadge extends StatelessWidget {
  const AvatarBadge({
    super.key,
    required this.avatarIndex,
    this.radius = 16,
    this.active = false,
    this.fallbackLetter,
  });

  final int avatarIndex;
  final double radius;
  final bool active;
  final String? fallbackLetter;

  @override
  Widget build(BuildContext context) {
    final (color, icon) =
        AppTheme.avatars[avatarIndex.abs() % AppTheme.avatars.length];
    return Container(
      width: radius * 2,
      height: radius * 2,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [color, Color.lerp(color, Colors.black, 0.45)!],
        ),
        border: Border.all(
          color: active ? AppTheme.electricSoft : Colors.white54,
          width: active ? 2 : 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.45),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Center(
        child: fallbackLetter != null && fallbackLetter!.isNotEmpty
            ? Text(
                fallbackLetter![0].toUpperCase(),
                style: TextStyle(
                  fontSize: radius * 0.9,
                  fontWeight: FontWeight.w900,
                  color: Colors.white,
                ),
              )
            : Icon(icon, size: radius * 1.15, color: Colors.white),
      ),
    );
  }
}

class PlayerBadge extends StatelessWidget {
  const PlayerBadge({
    super.key,
    required this.name,
    required this.cardCount,
    this.avatarIndex = 0,
    this.isHost = false,
    this.isActive = false,
    this.isYou = false,
    this.saidUno = false,
    this.compact = false,
  });

  final String name;
  final int cardCount;
  final int avatarIndex;
  final bool isHost;
  final bool isActive;
  final bool isYou;
  final bool saidUno;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final borderColor = isActive
        ? AppTheme.gold
        : (saidUno && cardCount == 1 ? AppTheme.danger : AppTheme.bevelTop);
    final body = Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 8 : 11,
        vertical: compact ? 5 : 7,
      ),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: isActive
              ? [const Color(0xFF2D364B), const Color(0xFF1B2232)]
              : [const Color(0xFF202737), const Color(0xFF141925)],
        ),
        borderRadius: BorderRadius.circular(AppTheme.radiusMd),
        border: Border.all(
          color: borderColor,
          width: isActive ? 1.8 : 1.0,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.45),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          AvatarBadge(
            avatarIndex: avatarIndex,
            radius: compact ? 11 : 14,
            active: isActive,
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
                          fontWeight: FontWeight.w700,
                          fontSize: compact ? 11 : 12,
                        ),
                      ),
                    ),
                    if (isHost) ...[
                      const SizedBox(width: 4),
                      const Icon(
                        Icons.workspace_premium_rounded,
                        size: 13,
                        color: AppTheme.gold,
                      ),
                    ],
                    if (isYou) ...[
                      const SizedBox(width: 4),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 5,
                          vertical: 1,
                        ),
                        decoration: BoxDecoration(
                          color: AppTheme.gold.withValues(alpha: 0.22),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: const Text(
                          'YOU',
                          style: TextStyle(
                            color: AppTheme.electricSoft,
                            fontSize: 8,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 0.6,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                Text(
                  cardCount == 1 ? '1 card' : '$cardCount cards',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    fontSize: compact ? 9.5 : 10.5,
                    color: cardCount == 1 ? AppTheme.gold : AppTheme.textDim,
                    fontWeight: cardCount == 1
                        ? FontWeight.w700
                        : FontWeight.w500,
                  ),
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
    this.colorWash,
    this.showTable = true,
    this.arcadeTable = false,
  });

  final Widget child;
  final EdgeInsetsGeometry? padding;
  final Widget? topTrailing;
  final Color? colorWash;
  final bool showTable;
  final bool arcadeTable;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: ArenaBackdrop(
        colorWash: colorWash,
        showTable: showTable,
        arcadeTable: arcadeTable,
        child: SafeArea(
          child: Stack(
            fit: StackFit.expand,
            children: [
              Positioned.fill(
                child: Padding(
                  padding:
                      padding ??
                      const EdgeInsets.symmetric(
                        horizontal: AppTheme.spaceLg,
                        vertical: AppTheme.spaceMd,
                      ),
                  child: Padding(
                    padding: EdgeInsets.only(
                      bottom: MediaQuery.viewInsetsOf(context).bottom,
                    ),
                    child: child,
                  ),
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

/// Sculpted 2D dark-slate panel with top bevel edge and soft studio depth.
class GlassPanel extends StatelessWidget {
  const GlassPanel({
    super.key,
    required this.child,
    this.padding,
    this.glowColor,
  });

  final Widget child;
  final EdgeInsetsGeometry? padding;
  final Color? glowColor;

  @override
  Widget build(BuildContext context) {
    final trim = glowColor ?? AppTheme.bevelTop;
    return Container(
      padding: padding ?? const EdgeInsets.all(AppTheme.spaceMd),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [AppTheme.glassBright, AppTheme.glass],
        ),
        borderRadius: BorderRadius.circular(AppTheme.radiusLg),
        border: Border.all(color: trim.withValues(alpha: 0.72), width: 1.2),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.55),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: child,
    );
  }
}
