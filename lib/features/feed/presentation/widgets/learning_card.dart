import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/services/gemini_service.dart';
import '../../../../core/theme/theme.dart';
import '../../../shared/data/smarter_repository.dart';

class LearningCard extends ConsumerStatefulWidget {
  final LearningCardModel card;
  final String topicName;

  const LearningCard({
    super.key,
    required this.card,
    required this.topicName,
  });

  @override
  ConsumerState<LearningCard> createState() => _LearningCardState();
}

class _LearningCardState extends ConsumerState<LearningCard> {
  bool _isBookmarked = false;

  @override
  void initState() {
    super.initState();
    _checkBookmarkStatus();
  }

  @override
  void didUpdateWidget(covariant LearningCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.card.id != widget.card.id) {
      _checkBookmarkStatus();
    }
  }

  Future<void> _checkBookmarkStatus() async {
    final status = await ref.read(smarterRepositoryProvider).isBookmarked(widget.card.id);
    if (mounted) {
      setState(() {
        _isBookmarked = status;
      });
    }
  }

  Future<void> _toggleBookmark() async {
    setState(() {
      _isBookmarked = !_isBookmarked;
    });
    await ref.read(smarterRepositoryProvider).toggleBookmark(widget.card);
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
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

              // Content Padding
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 28.0, vertical: 36.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Topic Tag & Bookmark Icon Row
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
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
                        
                        // Animated Glassmorphic Bookmark Button
                        GestureDetector(
                          onTap: _toggleBookmark,
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 200),
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: _isBookmarked 
                                ? topicColor.withValues(alpha: 0.15) 
                                : Colors.white.withValues(alpha: 0.04),
                              border: Border.all(
                                color: _isBookmarked 
                                  ? topicColor.withValues(alpha: 0.3) 
                                  : Colors.white.withValues(alpha: 0.08),
                                width: 1,
                              ),
                            ),
                            child: AnimatedSwitcher(
                              duration: const Duration(milliseconds: 200),
                              transitionBuilder: (child, animation) => ScaleTransition(scale: animation, child: child),
                              child: Icon(
                                _isBookmarked ? Icons.bookmark_rounded : Icons.bookmark_border_rounded,
                                key: ValueKey<bool>(_isBookmarked),
                                color: _isBookmarked ? topicColor : AppTheme.textSecondary,
                                size: 18,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 28),

                    // Catchy Subtopic Title
                    Text(
                      widget.card.title,
                      style: textTheme.displayMedium?.copyWith(
                        fontSize: 26,
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.5,
                      ),
                    ),
                    const SizedBox(height: 20),

                    // Main Learning Body
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.only(top: 8.0),
                        child: Text(
                          widget.card.content,
                          style: textTheme.bodyLarge?.copyWith(
                            fontSize: 18,
                            color: AppTheme.textPrimary,
                            height: 1.6,
                          ),
                        ),
                      ),
                    ),

                    const SizedBox(height: 20),

                    // Separator line
                    Container(
                      height: 1,
                      color: Colors.white.withValues(alpha: 0.08),
                    ),
                    const SizedBox(height: 20),

                    // Key Takeaway Block
                    Container(
                      padding: const EdgeInsets.all(18),
                      decoration: AppTheme.glassDecoration(
                        opacity: 0.04,
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Takeaway header in topic accent
                          Text(
                            'TAKEAWAY',
                            style: textTheme.labelLarge?.copyWith(
                              color: topicColor,
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 1.5,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            widget.card.takeaway,
                            style: textTheme.bodyMedium?.copyWith(
                              color: AppTheme.textPrimary,
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              fontStyle: FontStyle.italic,
                              height: 1.4,
                            ),
                          ),
                        ],
                      ),
                    ),
                    
                    const SizedBox(height: 24),

                    // Minimal swipe hint icon
                    const Center(
                      child: Column(
                        children: [
                          Icon(
                            Icons.keyboard_arrow_up,
                            color: AppTheme.textMuted,
                            size: 20,
                          ),
                          Text(
                            'SWIPE UP',
                            style: TextStyle(
                              color: AppTheme.textMuted,
                              fontSize: 8,
                              letterSpacing: 1.5,
                              fontWeight: FontWeight.w600,
                            ),
                          )
                        ],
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
