import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/theme.dart';
import '../../auth/presentation/auth_controller.dart';
import '../../feed/presentation/feed_screen.dart';
import '../../shared/data/smarter_repository.dart';
import '../../../core/services/gemini_service.dart';

// Riverpod Notifier (Notifier v3) to manage active topics
class TopicsNotifier extends Notifier<AsyncValue<List<String>>> {
  @override
  AsyncValue<List<String>> build() {
    Future.microtask(() => loadTopics());
    return const AsyncValue.loading();
  }

  SmarterRepository get _repo => ref.read(smarterRepositoryProvider);

  Future<void> loadTopics() async {
    try {
      final topics = await _repo.getActiveTopics();
      state = AsyncValue.data(topics);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  Future<void> addTopic(String topicName) async {
    if (topicName.trim().isEmpty) return;
    
    final current = state.value ?? [];
    if (current.any((t) => t.toLowerCase() == topicName.trim().toLowerCase())) {
      return; // Topic already exists
    }

    try {
      // Optimistic UI update
      final newTopic = topicName.trim();
      state = AsyncValue.data([...current, newTopic]);

      await _repo.addTopic(newTopic);
    } catch (e) {
      // Fallback on error
      loadTopics();
    }
  }

  Future<void> removeTopic(String topicName) async {
    final current = state.value ?? [];
    try {
      // Optimistic UI update
      state = AsyncValue.data(current.where((t) => t != topicName).toList());

      await _repo.removeTopic(topicName);
    } catch (e) {
      // Fallback on error
      loadTopics();
    }
  }
}

final topicsNotifierProvider = NotifierProvider<TopicsNotifier, AsyncValue<List<String>>>(TopicsNotifier.new);

// Notifier to manage bookmarked cards reactively
class BookmarksNotifier extends Notifier<AsyncValue<List<LearningCardModel>>> {
  @override
  AsyncValue<List<LearningCardModel>> build() {
    Future.microtask(() => loadBookmarks());
    return const AsyncValue.loading();
  }

  SmarterRepository get _repo => ref.read(smarterRepositoryProvider);

  Future<void> loadBookmarks() async {
    try {
      final bookmarks = await _repo.getBookmarkedCards();
      state = AsyncValue.data(bookmarks);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  Future<void> removeBookmark(LearningCardModel card) async {
    final current = state.value ?? [];
    try {
      // Optimistic UI update
      state = AsyncValue.data(current.where((c) => c.id != card.id).toList());
      await _repo.toggleBookmark(card);
    } catch (e) {
      loadBookmarks();
    }
  }
}

final bookmarksNotifierProvider = NotifierProvider<BookmarksNotifier, AsyncValue<List<LearningCardModel>>>(BookmarksNotifier.new);

class TopicHubScreen extends ConsumerStatefulWidget {
  const TopicHubScreen({super.key});

  @override
  ConsumerState<TopicHubScreen> createState() => _TopicHubScreenState();
}

class _TopicHubScreenState extends ConsumerState<TopicHubScreen> {
  final TextEditingController _searchController = TextEditingController();
  int _selectedTab = 0; // 0 = Topics, 1 = Bookmarks

  // Pre-curated premium topic recommendations to improve empty-state discoverability
  final List<Map<String, String>> _recommendedTopics = const [
    {'name': 'Neuroscience', 'icon': '🧠'},
    {'name': 'Quantum Physics', 'icon': '🌌'},
    {'name': 'Behavioral Economics', 'icon': '📈'},
    {'name': 'Biohacking', 'icon': '🧬'},
    {'name': 'Stoic Philosophy', 'icon': '🏛️'},
    {'name': 'Deep Tech', 'icon': '💻'},
  ];

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _handleAddTopic([String? customText]) {
    final text = customText ?? _searchController.text.trim();
    if (text.isNotEmpty) {
      ref.read(topicsNotifierProvider.notifier).addTopic(text);
      if (customText == null) {
        _searchController.clear();
      }
      FocusScope.of(context).unfocus();
    }
  }

  @override
  Widget build(BuildContext context) {
    final topicsState = ref.watch(topicsNotifierProvider);
    final authState = ref.watch(authControllerProvider);
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Text(
          'avidya.',
          style: textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.w800,
            fontSize: 22,
            letterSpacing: -0.5,
          ),
        ),
        actions: [
          // Authentication status sign-out/in
          if (authState.isAuthenticated) ...[
            Padding(
              padding: const EdgeInsets.only(right: 8.0),
              child: TextButton.icon(
                onPressed: () => ref.read(authControllerProvider.notifier).signOut(),
                style: TextButton.styleFrom(foregroundColor: AppTheme.textSecondary),
                icon: const Icon(Icons.logout, size: 16),
                label: const Text('Sign Out', style: TextStyle(fontSize: 12)),
              ),
            ),
          ] else ...[
            Padding(
              padding: const EdgeInsets.only(right: 8.0),
              child: TextButton.icon(
                onPressed: () => ref.read(authControllerProvider.notifier).signOut(), // Returns to login screen
                style: TextButton.styleFrom(foregroundColor: AppTheme.primary),
                icon: const Icon(Icons.login, size: 16),
                label: const Text('Sign In', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
              ),
            ),
          ]
        ],
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 16),
              
              // Dynamic greeting header
              Text(
                'Explore and learn.',
                style: textTheme.displayMedium?.copyWith(
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                  letterSpacing: -0.5,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                authState.isAuthenticated 
                  ? 'Welcome back, ${authState.displayName}. Synced with cloud.'
                  : 'Running in Guest Mode. Progress saved locally.',
                style: textTheme.bodyMedium?.copyWith(
                  color: AppTheme.textMuted,
                  fontSize: 13,
                ),
              ),
              const SizedBox(height: 24),

              // Search Box input (hidden on Bookmarks tab)
              if (_selectedTab == 0) ...[
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _searchController,
                        textCapitalization: TextCapitalization.words,
                        decoration: const InputDecoration(
                          hintText: 'Add a topic (e.g. Behavioral Economics)',
                          prefixIcon: Icon(Icons.search, color: AppTheme.textMuted),
                        ),
                        onSubmitted: (_) => _handleAddTopic(),
                      ),
                    ),
                    const SizedBox(width: 12),
                    GestureDetector(
                      onTap: () => _handleAddTopic(),
                      child: Container(
                        width: 56,
                        height: 56,
                        decoration: BoxDecoration(
                          gradient: AppTheme.cardAccentGradient,
                          borderRadius: BorderRadius.circular(16),
                          boxShadow: [
                            BoxShadow(
                              color: AppTheme.primary.withValues(alpha: 0.3),
                              blurRadius: 10,
                              offset: const Offset(0, 4),
                            )
                          ],
                        ),
                        child: const Icon(
                          Icons.add,
                          color: Colors.white,
                          size: 26,
                        ),
                      ),
                    )
                  ],
                ),
                const SizedBox(height: 24),
              ],

              // Custom Sliding Segmented Tabs
              Container(
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.02),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: Colors.white.withValues(alpha: 0.05)),
                ),
                padding: const EdgeInsets.all(4),
                child: Row(
                  children: [
                    Expanded(
                      child: GestureDetector(
                        onTap: () {
                          setState(() {
                            _selectedTab = 0;
                          });
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          decoration: BoxDecoration(
                            color: _selectedTab == 0 ? AppTheme.surfaceElevated : Colors.transparent,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            'My Topics',
                            textAlign: TextAlign.center,
                            style: textTheme.labelLarge?.copyWith(
                              color: _selectedTab == 0 ? AppTheme.textPrimary : AppTheme.textSecondary,
                              fontSize: 13,
                              fontWeight: _selectedTab == 0 ? FontWeight.bold : FontWeight.normal,
                            ),
                          ),
                        ),
                      ),
                    ),
                    Expanded(
                      child: GestureDetector(
                        onTap: () {
                          setState(() {
                            _selectedTab = 1;
                          });
                          // Refresh bookmarks on tab load
                          ref.read(bookmarksNotifierProvider.notifier).loadBookmarks();
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          decoration: BoxDecoration(
                            color: _selectedTab == 1 ? AppTheme.surfaceElevated : Colors.transparent,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            'Saved Insights 🔖',
                            textAlign: TextAlign.center,
                            style: textTheme.labelLarge?.copyWith(
                              color: _selectedTab == 1 ? AppTheme.textPrimary : AppTheme.textSecondary,
                              fontSize: 13,
                              fontWeight: _selectedTab == 1 ? FontWeight.bold : FontWeight.normal,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 24),

              // Tab Body View switcher
              Expanded(
                child: _selectedTab == 0
                    ? _buildTopicsTab(topicsState, textTheme)
                    : _buildSavedInsightsTab(ref.watch(bookmarksNotifierProvider), textTheme),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTopicsTab(AsyncValue<List<String>> topicsState, TextTheme textTheme) {
    return topicsState.when(
      loading: () => const Center(
        child: CircularProgressIndicator(
          valueColor: AlwaysStoppedAnimation<Color>(AppTheme.primary),
        ),
      ),
      error: (err, stack) => Center(
        child: Text(
          'Failed to load topics: $err',
          style: const TextStyle(color: Colors.redAccent),
        ),
      ),
      data: (topics) {
        if (topics.isEmpty) {
          return SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: 40),
                Icon(
                  Icons.menu_book, 
                  size: 48, 
                  color: AppTheme.textMuted.withValues(alpha: 0.4)
                ),
                const SizedBox(height: 16),
                Center(
                  child: Text(
                    'No learning domains yet.',
                    style: textTheme.titleLarge?.copyWith(
                      color: AppTheme.textSecondary,
                      fontSize: 16,
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                Center(
                  child: Text(
                    'Get started by choosing a suggested topic below:',
                    style: textTheme.bodyMedium?.copyWith(
                      color: AppTheme.textMuted,
                    ),
                  ),
                ),
                const SizedBox(height: 28),
                
                // recommended topic suggestions grid
                GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    mainAxisSpacing: 12,
                    crossAxisSpacing: 12,
                    childAspectRatio: 2.2,
                  ),
                  itemCount: _recommendedTopics.length,
                  itemBuilder: (context, index) {
                    final item = _recommendedTopics[index];
                    return GestureDetector(
                      onTap: () => _handleAddTopic(item['name']),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                        decoration: BoxDecoration(
                          color: AppTheme.surface,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: AppTheme.surfaceElevated.withValues(alpha: 0.3),
                            width: 1,
                          ),
                        ),
                        child: Row(
                          children: [
                            Text(
                              item['icon']!,
                              style: const TextStyle(fontSize: 18),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                item['name']!,
                                style: textTheme.labelLarge?.copyWith(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ],
            ),
          );
        }

        return ListView.builder(
          physics: const BouncingScrollPhysics(),
          itemCount: topics.length,
          itemBuilder: (context, index) {
            final topic = topics[index];
            return Padding(
              padding: const EdgeInsets.only(bottom: 12.0),
              child: GestureDetector(
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (context) => FeedScreen(topicName: topic),
                    ),
                  ).then((_) {
                    // Force refresh active topics list when returning from feed screen
                    ref.read(topicsNotifierProvider.notifier).loadTopics();
                  });
                },
                child: Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: AppTheme.surface,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: AppTheme.surfaceElevated.withValues(alpha: 0.4),
                      width: 1,
                    ),
                  ),
                  child: Row(
                    children: [
                      // Subtle colored dot indicator
                      Container(
                        width: 10,
                        height: 10,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: RadialGradient(
                            colors: [
                              Colors.white,
                              [
                                AppTheme.primary,
                                AppTheme.secondary,
                                AppTheme.accent
                              ][index % 3],
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Text(
                          topic,
                          style: textTheme.titleLarge?.copyWith(
                            fontSize: 17,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      IconButton(
                        icon: const Icon(
                          Icons.close,
                          color: AppTheme.textMuted,
                          size: 18,
                        ),
                        onPressed: () {
                          ref.read(topicsNotifierProvider.notifier).removeTopic(topic);
                        },
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildSavedInsightsTab(AsyncValue<List<LearningCardModel>> bookmarksState, TextTheme textTheme) {
    return bookmarksState.when(
      loading: () => const Center(
        child: CircularProgressIndicator(
          valueColor: AlwaysStoppedAnimation<Color>(AppTheme.primary),
        ),
      ),
      error: (err, stack) => Center(
        child: Text(
          'Failed to load bookmarks: $err',
          style: const TextStyle(color: Colors.redAccent),
        ),
      ),
      data: (bookmarks) {
        if (bookmarks.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.bookmark_outline_rounded,
                  size: 48,
                  color: AppTheme.textMuted.withValues(alpha: 0.4),
                ),
                const SizedBox(height: 16),
                Text(
                  'Your library is empty.',
                  style: textTheme.titleLarge?.copyWith(
                    color: AppTheme.textSecondary,
                    fontSize: 16,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Bookmark key insights inside cards to save them.',
                  style: textTheme.bodyMedium?.copyWith(
                    color: AppTheme.textMuted,
                  ),
                ),
              ],
            ),
          );
        }

        return ListView.builder(
          physics: const BouncingScrollPhysics(),
          itemCount: bookmarks.length,
          itemBuilder: (context, index) {
            final card = bookmarks[index];
            final displayTopic = card.topic ?? 'Insight';

            return Padding(
              padding: const EdgeInsets.only(bottom: 12.0),
              child: GestureDetector(
                onTap: () => _showBookmarkDetailsDialog(context, card, textTheme),
                child: Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: AppTheme.surface,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: AppTheme.surfaceElevated.withValues(alpha: 0.4),
                      width: 1,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Card topic header
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.04),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              displayTopic.toUpperCase(),
                              style: textTheme.labelLarge?.copyWith(
                                fontSize: 9,
                                color: AppTheme.getAccentForTopic(displayTopic),
                                letterSpacing: 1.0,
                              ),
                            ),
                          ),
                          IconButton(
                            icon: const Icon(
                              Icons.bookmark_rounded,
                              color: Colors.amber,
                              size: 18,
                            ),
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(),
                            onPressed: () {
                              ref.read(bookmarksNotifierProvider.notifier).removeBookmark(card);
                            },
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Text(
                        card.title,
                        style: textTheme.titleLarge?.copyWith(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        card.takeaway,
                        style: textTheme.bodyMedium?.copyWith(
                          fontSize: 13,
                          color: AppTheme.textSecondary,
                          fontStyle: FontStyle.italic,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  void _showBookmarkDetailsDialog(BuildContext context, LearningCardModel card, TextTheme textTheme) {
    final displayTopic = card.topic ?? 'Insight';
    final topicColor = AppTheme.getAccentForTopic(displayTopic);

    showGeneralDialog(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Insight Detail',
      transitionDuration: const Duration(milliseconds: 250),
      pageBuilder: (context, anim1, anim2) {
        return Center(
          child: Material(
            color: Colors.transparent,
            child: Container(
              margin: const EdgeInsets.symmetric(horizontal: 24),
              padding: const EdgeInsets.all(24),
              width: double.infinity,
              height: 480,
              decoration: BoxDecoration(
                gradient: AppTheme.getGradientForTopic(displayTopic),
                borderRadius: BorderRadius.circular(28),
                border: Border.all(color: Colors.white.withValues(alpha: 0.08), width: 1.5),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.6),
                    blurRadius: 30,
                    offset: const Offset(0, 10),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.05),
                          borderRadius: BorderRadius.circular(30),
                        ),
                        child: Text(
                          displayTopic.toUpperCase(),
                          style: textTheme.labelLarge?.copyWith(
                            fontSize: 9,
                            color: AppTheme.textSecondary,
                            letterSpacing: 1.2,
                          ),
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close, color: AppTheme.textPrimary, size: 20),
                        onPressed: () => Navigator.of(context).pop(),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  Text(
                    card.title,
                    style: textTheme.displayMedium?.copyWith(
                      fontSize: 24,
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Expanded(
                    child: SingleChildScrollView(
                      physics: const BouncingScrollPhysics(),
                      child: Text(
                        card.content,
                        style: textTheme.bodyLarge?.copyWith(
                          fontSize: 16,
                          color: AppTheme.textPrimary,
                          height: 1.5,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: AppTheme.glassDecoration(
                      opacity: 0.04,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'TAKEAWAY',
                          style: textTheme.labelLarge?.copyWith(
                            color: topicColor,
                            fontSize: 9,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 1.2,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          card.takeaway,
                          style: textTheme.bodyMedium?.copyWith(
                            color: AppTheme.textPrimary,
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            fontStyle: FontStyle.italic,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  ElevatedButton.icon(
                    onPressed: () {
                      ref.read(bookmarksNotifierProvider.notifier).removeBookmark(card);
                      Navigator.of(context).pop();
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.redAccent.withValues(alpha: 0.1),
                      foregroundColor: Colors.redAccent,
                      side: const BorderSide(color: Colors.redAccent, width: 1),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    icon: const Icon(Icons.delete_outline, size: 16),
                    label: const Text('Unsave Bookmark', style: TextStyle(fontWeight: FontWeight.bold)),
                  ),
                ],
              ),
            ),
          ),
        );
      },
      transitionBuilder: (context, anim1, anim2, child) {
        return ScaleTransition(
          scale: CurvedAnimation(parent: anim1, curve: Curves.easeOutBack),
          child: FadeTransition(opacity: anim1, child: child),
        );
      },
    );
  }
}
