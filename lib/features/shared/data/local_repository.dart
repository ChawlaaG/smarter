import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/services/gemini_service.dart';
import '../../../core/services/storage_service.dart';
import 'smarter_repository.dart';

// Service providers (to be overridden in main.dart)
final storageServiceProvider = Provider<StorageService>((ref) {
  throw UnimplementedError('storageServiceProvider is not overridden');
});

final geminiServiceProvider = Provider<GeminiService>((ref) {
  return GeminiService();
});

class LocalEphemeralRepository implements SmarterRepository {
  final Ref _ref;

  LocalEphemeralRepository(this._ref);

  StorageService get _storage => _ref.read(storageServiceProvider);
  GeminiService get _gemini => _ref.read(geminiServiceProvider);

  @override
  Future<List<String>> getActiveTopics() async {
    // Return from shared preferences storage
    return _storage.getGuestTopics();
  }

  @override
  Future<void> addTopic(String topicName) async {
    await _storage.addGuestTopic(topicName);
  }

  @override
  Future<void> removeTopic(String topicName) async {
    await _storage.removeGuestTopic(topicName);
  }

  @override
  Future<List<LearningCardModel>> getCardsForTopic(String topicName) async {
    // 1. Generate cards for this topic from Gemini Service
    final cards = await _gemini.generateCardsForTopic(topicName);

    // 2. Fetch locally consumed cards
    final consumedIds = await getConsumedCardIds();

    // 3. Filter out cards that have been consumed to prevent duplicates
    final unconsumed = cards.where((card) => !consumedIds.contains(card.id)).toList();

    // If all cards were consumed, return all cards (reset loop to ensure endless learning)
    if (unconsumed.isEmpty) {
      return cards;
    }

    return unconsumed;
  }

  @override
  Future<void> markCardAsConsumed(String cardId, String topicName) async {
    await _storage.markGuestCardConsumed(cardId);
  }

  @override
  Future<List<String>> getConsumedCardIds() async {
    return _storage.getGuestConsumedCards();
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
