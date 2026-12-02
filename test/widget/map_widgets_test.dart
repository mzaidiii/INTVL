import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intvl/features/map/data/models/territory_feature.dart';
import 'package:intvl/features/map/data/models/territory_geometry.dart';
import 'package:intvl/features/map/data/models/territory_properties.dart';
import 'package:intvl/features/map/presentation/widgets/map_controls.dart';
import 'package:intvl/features/map/presentation/widgets/map_loading_overlay.dart';
import 'package:intvl/features/map/presentation/widgets/mapbox_token_missing_view.dart';
import 'package:intvl/features/map/presentation/widgets/territory_info_sheet.dart';
import 'package:intvl/features/map/presentation/widgets/territory_legend.dart';

void main() {
  group('Map Widgets UI Tests', () {
    testWidgets('TerritoryLegend displays labels for self and other players',
        (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: TerritoryLegend(),
          ),
        ),
      );

      expect(find.text('Your Territory'), findsOneWidget);
      expect(find.text('Other Players'), findsOneWidget);
    });

    testWidgets('MapLoadingOverlay renders syncing status and spinner',
        (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: MapLoadingOverlay(),
          ),
        ),
      );

      expect(find.text('Syncing territories...'), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
    });

    testWidgets(
        'TerritoryInfoSheet displays owner, ownership badge, and area for current player',
        (tester) async {
      var closeClicked = false;

      const feature = TerritoryFeature(
        properties: TerritoryProperties(
          territoryId: '12345678-abcd-ef01-2345-6789abcdef01',
          ownerId: 'player-mine',
          ownerName: 'HeroRunner',
          areaM2: 12500,
          version: 1,
        ),
        geometry: TerritoryGeometry(type: 'Polygon', coordinates: []),
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: TerritoryInfoSheet(
              territory: feature,
              currentUserId: 'player-mine',
              currentUserName: 'HeroRunner',
              onClose: () => closeClicked = true,
            ),
          ),
        ),
      );

      expect(find.text('Territory Details'), findsOneWidget);
      expect(find.text('HeroRunner'), findsOneWidget);
      expect(find.text('Your Territory'), findsOneWidget);
      expect(find.text('Area: 12,500 m²'), findsOneWidget);
      expect(find.text('ID: 12345678...'), findsOneWidget);

      await tester.tap(find.byIcon(Icons.close_rounded));
      expect(closeClicked, isTrue);
    });

    testWidgets(
        'TerritoryInfoSheet displays Other Player badge for different owner',
        (tester) async {
      const feature = TerritoryFeature(
        properties: TerritoryProperties(
          territoryId: '87654321-abcd-ef01-2345-6789abcdef01',
          ownerId: 'player-other',
          ownerName: 'AlexRival',
          areaM2: 8400,
          version: 1,
        ),
        geometry: TerritoryGeometry(type: 'Polygon', coordinates: []),
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: TerritoryInfoSheet(
              territory: feature,
              currentUserId: 'player-mine',
              currentUserName: 'HeroRunner',
              onClose: () {},
            ),
          ),
        ),
      );

      expect(find.text('AlexRival'), findsOneWidget);
      expect(find.text('Other Player'), findsOneWidget);
      expect(find.text('Area: 8,400 m²'), findsOneWidget);
    });

    testWidgets('MapControls renders zoom and recenter buttons and handles taps',
        (tester) async {
      var recentered = false;
      var zoomedIn = false;
      var zoomedOut = false;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: MapControls(
              isLocationAvailable: true,
              onRecenter: () => recentered = true,
              onZoomIn: () => zoomedIn = true,
              onZoomOut: () => zoomedOut = true,
            ),
          ),
        ),
      );

      expect(find.byIcon(Icons.my_location_rounded), findsOneWidget);
      expect(find.byIcon(Icons.add_rounded), findsOneWidget);
      expect(find.byIcon(Icons.remove_rounded), findsOneWidget);

      await tester.tap(find.byIcon(Icons.my_location_rounded));
      expect(recentered, isTrue);

      await tester.tap(find.byIcon(Icons.add_rounded));
      expect(zoomedIn, isTrue);

      await tester.tap(find.byIcon(Icons.remove_rounded));
      expect(zoomedOut, isTrue);
    });

    testWidgets('MapboxTokenMissingView renders setup instruction command',
        (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: MapboxTokenMissingView(),
          ),
        ),
      );

      expect(find.text('Mapbox Access Token Required'), findsOneWidget);
      expect(
        find.textContaining('MAPBOX_ACCESS_TOKEN'),
        findsWidgets,
      );
    });
  });
}
