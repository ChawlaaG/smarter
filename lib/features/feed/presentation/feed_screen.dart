import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/theme.dart';
import '../../shared/data/smarter_repository.dart';
import '../../../core/services/gemini_service.dart';
import 'widgets/learning_card.dart';
import 'quiz_screen.dart';

// Feed state mapping model
class FeedState {
  final List<LearningCardModel> cards;
  final bool isLoading;
  final bool isFetchingMore;
  final String? errorMessage;

  FeedState({
    required this.cards,
    this.isLoading = false,
    this.isFetchingMore = false,
    this.errorMessage,
  });

  FeedState copyWith({
    List<LearningCardModel>? cards,
    bool? isLoading,
    bool? isFetchingMore,
    String? errorMessage,
  }) {
    return FeedState(
      cards: cards ?? this.cards,
      isLoading: isLoading ?? this.isLoading,
      isFetchingMore: isFetchingMore ?? this.isFetchingMore,
      errorMessage: errorMessage ?? this.errorMessage,
    );
  }
}

// Feed state notifier scoped by topic name (Riverpod 3 Notifier.family)
class FeedNotifier extends Notifier<FeedState> {
  final String topicName;

  FeedNotifier(this.topicName);

  @override
  FeedState build() {
    Future.microtask(() => loadInitialCards());
    return FeedState(cards: []);
  }

  SmarterRepository get _repo => ref.read(smarterRepositoryProvider);

  Future<void> loadInitialCards() async {
    state = state.copyWith(isLoading: true, errorMessage: null);
    try {
      final initialCards = await _repo.getCardsForTopic(topicName);
      state = state.copyWith(
        cards: initialCards,
        isLoading: false,
      );
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Failed to load micro-insights: $e',
      );
    }
  }

  /// Proactively fetches additional cards in the background to ensure seamless swiping.
  Future<void> prefetchMoreCards() async {
    if (state.isFetchingMore) return;
    state = state.copyWith(isFetchingMore: true);

    try {
      final nextCards = await _repo.getCardsForTopic(topicName);

      // Filter out duplicate IDs to maintain list uniqueness
      final existingIds = state.cards.map((c) => c.id).toSet();
      final filteredNext = nextCards.where((c) => !existingIds.contains(c.id)).toList();

      if (filteredNext.isNotEmpty) {
        state = state.copyWith(
          cards: [...state.cards, ...filteredNext],
          isFetchingMore: false,
        );
      } else {
        // Fallback: Loop existing cards with fresh IDs to maintain endless scroll
        final looped = nextCards.map((c) => LearningCardModel(
          id: '${c.id}_loop_${DateTime.now().millisecondsSinceEpoch}',
          title: c.title,
          content: c.content,
          takeaway: c.takeaway,
        )).toList();

        state = state.copyWith(
          cards: [...state.cards, ...looped],
          isFetchingMore: false,
        );
      }
    } catch (e) {
      state = state.copyWith(isFetchingMore: false);
    }
  }

  /// Mark a card as read/consumed in storage or database
  Future<void> consumeCard(String cardId) async {
    try {
      await _repo.markCardAsConsumed(cardId, topicName);
    } catch (e) {
      // Fail silently
    }
  }
}

// Scoped family provider to manage the active feed
final feedNotifierProvider = NotifierProvider.family<FeedNotifier, FeedState, String>(
  FeedNotifier.new,
);

class FeedScreen extends ConsumerStatefulWidget {
  final String topicName;

  const FeedScreen({
    super.key,
    required this.topicName,
  });

  @override
  ConsumerState<FeedScreen> createState() => _FeedScreenState();
}

class _FeedScreenState extends ConsumerState<FeedScreen> {
  late final PageController _pageController;
  int _currentIndex = 0;

  @override
  void initState() {
    super.initState();
    _pageController = PageController();
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _onPageChanged(int index, FeedState feedState) {
    final displayCardsCount = feedState.cards.length > 5 ? 5 : feedState.cards.length;

    // 1. Mark the previous card as read/consumed
    if (index > _currentIndex && _currentIndex < displayCardsCount) {
      final prevCard = feedState.cards[_currentIndex];
      ref.read(feedNotifierProvider(widget.topicName).notifier).consumeCard(prevCard.id);
    }

    setState(() {
      _currentIndex = index;
    });

    // 2. Pre-fetch in background if we are close to the end of the loaded cache,
    // but the session progress is managed separately by the quiz.
    if (index >= feedState.cards.length - 2) {
      ref.read(feedNotifierProvider(widget.topicName).notifier).prefetchMoreCards();
    }
  }

  @override
  Widget build(BuildContext context) {
    final feedState = ref.watch(feedNotifierProvider(widget.topicName));
    final textTheme = Theme.of(context).textTheme;

    // Restrict this learning session to a maximum of 5 cards + 1 quiz card
    final displayCardsCount = feedState.cards.length > 5 ? 5 : feedState.cards.length;
    final totalSlideCount = displayCardsCount > 0 ? displayCardsCount + 1 : 0;

    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: AppTheme.textPrimary),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Text(
          widget.topicName,
          style: textTheme.titleLarge?.copyWith(
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        centerTitle: true,
      ),
      body: SafeArea(
        child: Column(
          children: [
            // Minimalist horizontal learning progress indicator matching topic accent color
            if (!feedState.isLoading && feedState.errorMessage == null && feedState.cards.isNotEmpty)
              LinearProgressIndicator(
                value: ((_currentIndex + 1) / totalSlideCount).clamp(0.0, 1.0),
                backgroundColor: Colors.white.withValues(alpha: 0.08),
                valueColor: AlwaysStoppedAnimation<Color>(
                  AppTheme.getAccentForTopic(widget.topicName),
                ),
                minHeight: 3,
              ),
            Expanded(
              child: feedState.isLoading
                  ? const Center(
                      child: CircularProgressIndicator(
                        valueColor: AlwaysStoppedAnimation<Color>(AppTheme.primary),
                      ),
                    )
                  : feedState.errorMessage != null
                      ? Center(
                          child: Padding(
                            padding: const EdgeInsets.all(24.0),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const Icon(Icons.error_outline, color: Colors.redAccent, size: 40),
                                const SizedBox(height: 16),
                                Text(
                                  feedState.errorMessage!,
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(color: Colors.redAccent),
                                ),
                                const SizedBox(height: 24),
                                ElevatedButton(
                                  onPressed: () => ref
                                      .read(feedNotifierProvider(widget.topicName).notifier)
                                      .loadInitialCards(),
                                  child: const Text('Try Again'),
                                ),
                              ],
                            ),
                          ),
                        )
                      : feedState.cards.isEmpty
                          ? Center(
                              child: Text(
                                'No unconsumed insights. Check back later!',
                                style: textTheme.bodyMedium,
                              ),
                            )
                          : PageView.builder(
                              controller: _pageController,
                              scrollDirection: Axis.vertical,
                              physics: const ClampingScrollPhysics(),
                              itemCount: totalSlideCount,
                              onPageChanged: (idx) => _onPageChanged(idx, feedState),
                              itemBuilder: (context, index) {
                                if (index == displayCardsCount) {
                                  // Final card: Quiz invitation
                                  return _buildQuizInvitationCard(
                                    context,
                                    feedState.cards.take(displayCardsCount).toList(),
                                    textTheme,
                                  );
                                }

                                final card = feedState.cards[index];
                                
                                // Premium hardware-accelerated card transition
                                return AnimatedBuilder(
                                  animation: _pageController,
                                  builder: (context, child) {
                                    double value = 1.0;
                                    if (_pageController.position.haveDimensions) {
                                      value = (_pageController.page ?? 0) - index;
                                      // Scale down swiping out cards (from 1.0 to 0.88) and fade slightly
                                      value = (1 - (value.abs() * 0.12)).clamp(0.0, 1.0);
                                    } else {
                                      // First frame logic before controller dimensions initialize
                                      value = (index == 0) ? 1.0 : 0.88;
                                    }
                                    
                                    return Opacity(
                                      opacity: value.clamp(0.4, 1.0),
                                      child: Transform.scale(
                                        scale: value,
                                        child: child,
                                      ),
                                    );
                                  },
                                  child: LearningCard(
                                    card: card,
                                    topicName: widget.topicName,
                                  ),
                                );
                              },
                            ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildQuizInvitationCard(
    BuildContext context,
    List<LearningCardModel> cards,
    TextTheme textTheme,
  ) {
    final topicColor = AppTheme.getAccentForTopic(widget.topicName);
    return Center(
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 30),
        decoration: BoxDecoration(
          gradient: AppTheme.getGradientForTopic(widget.topicName),
          borderRadius: BorderRadius.circular(28),
          border: Border.all(
            color: Colors.white.withValues(alpha: 0.06),
            width: 1.5,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.4),
              blurRadius: 20,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(28),
          child: Stack(
            children: [
              // Subtle background decor: top-right purple glow
              Positioned(
                top: -60,
                right: -60,
                child: Container(
                  width: 180,
                  height: 180,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: topicColor.withValues(alpha: 0.12),
                  ),
                ),
              ),

              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 28.0, vertical: 36.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Topic Tag
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.05),
                            borderRadius: BorderRadius.circular(30),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.08),
                              width: 1,
                            ),
                          ),
                          child: Text(
                            widget.topicName.toUpperCase(),
                            style: textTheme.labelLarge?.copyWith(
                              fontSize: 10,
                              color: AppTheme.textSecondary,
                              letterSpacing: 1.2,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const Spacer(),

                    // Icon/Logo
                    Center(
                      child: Container(
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: topicColor.withValues(alpha: 0.08),
                          border: Border.all(color: topicColor.withValues(alpha: 0.2), width: 1.5),
                        ),
                        child: Icon(
                          Icons.psychology_rounded,
                          color: topicColor,
                          size: 48,
                        ),
                      ),
                    ),
                    const SizedBox(height: 28),

                    // Title
                    Text(
                      'Brain Spark Quiz',
                      textAlign: TextAlign.center,
                      style: textTheme.displayMedium?.copyWith(
                        fontSize: 26,
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.5,
                      ),
                    ),
                    const SizedBox(height: 12),

                    // Body description
                    Text(
                      'Ready to test your memory? Verify what you retained from the 5 micro-insights you just read in this session.',
                      textAlign: TextAlign.center,
                      style: textTheme.bodyLarge?.copyWith(
                        fontSize: 15,
                        color: AppTheme.textSecondary,
                        height: 1.5,
                      ),
                    ),
                    const Spacer(),

                    // Action Button
                    ElevatedButton.icon(
                      onPressed: () {
                        Navigator.of(context).pushReplacement(
                          MaterialPageRoute(
                            builder: (context) => QuizScreen(
                              topicName: widget.topicName,
                              cards: cards,
                            ),
                          ),
                        );
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.white,
                        foregroundColor: Colors.black,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      icon: const Icon(Icons.play_arrow_rounded, color: Colors.black),
                      label: Text(
                        'Start Interactive Quiz',
                        style: textTheme.labelLarge?.copyWith(
                          fontSize: 15,
                          color: Colors.black,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
