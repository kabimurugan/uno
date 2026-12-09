import 'package:material_ui/material_ui.dart';

import '../fx_prefs.dart';
import '../theme/app_theme.dart';
import '../widgets/controls.dart';

Future<void> showSettingsSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: const Color(0xFF0C1228),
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
                    label: 'Settings',
                    expand: true,
                    style: NeonButtonStyle.secondary,
                    onPressed: () {
                      Navigator.pop(context);
                      showSettingsSheet(context);
                    },
                  ),
                  const SizedBox(height: 8),
                  if (onLeave != null)
                    NeonButton(
                      label: 'Leave Match',
                      expand: true,
                      style: NeonButtonStyle.danger,
                      onPressed: () {
                        Navigator.pop(context);
                        onLeave();
                      },
                    ),
                  const SizedBox(height: 8),
                  NeonButton(
                    label: 'Resume',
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
                      color: AppTheme.outline,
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
                  'Local preferences — not synced.',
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
                      activeTrackColor: AppTheme.electric,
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
                      activeTrackColor: AppTheme.electric,
                      onChanged: (v) => FxPrefs.setSfx(v),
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
                      subtitle: const Text('Reserved for future BGM tracks'),
                      value: bgm,
                      activeThumbColor: AppTheme.navyDeep,
                      activeTrackColor: AppTheme.violet,
                      onChanged: (v) => FxPrefs.setBgm(v),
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
                      activeTrackColor: AppTheme.electric,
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
                            selectedColor: AppTheme.electric.withValues(
                              alpha: 0.35,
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
              ],
            ),
          ),
        ),
      ),
    );
  }
}
