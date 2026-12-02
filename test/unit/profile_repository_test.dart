import 'package:flutter_test/flutter_test.dart';
import 'package:intvl/core/errors/app_exception.dart';
import 'package:intvl/features/profile/data/datasources/profile_remote_datasource.dart';
import 'package:intvl/features/profile/data/models/player_model.dart';
import 'package:intvl/features/profile/data/models/player_stats_model.dart';
import 'package:intvl/features/profile/data/models/update_profile_request.dart';
import 'package:intvl/features/profile/data/repositories/profile_repository_impl.dart';

class FakeProfileRemoteDataSource implements ProfileRemoteDataSource {
  PlayerModel mockProfile = PlayerModel(
    playerId: 'fake-id',
    displayName: 'Original Name',
    avatarUrl: null,
    createdAt: DateTime.now(),
  );

  UpdateProfileRequest? lastRequest;

  @override
  Future<PlayerModel> getMyProfile() async {
    return mockProfile;
  }

  @override
  Future<PlayerModel> getPlayerProfile(String playerId) async {
    return mockProfile;
  }

  @override
  Future<PlayerModel> updateProfile(UpdateProfileRequest request) async {
    lastRequest = request;
    mockProfile = mockProfile.copyWith(
      displayName: request.displayName ?? mockProfile.displayName,
      avatarUrl: request.avatarUrl ?? mockProfile.avatarUrl,
    );
    return mockProfile;
  }

  @override
  Future<PlayerStatsModel> getPlayerStats(String playerId) async {
    return PlayerStatsModel(
      playerId: playerId,
      ownedAreaM2: 5000.0,
      coveredAreaM2: 10000.0,
      distanceM: 3000.0,
      territoryCount: 1,
    );
  }
}

void main() {
  group('ProfileRepositoryImpl', () {
    late FakeProfileRemoteDataSource fakeDataSource;
    late ProfileRepositoryImpl repository;

    setUp(() {
      fakeDataSource = FakeProfileRemoteDataSource();
      repository = ProfileRepositoryImpl(fakeDataSource);
    });

    test('getMyProfile returns player model from remote datasource', () async {
      final profile = await repository.getMyProfile();
      expect(profile.playerId, 'fake-id');
      expect(profile.displayName, 'Original Name');
    });

    test('updateProfile validates minimum length (throws ValidationException when empty)', () async {
      expect(
        () => repository.updateProfile(displayName: ''),
        throwsA(isA<ValidationException>()),
      );
    });

    test('updateProfile validates maximum length (throws ValidationException when > 40 chars)', () async {
      final longName = 'A' * 41;
      expect(
        () => repository.updateProfile(displayName: longName),
        throwsA(isA<ValidationException>()),
      );
    });

    test('updateProfile succeeds with valid 1-40 character name', () async {
      final updated = await repository.updateProfile(
        displayName: 'Valid Runner Name',
        avatarUrl: 'https://example.com/avatar.png',
      );

      expect(updated.displayName, 'Valid Runner Name');
      expect(updated.avatarUrl, 'https://example.com/avatar.png');
      expect(fakeDataSource.lastRequest?.displayName, 'Valid Runner Name');
    });
  });
}
