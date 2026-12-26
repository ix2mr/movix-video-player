import 'package:flutter/material.dart';
import 'package:media_kit/media_kit.dart';

import '../../../core/localization/app_localizations.dart';
import '../../../core/theme/movix_theme.dart';
import '../../../domain/entities/app_settings.dart';

class AudioEqualizerSheet extends StatefulWidget {
  final Player player;
  final EqualizerSettings eqSettings;
  final ValueChanged<EqualizerSettings> onEqChanged;

  const AudioEqualizerSheet({
    super.key,
    required this.player,
    required this.eqSettings,
    required this.onEqChanged,
  });

  @override
  State<AudioEqualizerSheet> createState() => _AudioEqualizerSheetState();
}

class _AudioEqualizerSheetState extends State<AudioEqualizerSheet> {
  late EqualizerSettings _eq;
  static const _bandLabels = ['60Hz', '230Hz', '910Hz', '3.6kHz', '14kHz'];

  @override
  void initState() {
    super.initState();
    _eq = widget.eqSettings;
  }

  void _updateEq(EqualizerSettings next) {
    setState(() => _eq = next);
    widget.onEqChanged(next);
  }

  String _presetLabel(AppLocalizations l10n, EqualizerPreset preset) {
    switch (preset) {
      case EqualizerPreset.normal:
        return l10n.t('eq_normal');
      case EqualizerPreset.cinema:
        return l10n.t('eq_cinema');
      case EqualizerPreset.bassBoost:
        return l10n.t('eq_bass');
      case EqualizerPreset.vocal:
        return l10n.t('eq_vocal');
      case EqualizerPreset.night:
        return l10n.t('eq_night');
      case EqualizerPreset.custom:
        return l10n.t('eq_custom');
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final audioTracks = widget.player.state.tracks.audio
        .where((t) => t.id != 'auto' && t.id != 'no')
        .toList();
    final activeAudio = widget.player.state.track.audio;

    return SafeArea(
      child: DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.72,
        maxChildSize: 0.9,
        minChildSize: 0.45,
        builder: (_, scrollController) => ListView(
          controller: scrollController,
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.white24,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Text(
              l10n.t('audio_tracks'),
              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            if (audioTracks.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Text(
                  'Default Audio',
                  style: const TextStyle(color: MovixColors.textSecondary),
                ),
              )
            else
              ...audioTracks.map((track) {
                final selected = activeAudio.id == track.id;
                final label = [
                  if (track.title != null && track.title!.isNotEmpty)
                    track.title!,
                  if (track.language != null && track.language!.isNotEmpty)
                    track.language!.toUpperCase(),
                  if (track.codec != null && track.codec!.isNotEmpty)
                    track.codec!.toUpperCase(),
                ].join(' • ');
                return ListTile(
                  dense: true,
                  leading: Icon(
                    selected
                        ? Icons.radio_button_checked
                        : Icons.radio_button_off,
                    color: MovixColors.accentCrimson,
                  ),
                  title: Text(label.isNotEmpty ? label : 'Audio ${track.id}'),
                  onTap: () {
                    widget.player.setAudioTrack(track);
                    setState(() {});
                  },
                );
              }),

            const Divider(height: 28),

            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(
                l10n.t('equalizer'),
                style:
                    const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
              ),
              subtitle: Text(
                l10n.t('enable_eq'),
                style: const TextStyle(
                    color: MovixColors.textSecondary, fontSize: 12),
              ),
              value: _eq.enabled,
              activeThumbColor: MovixColors.accentCrimson,
              onChanged: (v) => _updateEq(_eq.copyWith(enabled: v)),
            ),

            if (_eq.enabled) ...[
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: EqualizerPreset.values
                    .where((p) => p != EqualizerPreset.custom)
                    .map((preset) {
                  return ChoiceChip(
                    label: Text(_presetLabel(l10n, preset)),
                    selected: _eq.preset == preset,
                    selectedColor: MovixColors.accentCrimson,
                    onSelected: (_) {
                      _updateEq(
                        _eq.copyWith(
                          preset: preset,
                          bands: List<double>.from(
                            EqualizerSettings.presetBands(preset),
                          ),
                        ),
                      );
                    },
                  );
                }).toList(),
              ),
              const SizedBox(height: 16),
              ...List.generate(5, (index) {
                final val = _eq.bands[index];
                return Row(
                  children: [
                    SizedBox(
                      width: 52,
                      child: Text(
                        _bandLabels[index],
                        style: const TextStyle(
                          color: MovixColors.textSecondary,
                          fontSize: 12,
                        ),
                      ),
                    ),
                    Expanded(
                      child: Slider(
                        value: val.clamp(-12.0, 12.0),
                        min: -12,
                        max: 12,
                        divisions: 48,
                        onChanged: (v) {
                          final nextBands = List<double>.from(_eq.bands);
                          nextBands[index] = v;
                          _updateEq(
                            _eq.copyWith(
                              preset: EqualizerPreset.custom,
                              bands: nextBands,
                            ),
                          );
                        },
                      ),
                    ),
                    SizedBox(
                      width: 44,
                      child: Text(
                        '${val >= 0 ? '+' : ''}${val.toStringAsFixed(0)}dB',
                        textAlign: TextAlign.end,
                        style: const TextStyle(fontSize: 11),
                      ),
                    ),
                  ],
                );
              }),
            ],
          ],
        ),
      ),
    );
  }
}
