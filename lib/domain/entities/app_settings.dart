import 'package:flutter/material.dart';

enum AspectRatioMode {
  fit,
  fill,
  stretch,
  ratio16x9,
  ratio4x3,
  cinema21x9,
}

enum RotationMode {
  autoSensor,
  landscape,
  reverseLandscape,
  portrait,
}

enum VideoSortOption {
  dateDesc,
  nameAsc,
  durationDesc,
  sizeDesc,
  qualityDesc,
}

enum EqualizerPreset {
  normal,
  cinema,
  bassBoost,
  vocal,
  night,
  custom,
}

class SubtitleSettings {
  final double fontSize;
  final int textColorValue;
  final double backgroundOpacity;
  final double delaySeconds;
  final bool bold;

  const SubtitleSettings({
    this.fontSize = 22.0,
    this.textColorValue = 0xFFFFFFFF,
    this.backgroundOpacity = 0.55,
    this.delaySeconds = 0.0,
    this.bold = false,
  });

  Color get textColor => Color(textColorValue);

  SubtitleSettings copyWith({
    double? fontSize,
    int? textColorValue,
    double? backgroundOpacity,
    double? delaySeconds,
    bool? bold,
  }) {
    return SubtitleSettings(
      fontSize: fontSize ?? this.fontSize,
      textColorValue: textColorValue ?? this.textColorValue,
      backgroundOpacity: backgroundOpacity ?? this.backgroundOpacity,
      delaySeconds: delaySeconds ?? this.delaySeconds,
      bold: bold ?? this.bold,
    );
  }

  Map<String, dynamic> toMap() => {
        'fontSize': fontSize,
        'textColorValue': textColorValue,
        'backgroundOpacity': backgroundOpacity,
        'delaySeconds': delaySeconds,
        'bold': bold ? 1 : 0,
      };

  factory SubtitleSettings.fromMap(Map<String, dynamic> map) {
    return SubtitleSettings(
      fontSize: (map['fontSize'] as num?)?.toDouble() ?? 22.0,
      textColorValue: (map['textColorValue'] as num?)?.toInt() ?? 0xFFFFFFFF,
      backgroundOpacity: (map['backgroundOpacity'] as num?)?.toDouble() ?? 0.55,
      delaySeconds: (map['delaySeconds'] as num?)?.toDouble() ?? 0.0,
      bold: (map['bold'] as num?)?.toInt() == 1,
    );
  }
}

class EqualizerSettings {
  final bool enabled;
  final EqualizerPreset preset;
  // 5-band gains in dB (-12.0 to +12.0): 60Hz, 230Hz, 910Hz, 3.6kHz, 14kHz
  final List<double> bands;

  const EqualizerSettings({
    this.enabled = false,
    this.preset = EqualizerPreset.normal,
    this.bands = const [0.0, 0.0, 0.0, 0.0, 0.0],
  });

  static List<double> presetBands(EqualizerPreset preset) {
    switch (preset) {
      case EqualizerPreset.normal:
        return const [0.0, 0.0, 0.0, 0.0, 0.0];
      case EqualizerPreset.cinema:
        return const [4.0, 2.0, 0.5, 2.5, 3.5];
      case EqualizerPreset.bassBoost:
        return const [7.5, 5.0, 0.0, 0.5, 1.0];
      case EqualizerPreset.vocal:
        return const [-1.5, 1.0, 5.5, 4.0, 1.0];
      case EqualizerPreset.night:
        return const [-3.0, 1.0, 3.5, 2.0, -2.0];
      case EqualizerPreset.custom:
        return const [0.0, 0.0, 0.0, 0.0, 0.0];
    }
  }

  EqualizerSettings copyWith({
    bool? enabled,
    EqualizerPreset? preset,
    List<double>? bands,
  }) {
    return EqualizerSettings(
      enabled: enabled ?? this.enabled,
      preset: preset ?? this.preset,
      bands: bands ?? this.bands,
    );
  }
}

class AppSettings {
  final String localeCode; // 'ar' or 'en'
  final bool hardwareAcceleration;
  final bool backgroundPlayback;
  final bool cinemaModeDefault;
  final bool pauseOnHeadsetDisconnect;
  final AspectRatioMode defaultAspectRatio;
  final RotationMode defaultRotationMode;
  final SubtitleSettings subtitleSettings;

  const AppSettings({
    this.localeCode = 'ar',
    this.hardwareAcceleration = true,
    this.backgroundPlayback = true,
    this.cinemaModeDefault = false,
    this.pauseOnHeadsetDisconnect = true,
    this.defaultAspectRatio = AspectRatioMode.fit,
    this.defaultRotationMode = RotationMode.autoSensor,
    this.subtitleSettings = const SubtitleSettings(),
  });

  AppSettings copyWith({
    String? localeCode,
    bool? hardwareAcceleration,
    bool? backgroundPlayback,
    bool? cinemaModeDefault,
    bool? pauseOnHeadsetDisconnect,
    AspectRatioMode? defaultAspectRatio,
    RotationMode? defaultRotationMode,
    SubtitleSettings? subtitleSettings,
  }) {
    return AppSettings(
      localeCode: localeCode ?? this.localeCode,
      hardwareAcceleration: hardwareAcceleration ?? this.hardwareAcceleration,
      backgroundPlayback: backgroundPlayback ?? this.backgroundPlayback,
      cinemaModeDefault: cinemaModeDefault ?? this.cinemaModeDefault,
      pauseOnHeadsetDisconnect:
          pauseOnHeadsetDisconnect ?? this.pauseOnHeadsetDisconnect,
      defaultAspectRatio: defaultAspectRatio ?? this.defaultAspectRatio,
      defaultRotationMode: defaultRotationMode ?? this.defaultRotationMode,
      subtitleSettings: subtitleSettings ?? this.subtitleSettings,
    );
  }
}
