import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/theme.dart';
import '../../../core/services/gemini_service.dart';
import '../../shared/data/local_repository.dart';

class QuizScreen extends ConsumerStatefulWidget {
  final String topicName;
  final List<LearningCardModel> cards;

  const QuizScreen({
    super.key,
    required this.topicName,
    required this.cards,
  });

  @override
  ConsumerState<QuizScreen> createState() => _QuizScreenState();
}

class _QuizScreenState extends ConsumerState<QuizScreen> {
  bool _isLoading = true;
  String? _errorMessage;
  List<QuizQuestionModel> _questions = [];
  int _currentQuestionIndex = 0;
  int? _selectedOptionIndex;
  int _score = 0;
  bool _isAnswered = false;
  bool _isFinished = false;

  @override
  void initState() {
    super.initState();
    _loadQuiz();
  }

  Future<void> _loadQuiz() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final gemini = ref.read(geminiServiceProvider);
      final questions = await gemini.generateQuizForCards(widget.topicName, widget.cards);
      if (mounted) {
        setState(() {
          _questions = questions;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _errorMessage = 'Failed to load quiz questions: $e';
        });
      }
    }
  }

  void _handleOptionSelected(int index) {
    if (_isAnswered) return;

    setState(() {
      _selectedOptionIndex = index;
      _isAnswered = true;
      if (index == _questions[_currentQuestionIndex].correctOptionIndex) {
        _score++;
      }
    });
  }

  void _handleNext() {
    if (_currentQuestionIndex < _questions.length - 1) {
      setState(() {
        _currentQuestionIndex++;
        _selectedOptionIndex = null;
        _isAnswered = false;
      });
    } else {
      setState(() {
        _isFinished = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final topicColor = AppTheme.getAccentForTopic(widget.topicName);

    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.close, color: AppTheme.textPrimary),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Text(
          'Brain Spark Quiz',
          style: textTheme.titleLarge?.copyWith(
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        centerTitle: true,
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 16.0),
          child: _buildBody(textTheme, topicColor),
        ),
      ),
    );
  }

  Widget _buildBody(TextTheme textTheme, Color topicColor) {
    if (_isLoading) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const CircularProgressIndicator(
              valueColor: AlwaysStoppedAnimation<Color>(AppTheme.primary),
            ),
            const SizedBox(height: 24),
            Text(
              'Generating custom questions...',
              style: textTheme.bodyMedium?.copyWith(color: AppTheme.textSecondary),
            ),
            const SizedBox(height: 6),
            Text(
              'Synthesizing key insights with AI',
              style: textTheme.labelLarge?.copyWith(color: AppTheme.textMuted, fontSize: 12),
            ),
          ],
        ),
      );
    }

    if (_errorMessage != null) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.warning_amber_rounded, color: Colors.amber, size: 48),
            const SizedBox(height: 16),
            Text(
              _errorMessage!,
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.redAccent),
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: _loadQuiz,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.primary,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              child: const Text('Retry'),
            ),
          ],
        ),
      );
    }

    if (_questions.isEmpty) {
      return Center(
        child: Text(
          'No quiz questions available for this topic.',
          style: textTheme.bodyMedium,
        ),
      );
    }

    if (_isFinished) {
      return _buildResultsScreen(textTheme, topicColor);
    }

    final question = _questions[_currentQuestionIndex];
    final progress = (_currentQuestionIndex + 1) / _questions.length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Progress bar with indicator text
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'QUESTION ${_currentQuestionIndex + 1} OF ${_questions.length}',
              style: textTheme.labelLarge?.copyWith(
                color: AppTheme.textSecondary,
                fontSize: 11,
                letterSpacing: 1.5,
              ),
            ),
            Text(
              'Score: $_score/${_questions.length}',
              style: textTheme.labelLarge?.copyWith(
                color: topicColor,
                fontSize: 11,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: LinearProgressIndicator(
            value: progress,
            backgroundColor: Colors.white.withValues(alpha: 0.08),
            valueColor: AlwaysStoppedAnimation<Color>(topicColor),
            minHeight: 4,
          ),
        ),
        const SizedBox(height: 32),

        // Question display in a beautiful glassmorphic container
        Expanded(
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    gradient: AppTheme.getGradientForTopic(widget.topicName),
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.08),
                      width: 1.5,
                    ),
                  ),
                  child: Text(
                    question.question,
                    style: textTheme.displayMedium?.copyWith(
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      height: 1.4,
                    ),
                  ),
                ),
                const SizedBox(height: 24),

                // Interactive Choice Buttons
                ...List.generate(question.options.length, (index) {
                  final option = question.options[index];
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 12.0),
                    child: _buildOptionButton(index, option, question, topicColor, textTheme),
                  );
                }),

                // Interactive explanation box after answering
                if (_isAnswered) ...[
                  const SizedBox(height: 16),
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 300),
                    padding: const EdgeInsets.all(18),
                    decoration: AppTheme.glassDecoration(
                      opacity: 0.04,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'EXPLANATION',
                          style: textTheme.labelLarge?.copyWith(
                            color: topicColor,
                            fontSize: 10,
                            letterSpacing: 1.5,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          question.explanation,
                          style: textTheme.bodyMedium?.copyWith(
                            color: AppTheme.textPrimary,
                            height: 1.4,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),

        const SizedBox(height: 16),

        // Action Button: Next / Results
        if (_isAnswered)
          ElevatedButton(
            onPressed: _handleNext,
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.white,
              foregroundColor: Colors.black,
              padding: const EdgeInsets.symmetric(vertical: 16),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ),
            child: Text(
              _currentQuestionIndex == _questions.length - 1 ? 'Show Results' : 'Next Question',
              style: textTheme.labelLarge?.copyWith(
                fontSize: 15,
                color: Colors.black,
                fontWeight: FontWeight.bold,
              ),
            ),
          )
        else
          Container(
            height: 52,
            alignment: Alignment.center,
            child: Text(
              'Select an option above to check your answer',
              style: textTheme.bodyMedium?.copyWith(
                color: AppTheme.textMuted,
                fontSize: 13,
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildOptionButton(
    int index,
    String optionText,
    QuizQuestionModel question,
    Color topicColor,
    TextTheme textTheme,
  ) {
    final isCorrectOption = index == question.correctOptionIndex;
    final isSelectedOption = index == _selectedOptionIndex;

    Color borderCol = Colors.white.withValues(alpha: 0.08);
    Color bgCol = Colors.white.withValues(alpha: 0.02);
    Color textCol = AppTheme.textPrimary;
    Widget? trailingIcon;

    if (_isAnswered) {
      if (isCorrectOption) {
        // Correct option is always green
        borderCol = const Color(0xFF10B981).withValues(alpha: 0.6); // Emerald-500
        bgCol = const Color(0xFF10B981).withValues(alpha: 0.06);
        trailingIcon = const Icon(Icons.check_circle_rounded, color: Color(0xFF34D399), size: 20);
      } else if (isSelectedOption) {
        // Selected incorrect option turns red
        borderCol = const Color(0xFFEF4444).withValues(alpha: 0.6); // Red-500
        bgCol = const Color(0xFFEF4444).withValues(alpha: 0.06);
        trailingIcon = const Icon(Icons.cancel_rounded, color: Color(0xFFF87171), size: 20);
      } else {
        // Muted options
        bgCol = Colors.white.withValues(alpha: 0.005);
        textCol = AppTheme.textMuted;
      }
    } else {
      // Hover/Regular state highlights
      if (isSelectedOption) {
        borderCol = topicColor;
        bgCol = topicColor.withValues(alpha: 0.08);
      }
    }

    return OutlinedButton(
      onPressed: () => _handleOptionSelected(index),
      style: OutlinedButton.styleFrom(
        backgroundColor: bgCol,
        side: BorderSide(color: borderCol, width: 1.5),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        alignment: Alignment.centerLeft,
      ),
      child: Row(
        children: [
          // Letter bubble (A, B, C, D)
          Container(
            width: 28,
            height: 28,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: _isAnswered 
                ? (isCorrectOption 
                    ? const Color(0xFF10B981).withValues(alpha: 0.2)
                    : isSelectedOption 
                        ? const Color(0xFFEF4444).withValues(alpha: 0.2)
                        : Colors.white.withValues(alpha: 0.05))
                : (isSelectedOption 
                    ? topicColor.withValues(alpha: 0.2) 
                    : Colors.white.withValues(alpha: 0.05)),
            ),
            child: Text(
              String.fromCharCode(65 + index), // A, B, C, D
              style: TextStyle(
                color: _isAnswered
                  ? (isCorrectOption
                      ? const Color(0xFF34D399)
                      : isSelectedOption
                          ? const Color(0xFFF87171)
                          : AppTheme.textSecondary)
                  : (isSelectedOption ? topicColor : AppTheme.textSecondary),
                fontSize: 13,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Text(
              optionText,
              style: textTheme.bodyLarge?.copyWith(
                color: textCol,
                fontSize: 14,
                fontWeight: isSelectedOption ? FontWeight.w600 : FontWeight.normal,
              ),
            ),
          ),
          ?trailingIcon,
        ],
      ),
    );
  }

  Widget _buildResultsScreen(TextTheme textTheme, Color topicColor) {
    final percentage = _score / _questions.length;
    String gradeTitle = 'Cognitive Elite';
    String gradeSub = 'Brilliant! You retained 100% of the concepts.';
    IconData gradeIcon = Icons.stars_rounded;

    if (percentage < 0.4) {
      gradeTitle = 'Novice Explorer';
      gradeSub = 'Take another look! Repetition wires neural pathways.';
      gradeIcon = Icons.psychology_alt_rounded;
    } else if (percentage < 0.8) {
      gradeTitle = 'Advanced Learner';
      gradeSub = 'Great progress! Almost a perfect grasp.';
      gradeIcon = Icons.workspace_premium_rounded;
    }

    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Spacer(),
        Center(
          child: Container(
            width: 96,
            height: 96,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: topicColor.withValues(alpha: 0.08),
              border: Border.all(color: topicColor.withValues(alpha: 0.2), width: 2),
            ),
            child: Icon(
              gradeIcon,
              color: topicColor,
              size: 48,
            ),
          ),
        ),
        const SizedBox(height: 32),
        Text(
          gradeTitle,
          textAlign: TextAlign.center,
          style: textTheme.displayLarge?.copyWith(
            fontSize: 26,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 12),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16.0),
          child: Text(
            gradeSub,
            textAlign: TextAlign.center,
            style: textTheme.bodyMedium?.copyWith(
              color: AppTheme.textSecondary,
              fontSize: 14,
            ),
          ),
        ),
        const SizedBox(height: 48),

        // Visual Score Circle representation
        Center(
          child: Stack(
            alignment: Alignment.center,
            children: [
              SizedBox(
                width: 140,
                height: 140,
                child: CircularProgressIndicator(
                  value: percentage,
                  strokeWidth: 10,
                  backgroundColor: Colors.white.withValues(alpha: 0.06),
                  valueColor: AlwaysStoppedAnimation<Color>(topicColor),
                ),
              ),
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '$_score / ${_questions.length}',
                    style: textTheme.displayLarge?.copyWith(
                      fontSize: 36,
                      fontWeight: FontWeight.w900,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'CORRECT',
                    style: textTheme.labelLarge?.copyWith(
                      fontSize: 9,
                      color: AppTheme.textMuted,
                      letterSpacing: 1.5,
                    ),
                  ),
                ],
              )
            ],
          ),
        ),

        const Spacer(),

        // Action Buttons
        ElevatedButton(
          onPressed: () => Navigator.of(context).pop(),
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.white,
            foregroundColor: Colors.black,
            padding: const EdgeInsets.symmetric(vertical: 16),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
          ),
          child: Text(
            'Complete Session',
            style: textTheme.labelLarge?.copyWith(
              fontSize: 15,
              color: Colors.black,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        const SizedBox(height: 12),
        TextButton(
          onPressed: () {
            setState(() {
              _currentQuestionIndex = 0;
              _selectedOptionIndex = null;
              _isAnswered = false;
              _isFinished = false;
              _score = 0;
            });
          },
          style: TextButton.styleFrom(
            foregroundColor: AppTheme.textSecondary,
          ),
          child: const Text('Try Quiz Again'),
        ),
        const SizedBox(height: 16),
      ],
    );
  }
}
