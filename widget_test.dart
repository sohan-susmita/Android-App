import 'package:flutter_test/flutter_test.dart';

import 'package:weather_app/main.dart';

void main() {
  testWidgets('Weather app shows the refreshed landing UI', (tester) async {
    await tester.pumpWidget(const WeatherApp());
    await tester.pump();

    expect(find.text('SkyCast'), findsOneWidget);
    expect(find.text('A fresh, calmer take on the forecast.'), findsOneWidget);
    expect(find.text('Search city'), findsOneWidget);
  });
}
