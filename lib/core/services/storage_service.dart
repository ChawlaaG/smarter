import 'package:shared_preferences/shared_preferences.dart';

class StorageService {
  final SharedPreferences _prefs;

  StorageService(this._prefs);

  static const String _keyGuestTopics = 'smarter_guest_topics';
  static const String _keyGuestConsumedCards = 'smarter_guest_consumed_cards';

  // --- Guest Topics ---

  List<String> getGuestTopics() {
    return _prefs.getStringList(_keyGuestTopics) ?? ['Nutrition', 'Space Science', 'Mental Health'];
  }

  Future<void> addGuestTopic(String topic) async {
    final topics = getGuestTopics();
    if (!topics.contains(topic)) {
      topics.add(topic);
      await _prefs.setStringList(_keyGuestTopics, topics);
    }
  }

  Future<void> removeGuestTopic(String topic) async {
    final topics = getGuestTopics();
    if (topics.contains(topic)) {
      topics.remove(topic);
      await _prefs.setStringList(_keyGuestTopics, topics);
    }
  }

  // --- Guest Consumed Cards ---

  List<String> getGuestConsumedCards() {
    return _prefs.getStringList(_keyGuestConsumedCards) ?? [];
  }

  Future<void> markGuestCardConsumed(String cardId) async {
    final consumed = getGuestConsumedCards();
    if (!consumed.contains(cardId)) {
      consumed.add(cardId);
      await _prefs.setStringList(_keyGuestConsumedCards, consumed);
    }
  }

  // --- Bookmarked Cards ---
  static const String _keyGuestBookmarkedCards = 'smarter_guest_bookmarked_cards';

  List<String> getBookmarkedCardsJson() {
    return _prefs.getStringList(_keyGuestBookmarkedCards) ?? [];
  }

  Future<void> saveBookmarkJson(String cardId, String jsonStr) async {
    final bookmarks = getBookmarkedCardsJson();
    // Remove if already exists to prevent duplicate entries
    bookmarks.removeWhere((item) => item.contains('"id":"$cardId"') || item.contains('"id": "$cardId"'));
    bookmarks.add(jsonStr);
    await _prefs.setStringList(_keyGuestBookmarkedCards, bookmarks);
  }

  Future<void> deleteBookmark(String cardId) async {
    final bookmarks = getBookmarkedCardsJson();
    bookmarks.removeWhere((item) => item.contains('"id":"$cardId"') || item.contains('"id": "$cardId"'));
    await _prefs.setStringList(_keyGuestBookmarkedCards, bookmarks);
  }

  bool isCardBookmarked(String cardId) {
    final bookmarks = getBookmarkedCardsJson();
    return bookmarks.any((item) => item.contains('"id":"$cardId"') || item.contains('"id": "$cardId"'));
  }

  // --- Clear Guest Session data ---

  Future<void> clearGuestData() async {
    await _prefs.remove(_keyGuestTopics);
    await _prefs.remove(_keyGuestConsumedCards);
    await _prefs.remove(_keyGuestBookmarkedCards);
  }
}
