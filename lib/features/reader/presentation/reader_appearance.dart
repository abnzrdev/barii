import 'package:flutter/material.dart';

import '../../../app/barii_theme.dart';

enum ReaderFont {
  serif('Book serif', [
    'Georgia',
    'Noto Serif',
    'Liberation Serif',
    'DejaVu Serif',
  ]),
  sans('Clean sans', ['Arial', 'Roboto', 'Noto Sans', 'DejaVu Sans']),
  mono('Monospace', [
    'Consolas',
    'Courier New',
    'Noto Sans Mono',
    'Liberation Mono',
    'monospace',
  ]);

  const ReaderFont(this.label, this.families);
  final String label;
  final List<String> families;

  String get css =>
      '${families.map((font) => '"$font"').join(', ')}, ${switch (this) {
        serif => 'serif',
        sans => 'sans-serif',
        mono => 'monospace',
      }}';

  static ReaderFont parse(String value) =>
      values.firstWhere((font) => font.name == value, orElse: () => serif);
}

enum ReaderBackground {
  theme('App theme'),
  paper('Paper'),
  sepia('Sepia'),
  night('Night');

  const ReaderBackground(this.label);
  final String label;

  static ReaderBackground parse(String value) => values.firstWhere(
    (background) => background.name == value,
    orElse: () => theme,
  );

  ThemeData apply(ThemeData base) {
    if (this == theme) return base;
    if (this == paper) return BariiTheme.light();
    if (this == night) return BariiTheme.dark();
    final light = BariiTheme.light();
    const canvas = BariiTheme.sepiaPaper;
    const ink = BariiTheme.sepiaInk;
    return light.copyWith(
      colorScheme: light.colorScheme.copyWith(onSurface: ink),
      scaffoldBackgroundColor: canvas,
      textTheme: light.textTheme.apply(bodyColor: ink, displayColor: ink),
      appBarTheme: light.appBarTheme.copyWith(
        backgroundColor: canvas,
        foregroundColor: ink,
        titleTextStyle: light.appBarTheme.titleTextStyle?.copyWith(color: ink),
      ),
    );
  }
}
