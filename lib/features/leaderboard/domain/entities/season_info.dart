import 'package:flutter/foundation.dart';

@immutable
class SeasonInfo {
  final bool isSupported;
  final String title;
  final String subtitle;
  final String description;
  final String backendStatusNote;

  const SeasonInfo({
    this.isSupported = false,
    this.title = 'Lifetime Competition',
    this.subtitle = 'All-Time Rankings Active',
    this.description = 'Player rankings reflect total verified ground surveyed and territory claimed across all completed activities.',
    this.backendStatusNote = 'Competitive seasons and periodic resets are not currently supported by the backend API. All rankings remain permanent lifetime records.',
  });
}
