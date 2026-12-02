import 'package:flutter_test/flutter_test.dart';
import 'package:intvl/features/profile/data/models/player_model.dart';
import 'package:intvl/features/profile/data/models/update_profile_request.dart';

void main() {
  group('PlayerModel', () {
    test('deserializes correctly from backend JSON', () {
      final json = {
        'player_id': 'b43bbefc-cc99-4ea5-ae5c-515d485cf157',
        'display_name': 'zaidi',
        'avatar_url': 'https://example.com/avatar.png',
        'created_at': '2026-11-12T18:43:34.386Z',
      };

      final player = PlayerModel.fromJson(json);

      expect(player.playerId, 'b43bbefc-cc99-4ea5-ae5c-515d485cf157');
      expect(player.displayName, 'zaidi');
      expect(player.avatarUrl, 'https://example.com/avatar.png');
      expect(player.createdAt, DateTime.parse('2026-11-12T18:43:34.386Z'));
    });

    test('serializes correctly to JSON', () {
      final player = PlayerModel(
        playerId: 'test-id',
        displayName: 'runner1',
        avatarUrl: null,
        createdAt: DateTime.parse('2026-11-12T18:43:34.386Z'),
      );

      final json = player.toJson();

      expect(json['player_id'], 'test-id');
      expect(json['display_name'], 'runner1');
      expect(json['avatar_url'], null);
      expect(json['created_at'], '2026-11-12T18:43:34.386Z');
    });

    test('handles null avatar_url gracefully', () {
      final json = {
        'player_id': 'test-uuid',
        'display_name': 'alex',
        'avatar_url': null,
        'created_at': '2026-11-16T12:00:00.000Z',
      };

      final player = PlayerModel.fromJson(json);
      expect(player.avatarUrl, isNull);
    });
  });

  group('UpdateProfileRequest', () {
    test('omits null fields in toJson', () {
      const request = UpdateProfileRequest(displayName: 'Updated Name');
      final json = request.toJson();

      expect(json.containsKey('display_name'), true);
      expect(json['display_name'], 'Updated Name');
      expect(json.containsKey('avatar_url'), false);
    });

    test('includes avatar_url when provided', () {
      const request = UpdateProfileRequest(
        displayName: 'Alex',
        avatarUrl: 'https://example.com/a.png',
      );
      final json = request.toJson();

      expect(json['display_name'], 'Alex');
      expect(json['avatar_url'], 'https://example.com/a.png');
    });
  });
}
