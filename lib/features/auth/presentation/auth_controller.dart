import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../core/config/env_config.dart';

class AuthState {
  final bool isAuthenticated;
  final bool hasSelectedMode; // Track whether user has selected guest or auth mode to skip login screen
  final String? userId;
  final String? email;
  final String? displayName;
  final bool isLoading;
  final String? errorMessage;

  AuthState({
    required this.isAuthenticated,
    required this.hasSelectedMode,
    this.userId,
    this.email,
    this.displayName,
    this.isLoading = false,
    this.errorMessage,
  });

  factory AuthState.initial() {
    return AuthState(
      isAuthenticated: false,
      hasSelectedMode: false,
      isLoading: false,
    );
  }

  AuthState copyWith({
    bool? isAuthenticated,
    bool? hasSelectedMode,
    String? userId,
    String? email,
    String? displayName,
    bool? isLoading,
    String? errorMessage,
  }) {
    return AuthState(
      isAuthenticated: isAuthenticated ?? this.isAuthenticated,
      hasSelectedMode: hasSelectedMode ?? this.hasSelectedMode,
      userId: userId ?? this.userId,
      email: email ?? this.email,
      displayName: displayName ?? this.displayName,
      isLoading: isLoading ?? this.isLoading,
      errorMessage: errorMessage ?? this.errorMessage,
    );
  }
}

class AuthController extends Notifier<AuthState> {
  @override
  AuthState build() {
    if (EnvConfig.isSupabaseConfigured) {
      try {
        final client = Supabase.instance.client;
        final session = client.auth.currentSession;
        if (session != null) {
          final user = session.user;
          return AuthState(
            isAuthenticated: true,
            hasSelectedMode: true,
            userId: user.id,
            email: user.email,
            displayName: user.userMetadata?['full_name'] ?? user.email?.split('@')[0],
          );
        }
      } catch (e) {
        // Suppress print warning or print in debug only
      }
    }
    return AuthState.initial();
  }

  /// Triggers a modern native Google Account Chooser popup on the device.
  Future<void> signInWithGoogle() async {
    state = state.copyWith(isLoading: true, errorMessage: null);

    if (EnvConfig.isSupabaseConfigured) {
      try {
        // Your Web OAuth Client ID created on the Google Auth Platform.
        // It provides the verified idToken matching the backend audience.
        const webClientId = '1070612276550-t51gdp92ongbhcp7geose10pg5u9ci8i.apps.googleusercontent.com';
        
        final googleSignIn = GoogleSignIn.instance;
        await googleSignIn.initialize(
          serverClientId: webClientId,
        );
        
        // 1. Open native bottom-sheet account chooser
        final googleUser = await googleSignIn.authenticate();
        if (googleUser == null) {
          // User cancelled sign-in sheet
          state = state.copyWith(isLoading: false);
          return;
        }

        // 2. Extract Google authentication tokens
        final googleAuth = await googleUser.authentication;
        final String? idToken = googleAuth.idToken;

        if (idToken == null) {
          throw Exception('Failed to retrieve Google Identity ID Token.');
        }

        // 3. Authenticate with Supabase using the ID Token (No browser redirects needed!)
        final client = Supabase.instance.client;
        final AuthResponse authResponse = await client.auth.signInWithIdToken(
          provider: OAuthProvider.google,
          idToken: idToken,
        );

        final user = authResponse.user;
        if (user != null) {
          state = AuthState(
            isAuthenticated: true,
            hasSelectedMode: true,
            userId: user.id,
            email: user.email,
            displayName: user.userMetadata?['full_name'] ?? user.email?.split('@')[0],
            isLoading: false,
          );
        } else {
          throw Exception('Auth response returned empty profile.');
        }
      } catch (e) {
        print('Native Google Sign-In failed: $e. Falling back to local mock session.');
        _useMockSession();
      }
    } else {
      await Future.delayed(const Duration(seconds: 1)); // Simulate latency
      _useMockSession();
    }
  }

  void _useMockSession() {
    state = AuthState(
      isAuthenticated: true,
      hasSelectedMode: true,
      userId: 'mock-user-12345',
      email: 'alex.smarter@example.com',
      displayName: 'Alex Carter',
      isLoading: false,
    );
  }

  /// Explicitly continue into Guest Mode.
  void continueAsGuest() {
    state = AuthState(
      isAuthenticated: false,
      hasSelectedMode: true,
      isLoading: false,
    );
  }

  /// Sign out the current session and revert to Guest Mode.
  Future<void> signOut() async {
    state = state.copyWith(isLoading: true);
    
    // Sign out from native Google account to allow switching users
    try {
      await GoogleSignIn.instance.signOut();
    } catch (_) {}

    if (EnvConfig.isSupabaseConfigured) {
      try {
        await Supabase.instance.client.auth.signOut();
      } catch (e) {
        // Suppress print warning or print in debug only
      }
    }
    state = AuthState.initial();
  }
}

// Global Auth Provider using modern NotifierProvider
final authControllerProvider = NotifierProvider<AuthController, AuthState>(AuthController.new);
