import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:obms_app/models/user_model.dart';
import 'package:obms_app/screens/officeboy/ob_set_location_screen.dart';

// T3: Demo map must render both geofence circles and dispose without error.
// Google Maps platform channels are mocked; API calls go to the running
// local API (http://localhost:5000) so presence/destination data is real.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  for (var mapId = 0; mapId < 6; mapId++) {
    MethodChannel('plugins.flutter.io/google_maps_$mapId')
        .setMockMethodCallHandler((call) async {
      if (call.method == 'map#waitForMap') return null;
      return null;
    });
  }
  MethodChannel('plugins.flutter.io/google_maps_flutter')
      .setMockMethodCallHandler((call) async => null);

  final user = UserModel(
    id: 5,
    name: 'Mushtaq',
    role: 1,
    roleText: 'Office Boy',
  );

  testWidgets('shows 300m university + 50m destination circles',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(home: ObSetLocationScreen(user: user)),
    );
    await tester.pumpAndSettle();

    final map = tester.widget<GoogleMap>(find.byType(GoogleMap));
    expect(map.circles.length, 2);

    final ids = map.circles.map((c) => c.circleId.value).toList();
    expect(ids, contains('campus_boundary'));
    expect(ids, contains('destination_boundary'));

    final campus = map.circles.firstWhere(
      (c) => c.circleId.value == 'campus_boundary',
    );
    final destination = map.circles.firstWhere(
      (c) => c.circleId.value == 'destination_boundary',
    );
    expect(campus.radius, 300);
    expect(destination.radius, 50);
    expect(campus.strokeColor, isNot(destination.strokeColor));

    // Legend + status panel show both boundaries.
    expect(find.text('University 300m'), findsOneWidget);
    expect(find.text('Destination 50m'), findsOneWidget);
    expect(find.textContaining('University:'), findsWidgets);
    expect(find.textContaining('Destination:'), findsWidgets);

    // Unmount -> dispose path must not throw.
    await tester.pumpWidget(const MaterialApp(home: SizedBox.shrink()));
    await tester.pumpAndSettle();
  });
}
