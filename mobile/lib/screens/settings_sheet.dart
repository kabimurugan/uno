import 'package:material_ui/material_ui.dart';

import '../fx_prefs.dart';
import '../theme/app_theme.dart';
import '../widgets/controls.dart';
import 'how_to_play_sheet.dart';

Future<void> showSettingsSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: const Color(0xFF151B27),
    isScrollControlled: true,
    useSafeArea: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(
        top: Radius.circular(AppTheme.radiusLg),
      ),
    ),
    builder: (context) => const _SettingsBody(),
  );
}

Future<void> showPauseMenu(BuildContext context, {VoidCallback? onLeave}) {
  return showGeneralDialog<void>(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Pause',
    barrierColor: Colors.black54,
    pageBuilder: (context, _, _) {
      return SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: GlassPanel(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Paused',
                    style: Theme.of(context).textTheme.headlineMedium,
                  ),
                  const SizedBox(height: AppTheme.spaceMd),
                  NeonButton(
                    label: 'How to Play',
                    icon: Icons.menu_book_rounded,
                    expand: true,
                    style: NeonButtonStyle.ghost,
                    onPressed: () {
                      Navigator.pop(context);
                      showHowToPlaySheet(context);
                    },
                  ),
                  const SizedBox(height: 8),
                  NeonButton(
                    label: 'Settings',
                    icon: Icons.settings_rounded,
                    expand: true,
                    style: NeonButtonStyle.secondary,
                    onPressed: () {
                      Navigator.pop(context);
                      showSettingsSheet(context);
                    },
                  ),
                  const SizedBox(height: 8),
                  if (onLeave != null) ...[
                    NeonButton(
                      label: 'Leave Match',
                      icon: Icons.exit_to_app_rounded,
                      expand: true,
                      style: NeonButtonStyle.danger,
                      onPressed: () {
                        Navigator.pop(context);
                        onLeave();
                      },
                    ),
                    const SizedBox(height: 8),
                  ],
                  NeonButton(
                    label: 'Resume',
                    icon: Icons.play_arrow_rounded,
                    expand: true,
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    },
  );
}

class _SettingsBody extends StatelessWidget {
  const _SettingsBody();

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final maxHeight = media.size.height * 0.9;

    return Padding(
      padding: EdgeInsets.only(bottom: media.viewInsets.bottom),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: maxHeight),
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(
              AppTheme.spaceLg,
              AppTheme.spaceMd,
              AppTheme.spaceLg,
              AppTheme.spaceLg,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppTheme.bevelTop,
                      borderRadius: BorderRadius.circular(AppTheme.radiusPill),
                    ),
                  ),
                ),
                const SizedBox(height: AppTheme.spaceMd),
                Text(
                  'Settings',
                  style: Theme.of(context).textTheme.headlineMedium,
                ),
                const SizedBox(height: AppTheme.spaceXs),
                Text(
                  'Audio, controls, and visual quality preferences.',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                ValueListenableBuilder<bool>(
                  valueListenable: FxPrefs.sound,
                  builder: (context, sound, _) {
                    return SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      dense: true,
                      title: const Text('Master sound'),
                      value: sound,
                      activeThumbColor: AppTheme.navyDeep,
                      activeTrackColor: AppTheme.gold,
                      onChanged: (v) => FxPrefs.setSound(v),
                    );
                  },
                ),
                ValueListenableBuilder<bool>(
                  valueListenable: FxPrefs.sfx,
                  builder: (context, sfx, _) {
                    return SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      dense: true,
                      title: const Text('Sound effects'),
                      value: sfx,
                      activeThumbColor: AppTheme.navyDeep,
                      activeTrackColor: AppTheme.gold,
                      onChanged: (v) => FxPrefs.setSfx(v),
                    );
                  },
                ),
                ValueListenableBuilder<double>(
                  valueListenable: FxPrefs.sfxVolume,
                  builder: (context, vol, _) {
                    return _VolumeRow(
                      label: 'SFX volume',
                      value: vol,
                      accent: AppTheme.gold,
                      onChanged: FxPrefs.setSfxVolume,
                    );
                  },
                ),
                ValueListenableBuilder<bool>(
                  valueListenable: FxPrefs.bgm,
                  builder: (context, bgm, _) {
                    return SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      dense: true,
                      title: const Text('Background music'),
                      subtitle: const Text('Ambient lounge synth loop'),
                      value: bgm,
                      activeThumbColor: AppTheme.navyDeep,
                      activeTrackColor: AppTheme.violet,
                      onChanged: (v) => FxPrefs.setBgm(v),
                    );
                  },
                ),
                ValueListenableBuilder<double>(
                  valueListenable: FxPrefs.bgmVolume,
                  builder: (context, vol, _) {
                    return _VolumeRow(
                      label: 'Music volume',
                      value: vol,
                      accent: AppTheme.violetSoft,
                      onChanged: FxPrefs.setBgmVolume,
                    );
                  },
                ),
                ValueListenableBuilder<bool>(
                  valueListenable: FxPrefs.haptics,
                  builder: (context, haptics, _) {
                    return SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      dense: true,
                      title: const Text('Vibration'),
                      value: haptics,
                      activeThumbColor: AppTheme.navyDeep,
                      activeTrackColor: AppTheme.gold,
                      onChanged: (v) => FxPrefs.setHaptics(v),
                    );
                  },
                ),
                ValueListenableBuilder<bool>(
                  valueListenable: FxPrefs.reduced,
                  builder: (context, reduced, _) {
                    return SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      dense: true,
                      title: const Text('Reduced motion'),
                      subtitle: const Text(
                        'Fewer animations for low-end devices',
                      ),
                      value: reduced,
                      activeThumbColor: AppTheme.navyDeep,
                      activeTrackColor: AppTheme.violet,
                      onChanged: (v) => FxPrefs.setReduced(v),
                    );
                  },
                ),
                const SizedBox(height: 8),
                Text(
                  'Graphics quality',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 6),
                ValueListenableBuilder<GraphicsQuality>(
                  valueListenable: FxPrefs.quality,
                  builder: (context, quality, _) {
                    return Wrap(
                      spacing: 8,
                      children: [
                        for (final q in GraphicsQuality.values)
                          ChoiceChip(
                            label: Text(q.name.toUpperCase()),
                            selected: quality == q,
                            onSelected: (_) => FxPrefs.setQuality(q),
                            selectedColor: AppTheme.gold.withValues(
                              alpha: 0.28,
                            ),
                            labelStyle: TextStyle(
                              color: quality == q
                                  ? AppTheme.electricSoft
                                  : AppTheme.textDim,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 1,
                            ),
                          ),
                      ],
                    );
                  },
                ),
                const SizedBox(height: 12),
                ValueListenableBuilder<bool>(
                  valueListenable: FxPrefs.seenTutorial,
                  builder: (context, seen, _) {
                    if (!seen) return const SizedBox.shrink();
                    return TextButton.icon(
                      onPressed: () => FxPrefs.setSeenTutorial(false),
                      icon: const Icon(
                        Icons.refresh_rounded,
                        size: 16,
                        color: AppTheme.gold,
                      ),
                      label: const Text('Reset gameplay tips'),
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _VolumeRow extends StatelessWidget {
  const _VolumeRow({
    required this.label,
    required this.value,
    required this.accent,
    required this.onChanged,
  });

  final String label;
  final double value;
  final Color accent;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        SizedBox(
          width: 96,
          child: Text(label, style: Theme.of(context).textTheme.bodySmall),
        ),
        Expanded(
          child: SliderTheme(
            data: SliderTheme.of(context).copyWith(
              activeTrackColor: accent,
              inactiveTrackColor: AppTheme.bevelTop,
              thumbColor: accent,
              trackHeight: 3,
            ),
            child: Slider(value: value, onChanged: onChanged),
          ),
        ),
        SizedBox(
          width: 36,
          child: Text(
            '${(value * 100).round()}%',
            textAlign: TextAlign.end,
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ),
      ],
    );
  }
}
