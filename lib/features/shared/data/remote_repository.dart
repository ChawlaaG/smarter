import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../core/services/gemini_service.dart';
import '../../../core/services/storage_service.dart';
import 'local_repository.dart';
import 'smarter_repository.dart';

final supabaseClientProvider = Provider<SupabaseClient>((ref) {
  return Supabase.instance.client;
});

class SupabaseRemoteRepository implements SmarterRepository {
  final Ref _ref;

  SupabaseRemoteRepository(this._ref);

  SupabaseClient get _client => _ref.read(supabaseClientProvider);
  GeminiService get _gemini => _ref.read(geminiServiceProvider);
  StorageService get _storage => _ref.read(storageServiceProvider);

  @override
  Future<List<String>> getActiveTopics() async {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) return [];

    try {
      final response = await _client
          .from('topics')
          .select('name')
          .eq('user_id', userId)
          .order('created_at', ascending: true);

      final list = response as List;
      return list.map((e) => e['name'] as String).toList();
    } catch (e) {
      print('Error fetching active topics from Supabase: $e');
      return [];
    }
  }

  @override
  Future<void> addTopic(String topicName) async {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) return;

    try {
      await _client.from('topics').insert({
        'user_id': userId,
        'name': topicName,
      });
    } catch (e) {
      print('Error adding topic in Supabase: $e');
    }
  }

  @override
  Future<void> removeTopic(String topicName) async {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) return;

    try {
      await _client
          .from('topics')
          .delete()
          .eq('user_id', userId)
          .eq('name', topicName);
    } catch (e) {
      print('Error removing topic in Supabase: $e');
    }
  }

  @override
  Future<List<LearningCardModel>> getCardsForTopic(String topicName) async {
    // 1. Fetch live or fallback cards from Gemini
    final cards = await _gemini.generateCardsForTopic(topicName);

    // 2. Fetch consumed card IDs
    final consumedIds = await getConsumedCardIds();

    // 3. Filter out consumed cards
    final unconsumed = cards.where((card) => !consumedIds.contains(card.id)).toList();

    // Reset loop if all cards are consumed to ensure seamless learning
    if (unconsumed.isEmpty) {
      return cards;
    }

    return unconsumed;
  }

  @override
  Future<void> markCardAsConsumed(String cardId, String topicName) async {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) return;

    try {
      // Find the topic primary key UUID from table
      final topicResponse = await _client
          .from('topics')
          .select('id')
          .eq('user_id', userId)
          .eq('name', topicName)
          .maybeSingle();

      if (topicResponse == null) return;
      final topicId = topicResponse['id'];

      // Mark card consumed for user
      await _client.from('consumed_tiles').insert({
        'user_id': userId,
        'topic_id': topicId,
        'tile_id': cardId,
      });
    } catch (e) {
      // Silent error: ignore duplicate inserts (UPSERT behavior) or database drops
      print('Error marking tile consumed in Supabase: $e');
    }
  }

  @override
  Future<List<String>> getConsumedCardIds() async {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) return [];

    try {
      final response = await _client
          .from('consumed_tiles')
          .select('tile_id')
          .eq('user_id', userId);

      final list = response as List;
      return list.map((e) => e['tile_id'] as String).toList();
    } catch (e) {
      print('Error fetching consumed tile IDs from Supabase: $e');
      return [];
    }
  }

  @override
  Future<List<LearningCardModel>> getBookmarkedCards() async {
    final list = _storage.getBookmarkedCardsJson();
    return list.map((item) => LearningCardModel.fromJson(jsonDecode(item))).toList();
  }

  @override
  Future<void> toggleBookmark(LearningCardModel card) async {
    final isFav = _storage.isCardBookmarked(card.id);
    if (isFav) {
      await _storage.deleteBookmark(card.id);
    } else {
      final jsonStr = jsonEncode(card.toJson());
      await _storage.saveBookmarkJson(card.id, jsonStr);
    }
  }

  @override
  Future<bool> isBookmarked(String cardId) async {
    return _storage.isCardBookmarked(cardId);
  }
}
