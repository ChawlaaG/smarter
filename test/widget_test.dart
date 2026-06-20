import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:smarter/main.dart';
import 'package:smarter/core/services/storage_service.dart';
import 'package:smarter/features/shared/data/local_repository.dart';

void main() {
  testWidgets('Avidya App Login Gate Smoke Test', (WidgetTester tester) async {
    // 1. Mock shared preferences
    SharedPreferences.setMockInitialValues({});
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final storageService = StorageService(prefs);

    // 2. Build our app inside ProviderScope with overridden storageServiceProvider
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          storageServiceProvider.overrideWithValue(storageService),
        ],
        child: const MyApp(),
      ),
    );

    // 3. Verify that the login page loads with the brand title
    expect(find.text('avidya.'), findsOneWidget);
    expect(find.text('Unveil the unseen. Bite-sized insights.'), findsOneWidget);

    // 4. Verify Google Sign-In and Guest buttons are present
    expect(find.text('Continue with Google'), findsOneWidget);
    expect(find.text('Continue as Guest'), findsOneWidget);
  });
}
