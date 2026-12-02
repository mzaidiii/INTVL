import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../domain/entities/season_info.dart';

final seasonInfoProvider = Provider<SeasonInfo>((ref) {
  // Backend inspection confirms no season-related endpoints (/v1/seasons) exist.
  // We explicitly return a lifetime season status and document backend capability.
  return const SeasonInfo();
});
