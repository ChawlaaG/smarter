import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../core/services/gemini_service.dart';
import '../../auth/presentation/auth_controller.dart';
import 'local_repository.dart';
import 'remote_repository.dart';

abstract class SmarterRepository {
  /// Fetch all active learning topics.
  Future<List<String>> getActiveTopics();

  /// Add a new learning topic to the user's feed.
  Future<void> addTopic(String topicName);

  /// Remove a learning topic from the user's list.
  Future<void> removeTopic(String topicName);

  /// Fetch and filter unconsumed micro-learning cards for a specific topic.
  Future<List<LearningCardModel>> getCardsForTopic(String topicName);

  /// Mark a card tile as consumed (read) by the user.
  Future<void> markCardAsConsumed(String cardId, String topicName);

  /// Fetch the list of card IDs that the user has already read.
  Future<List<String>> getConsumedCardIds();

  /// Fetch the list of all bookmarked micro-learning cards.
  Future<List<LearningCardModel>> getBookmarkedCards();

  /// Toggle bookmark status of a card.
  Future<void> toggleBookmark(LearningCardModel card);

  /// Check if a card is bookmarked.
  Future<bool> isBookmarked(String cardId);
}

// Provider that dynamically switches between Local and Remote repository
final smarterRepositoryProvider = Provider<SmarterRepository>((ref) {
  final authState = ref.watch(authControllerProvider);
  
  bool isSupabaseInitialized = false;
  try {
    Supabase.instance;
    isSupabaseInitialized = true;
  } catch (_) {
    isSupabaseInitialized = false;
  }
  
  if (authState.isAuthenticated && isSupabaseInitialized) {
    return SupabaseRemoteRepository(ref);
  } else {
    return LocalEphemeralRepository(ref);
  }
});
