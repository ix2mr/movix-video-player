import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/localization/app_localizations.dart';
import '../../core/theme/movix_theme.dart';
import '../../domain/entities/app_settings.dart';
import '../providers/app_providers.dart';
import '../widgets/movix_logo.dart';
import 'network_stream_screen.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  String _aspectLabel(AppLocalizations l10n, AspectRatioMode mode) {
    switch (mode) {
      case AspectRatioMode.fit:
        return l10n.t('aspect_fit');
      case AspectRatioMode.fill:
        return l10n.t('aspect_fill');
      case AspectRatioMode.stretch:
        return l10n.t('aspect_stretch');
      case AspectRatioMode.ratio16x9:
        return l10n.t('aspect_16_9');
      case AspectRatioMode.ratio4x3:
        return l10n.t('aspect_4_3');
      case AspectRatioMode.cinema21x9:
        return l10n.t('aspect_21_9');
    }
  }

  String _rotationLabel(AppLocalizations l10n, RotationMode mode) {
    switch (mode) {
      case RotationMode.autoSensor:
        return l10n.t('rotation_auto');
      case RotationMode.landscape:
        return l10n.t('rotation_landscape');
      case RotationMode.reverseLandscape:
        return l10n.t('rotation_reverse_landscape');
      case RotationMode.portrait:
        return l10n.t('rotation_portrait');
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final settings = ref.watch(settingsProvider);
    final notifier = ref.read(settingsProvider.notifier);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.t('settings'))),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          // --- Language ---
          _sectionTitle(l10n.t('language')),
          _card(
            child: RadioGroup<String>(
              groupValue: settings.localeCode,
              onChanged: (v) {
                if (v != null) {
                  notifier.update((s) => s.copyWith(localeCode: v));
                }
              },
              child: Column(
                children: [
                  RadioListTile<String>(
                    title: Text(l10n.t('arabic')),
                    value: 'ar',
                    activeColor: MovixColors.accentCrimson,
                  ),
                  const Divider(height: 1),
                  RadioListTile<String>(
                    title: Text(l10n.t('english')),
                    value: 'en',
                    activeColor: MovixColors.accentCrimson,
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 18),
          _sectionTitle(l10n.t('playback_settings')),
          _card(
            child: Column(
              children: [
                SwitchListTile(
                  title: Text(l10n.t('hardware_acceleration')),
                  subtitle: Text(
                    l10n.t('hardware_acceleration_desc'),
                    style: const TextStyle(
                      color: MovixColors.textSecondary,
                      fontSize: 12,
                    ),
                  ),
                  value: settings.hardwareAcceleration,
                  activeThumbColor: MovixColors.accentCrimson,
                  onChanged: (v) =>
                      notifier.update((s) => s.copyWith(hardwareAcceleration: v)),
                ),
                const Divider(height: 1),
                SwitchListTile(
                  title: Text(l10n.t('background_play')),
                  subtitle: Text(
                    l10n.t('background_play_desc'),
                    style: const TextStyle(
                      color: MovixColors.textSecondary,
                      fontSize: 12,
                    ),
                  ),
                  value: settings.backgroundPlayback,
                  activeThumbColor: MovixColors.accentCrimson,
                  onChanged: (v) =>
                      notifier.update((s) => s.copyWith(backgroundPlayback: v)),
                ),
                const Divider(height: 1),
                SwitchListTile(
                  title: Text(l10n.t('cinema_default')),
                  subtitle: Text(
                    l10n.t('cinema_default_desc'),
                    style: const TextStyle(
                      color: MovixColors.textSecondary,
                      fontSize: 12,
                    ),
                  ),
                  value: settings.cinemaModeDefault,
                  activeThumbColor: MovixColors.accentCrimson,
                  onChanged: (v) =>
                      notifier.update((s) => s.copyWith(cinemaModeDefault: v)),
                ),
                const Divider(height: 1),
                SwitchListTile(
                  title: Text(l10n.t('headset_pause')),
                  subtitle: Text(
                    l10n.t('headset_pause_desc'),
                    style: const TextStyle(
                      color: MovixColors.textSecondary,
                      fontSize: 12,
                    ),
                  ),
                  value: settings.pauseOnHeadsetDisconnect,
                  activeThumbColor: MovixColors.accentCrimson,
                  onChanged: (v) => notifier.update(
                      (s) => s.copyWith(pauseOnHeadsetDisconnect: v)),
                ),
                const Divider(height: 1),
                ListTile(
                  title: Text(l10n.t('default_aspect')),
                  trailing: DropdownButton<AspectRatioMode>(
                    value: settings.defaultAspectRatio,
                    underline: const SizedBox.shrink(),
                    dropdownColor: MovixColors.surfaceElevated,
                    items: AspectRatioMode.values
                        .map(
                          (m) => DropdownMenuItem(
                            value: m,
                            child: Text(_aspectLabel(l10n, m)),
                          ),
                        )
                        .toList(),
                    onChanged: (m) {
                      if (m != null) {
                        notifier.update((s) => s.copyWith(defaultAspectRatio: m));
                      }
                    },
                  ),
                ),
                const Divider(height: 1),
                ListTile(
                  title: Text(l10n.t('default_rotation')),
                  trailing: DropdownButton<RotationMode>(
                    value: settings.defaultRotationMode,
                    underline: const SizedBox.shrink(),
                    dropdownColor: MovixColors.surfaceElevated,
                    items: RotationMode.values
                        .map(
                          (m) => DropdownMenuItem(
                            value: m,
                            child: Text(_rotationLabel(l10n, m)),
                          ),
                        )
                        .toList(),
                    onChanged: (m) {
                      if (m != null) {
                        notifier
                            .update((s) => s.copyWith(defaultRotationMode: m));
                      }
                    },
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 18),
          _sectionTitle(l10n.t('subtitle_style')),
          _card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(l10n.t('subtitle_size')),
                      Text('${settings.subtitleSettings.fontSize.round()} pt'),
                    ],
                  ),
                  Slider(
                    value: settings.subtitleSettings.fontSize.clamp(14.0, 40.0),
                    min: 14,
                    max: 40,
                    onChanged: (v) => notifier.update(
                      (s) => s.copyWith(
                        subtitleSettings:
                            s.subtitleSettings.copyWith(fontSize: v),
                      ),
                    ),
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(l10n.t('subtitle_bg_opacity')),
                      Text(
                        '${(settings.subtitleSettings.backgroundOpacity * 100).round()}%',
                      ),
                    ],
                  ),
                  Slider(
                    value: settings.subtitleSettings.backgroundOpacity
                        .clamp(0.0, 1.0),
                    min: 0,
                    max: 1,
                    onChanged: (v) => notifier.update(
                      (s) => s.copyWith(
                        subtitleSettings:
                            s.subtitleSettings.copyWith(backgroundOpacity: v),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 18),
          _sectionTitle(l10n.t('library_storage')),
          _card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.wifi_tethering_rounded,
                      color: MovixColors.info),
                  title: Text(l10n.t('network_stream')),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const NetworkStreamScreen(),
                    ),
                  ),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.refresh_rounded,
                      color: MovixColors.accentAmber),
                  title: Text(l10n.t('refresh')),
                  onTap: () {
                    ref.read(libraryProvider.notifier).refresh();
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text(l10n.t('refresh'))),
                    );
                  },
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.delete_sweep_rounded,
                      color: MovixColors.error),
                  title: Text(l10n.t('clear_history')),
                  onTap: () async {
                    await ref.read(userDataProvider.notifier).clearHistory();
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text(l10n.t('history_cleared'))),
                      );
                    }
                  },
                ),
              ],
            ),
          ),

          const SizedBox(height: 18),
          _sectionTitle(l10n.t('about_movix')),
          _card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const MovixLogo(size: 40),
                  const SizedBox(height: 10),
                  Text(
                    l10n.t('about_desc'),
                    style: const TextStyle(
                      color: MovixColors.textSecondary,
                      fontSize: 13,
                      height: 1.45,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    '${l10n.t('version')}: 1.0.0',
                    style: const TextStyle(
                      color: MovixColors.accentAmber,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _sectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8, left: 4, right: 4),
      child: Text(
        title,
        style: const TextStyle(
          color: MovixColors.accentAmber,
          fontSize: 13,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.4,
        ),
      ),
    );
  }

  Widget _card({required Widget child}) {
    return Material(
      color: MovixColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: Color(0x14FFFFFF)),
      ),
      clipBehavior: Clip.antiAlias,
      child: child,
    );
  }
}
