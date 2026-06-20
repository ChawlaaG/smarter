import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'core/config/env_config.dart';
import 'core/theme/theme.dart';
import 'core/services/storage_service.dart';
import 'features/auth/presentation/auth_controller.dart';
import 'features/auth/presentation/login_screen.dart';
import 'features/topics/presentation/topic_hub_screen.dart';
import 'features/shared/data/local_repository.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Print compile-time environment config log
  EnvConfig.printConfigStatus();

  // Initialize local persistent storage
  final SharedPreferences prefs = await SharedPreferences.getInstance();
  final storageService = StorageService(prefs);

  // Initialize Supabase if credentials are provided in the compile-time configuration
  if (EnvConfig.isSupabaseConfigured) {
    try {
      await Supabase.initialize(
        url: EnvConfig.supabaseUrl,
        publishableKey: EnvConfig.supabaseAnonKey,
      );
      print('Supabase initialized successfully.');
    } catch (e) {
      print('Failed to initialize Supabase: $e. Running in local fallback mode.');
    }
  }

  runApp(
    ProviderScope(
      overrides: [
        // Inject the initialized storage service instance
        storageServiceProvider.overrideWithValue(storageService),
      ],
      child: const MyApp(),
    ),
  );
}

class MyApp extends ConsumerWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authControllerProvider);

    return MaterialApp(
      title: 'Avidya',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.darkTheme,
      // Adaptive routing based on state mode selection
      home: authState.hasSelectedMode
          ? const TopicHubScreen()
          : const LoginScreen(),
    );
  }
}
