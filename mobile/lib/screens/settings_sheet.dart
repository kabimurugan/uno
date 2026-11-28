import 'package:material_ui/material_ui.dart';

import '../fx_prefs.dart';
import '../theme/app_theme.dart';

Future<void> showSettingsSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: AppTheme.navyPanel,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(
        top: Radius.circular(AppTheme.radiusLg),
      ),
    ),
    builder: (context) {
      return const _SettingsBody();
    },
  );
}

class _SettingsBody extends StatelessWidget {
  const _SettingsBody();

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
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
            Text('Settings', style: Theme.of(context).textTheme.headlineMedium),
            const SizedBox(height: AppTheme.spaceSm),
            Text(
              'Local preferences only — not synced yet.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            ValueListenableBuilder<bool>(
              valueListenable: FxPrefs.sound,
              builder: (context, sound, _) {
                return SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Sound'),
                  value: sound,
                  activeThumbColor: AppTheme.navyDeep,
                  activeTrackColor: AppTheme.electric,
                  onChanged: (v) => FxPrefs.sound.value = v,
                );
              },
            ),
            ValueListenableBuilder<bool>(
              valueListenable: FxPrefs.reduced,
              builder: (context, reduced, _) {
                return SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Reduced effects'),
                  subtitle: const Text('For low-end devices'),
                  value: reduced,
                  activeThumbColor: AppTheme.navyDeep,
                  activeTrackColor: AppTheme.violet,
                  onChanged: (v) => FxPrefs.reduced.value = v,
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
