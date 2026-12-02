import 'package:flutter/foundation.dart';

@immutable
class UpdateProfileRequest {
  final String? displayName;
  final String? avatarUrl;

  const UpdateProfileRequest({
    this.displayName,
    this.avatarUrl,
  });

  factory UpdateProfileRequest.fromJson(Map<String, dynamic> json) {
    return UpdateProfileRequest(
      displayName: json['display_name'] as String?,
      avatarUrl: json['avatar_url'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    final map = <String, dynamic>{};
    if (displayName != null) {
      map['display_name'] = displayName;
    }
    if (avatarUrl != null) {
      map['avatar_url'] = avatarUrl;
    }
    return map;
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is UpdateProfileRequest &&
          runtimeType == other.runtimeType &&
          displayName == other.displayName &&
          avatarUrl == other.avatarUrl;

  @override
  int get hashCode => displayName.hashCode ^ avatarUrl.hashCode;

  @override
  String toString() =>
      'UpdateProfileRequest(displayName: $displayName, avatarUrl: $avatarUrl)';
}
