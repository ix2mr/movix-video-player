import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:media_kit/media_kit.dart';

import '../../../core/localization/app_localizations.dart';
import '../../../core/theme/movix_theme.dart';
import '../../../domain/entities/app_settings.dart';

class SubtitleSheet extends StatefulWidget {
  final Player player;
  final SubtitleSettings settings;
  final ValueChanged<SubtitleSettings> onSettingsChanged;

  const SubtitleSheet({
    super.key,
    required this.player,
    required this.settings,
    required this.onSettingsChanged,
  });

  @override
  State<SubtitleSheet> createState() => _SubtitleSheetState();
}

class _SubtitleSheetState extends State<SubtitleSheet> {
  late SubtitleSettings _settings;

  static const _colors = [
    0xFFFFFFFF, // White
    0xFFFFE066, // Cinema Yellow
    0xFF38BDF8, // Cyan
    0xFF2ED573, // Green
    0xFFFFB84D, // Warm Amber
  ];

  @override
  void initState() {
    super.initState();
    _settings = widget.settings;
  }

  void _update(SubtitleSettings next) {
    setState(() => _settings = next);
    widget.onSettingsChanged(next);
  }

  Future<void> _pickExternalSubtitle() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['srt', 'ass', 'ssa', 'vtt', 'sub'],
    );
    final path = result?.files.single.path;
    if (path != null && path.isNotEmpty) {
      await widget.player.setSubtitleTrack(SubtitleTrack.uri(path));
      if (mounted) Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tracks = widget.player.state.tracks.subtitle;
    final activeTrack = widget.player.state.track.subtitle;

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
              l10n.t('subtitles'),
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 12),

            // External Subtitle Picker
            FilledButton.tonalIcon(
              onPressed: _pickExternalSubtitle,
              style: FilledButton.styleFrom(
                backgroundColor:
                    MovixColors.accentCrimson.withValues(alpha: 0.16),
                foregroundColor: MovixColors.accentCrimson,
                padding: const EdgeInsets.symmetric(vertical: 12),
              ),
              icon: const Icon(Icons.file_open_rounded),
              label: Text(l10n.t('load_external_subtitle')),
            ),
            const SizedBox(height: 16),

            // Embedded Tracks
            Text(
              l10n.t('subtitle_tracks'),
              style: const TextStyle(
                color: MovixColors.textSecondary,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 6),
            ListTile(
              dense: true,
              leading: Icon(
                activeTrack == SubtitleTrack.no()
                    ? Icons.radio_button_checked
                    : Icons.radio_button_off,
                color: MovixColors.accentCrimson,
              ),
              title: Text(l10n.t('subtitle_off')),
              onTap: () {
                widget.player.setSubtitleTrack(SubtitleTrack.no());
                setState(() {});
              },
            ),
            ...tracks
                .where((t) => t.id != 'auto' && t.id != 'no')
                .map((track) {
              final selected = activeTrack.id == track.id;
              final label = [
                if (track.title != null && track.title!.isNotEmpty) track.title!,
                if (track.language != null && track.language!.isNotEmpty)
                  track.language!.toUpperCase(),
              ].join(' • ');
              return ListTile(
                dense: true,
                leading: Icon(
                  selected
                      ? Icons.radio_button_checked
                      : Icons.radio_button_off,
                  color: MovixColors.accentCrimson,
                ),
                title: Text(label.isNotEmpty ? label : 'Track ${track.id}'),
                onTap: () {
                  widget.player.setSubtitleTrack(track);
                  setState(() {});
                },
              );
            }),

            const Divider(height: 28),

            // Subtitle Sync Delay
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '${l10n.t('subtitle_delay')}: ${_settings.delaySeconds >= 0 ? '+' : ''}${_settings.delaySeconds.toStringAsFixed(1)}s',
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                TextButton(
                  onPressed: () => _update(_settings.copyWith(delaySeconds: 0)),
                  child: Text(l10n.t('reset')),
                ),
              ],
            ),
            Row(
              children: [
                IconButton(
                  icon: const Icon(Icons.remove_circle_outline_rounded),
                  onPressed: () => _update(
                    _settings.copyWith(
                      delaySeconds:
                          (_settings.delaySeconds - 0.1).clamp(-10.0, 10.0),
                    ),
                  ),
                ),
                Expanded(
                  child: Slider(
                    value: _settings.delaySeconds.clamp(-10.0, 10.0),
                    min: -10.0,
                    max: 10.0,
                    divisions: 200,
                    onChanged: (v) =>
                        _update(_settings.copyWith(delaySeconds: v)),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.add_circle_outline_rounded),
                  onPressed: () => _update(
                    _settings.copyWith(
                      delaySeconds:
                          (_settings.delaySeconds + 0.1).clamp(-10.0, 10.0),
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 12),
            Text(
              l10n.t('subtitle_style'),
              style: const TextStyle(
                color: MovixColors.textSecondary,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 10),

            // Font Size
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(l10n.t('subtitle_size')),
                Text('${_settings.fontSize.round()} pt'),
              ],
            ),
            Slider(
              value: _settings.fontSize.clamp(14.0, 40.0),
              min: 14,
              max: 40,
              onChanged: (v) => _update(_settings.copyWith(fontSize: v)),
            ),

            // Background Opacity
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(l10n.t('subtitle_bg_opacity')),
                Text('${(_settings.backgroundOpacity * 100).round()}%'),
              ],
            ),
            Slider(
              value: _settings.backgroundOpacity.clamp(0.0, 1.0),
              min: 0,
              max: 1,
              onChanged: (v) =>
                  _update(_settings.copyWith(backgroundOpacity: v)),
            ),

            // Text Color Swatches
            const SizedBox(height: 8),
            Text(l10n.t('subtitle_color')),
            const SizedBox(height: 8),
            Row(
              children: _colors.map((c) {
                final selected = _settings.textColorValue == c;
                return GestureDetector(
                  onTap: () => _update(_settings.copyWith(textColorValue: c)),
                  child: Container(
                    width: 34,
                    height: 34,
                    margin: const EdgeInsets.only(right: 12),
                    decoration: BoxDecoration(
                      color: Color(c),
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: selected
                            ? MovixColors.accentCrimson
                            : Colors.white24,
                        width: selected ? 3 : 1,
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 8),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(l10n.t('subtitle_bold')),
              value: _settings.bold,
              activeThumbColor: MovixColors.accentCrimson,
              onChanged: (v) => _update(_settings.copyWith(bold: v)),
            ),
          ],
        ),
      ),
    );
  }
}
