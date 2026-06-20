import 'dart:convert';
import 'package:google_generative_ai/google_generative_ai.dart';
import '../config/env_config.dart';

class LearningCardModel {
  final String id;
  final String title;
  final String content;
  final String takeaway;
  final String? topic;

  LearningCardModel({
    required this.id,
    required this.title,
    required this.content,
    required this.takeaway,
    this.topic,
  });

  factory LearningCardModel.fromJson(Map<String, dynamic> json) {
    return LearningCardModel(
      id: json['id']?.toString() ?? '',
      title: json['title']?.toString() ?? 'Quick Fact',
      content: json['content']?.toString() ?? '',
      takeaway: json['takeaway']?.toString() ?? '',
      topic: json['topic']?.toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'content': content,
      'takeaway': takeaway,
      'topic': topic,
    };
  }
}

class QuizQuestionModel {
  final String question;
  final List<String> options;
  final int correctOptionIndex;
  final String explanation;

  QuizQuestionModel({
    required this.question,
    required this.options,
    required this.correctOptionIndex,
    required this.explanation,
  });

  factory QuizQuestionModel.fromJson(Map<String, dynamic> json) {
    return QuizQuestionModel(
      question: json['question']?.toString() ?? '',
      options: List<String>.from(json['options'] ?? []),
      correctOptionIndex: json['correctOptionIndex'] is int ? json['correctOptionIndex'] : 0,
      explanation: json['explanation']?.toString() ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'question': question,
      'options': options,
      'correctOptionIndex': correctOptionIndex,
      'explanation': explanation,
    };
  }
}

class GeminiService {
  GenerativeModel? _model;

  GeminiService() {
    if (EnvConfig.isGeminiConfigured) {
      _model = GenerativeModel(
        model: 'gemini-1.5-flash',
        apiKey: EnvConfig.geminiApiKey,
      );
    }
  }

  /// Generates a list of micro-insights cards for a given topic.
  Future<List<LearningCardModel>> generateCardsForTopic(String topic) async {
    if (_model == null) {
      print('Gemini API is not configured or key is empty. Using offline fallback.');
      return _generateFallbackCards(topic);
    }

    final prompt = '''
You are an elite research educator and polymath specializing in high-density, advanced micro-learning.
Break down the topic "$topic" into 5 mind-blowing, highly specific, and counter-intuitive micro-insights.

Guidelines for content quality:
- AVOID generic, basic, or introductory facts (e.g., do not just define what the topic is).
- Focus on "lightbulb moments": surprising scientific papers, specific experiments, non-obvious mechanisms, advanced theories, or statistical anomalies.
- Use precise scientific/technical terminology (e.g., name specific brain regions, molecules, historical figures, or mathematical constants) but keep the explanation simple enough to absorb in 2 sentences.
- Make each card feel like a hidden gem of knowledge that immediately makes the reader feel significantly smarter.

Return your output ONLY as a JSON array of objects. Do not include markdown code block syntax (like ```json).
Each object MUST have the following structure:
{
  "id": "unique_string_id_for_this_card",
  "title": "catchy title of 2-4 words summarizing the card",
  "content": "the core mind-blowing insight (1-2 sentences, max 40 words)",
  "takeaway": "a punchy, memorable key takeaway sentence (max 15 words)"
}
''';

    try {
      final response = await _model!.generateContent([Content.text(prompt)]);
      final text = response.text;
      if (text == null || text.trim().isEmpty) {
        throw Exception('Gemini returned an empty response.');
      }

      // Parse JSON from response
      final parsedList = _extractAndParseJson(text);
      if (parsedList.isEmpty) {
        throw Exception('Failed to extract JSON array from Gemini response.');
      }

      return parsedList.map((e) {
        final card = LearningCardModel.fromJson(e);
        return LearningCardModel(
          id: card.id,
          title: card.title,
          content: card.content,
          takeaway: card.takeaway,
          topic: topic,
        );
      }).toList();
    } catch (e) {
      print('Error calling Gemini: $e. Falling back to simulated cards.');
      return _generateFallbackCards(topic);
    }
  }

  List<dynamic> _extractAndParseJson(String text) {
    try {
      // Find JSON block if Gemini wrapped it in markdown
      String cleanText = text.trim();
      if (cleanText.startsWith('```')) {
        final lines = cleanText.split('\n');
        if (lines.first.startsWith('```')) {
          lines.removeAt(0);
        }
        if (lines.isNotEmpty && lines.last.startsWith('```')) {
          lines.removeLast();
        }
        cleanText = lines.join('\n').trim();
      }

      final dynamic decoded = jsonDecode(cleanText);
      if (decoded is List) {
        return decoded;
      }
      return [];
    } catch (e) {
      print('JSON parsing error: $e. Content was: $text');
      return [];
    }
  }

  List<LearningCardModel> _generateFallbackCards(String topic) {
    final raw = _generateFallbackCardsRaw(topic);
    return raw.map((c) => LearningCardModel(
      id: c.id,
      title: c.title,
      content: c.content,
      takeaway: c.takeaway,
      topic: topic.trim(),
    )).toList();
  }

  /// Offline fallback cards generator containing high-density, fascinating academic insights.
  List<LearningCardModel> _generateFallbackCardsRaw(String topic) {
    final cleanTopic = topic.trim();
    final lowercaseTopic = cleanTopic.toLowerCase();
    
    // Curated high-quality fallbacks for default topics
    if (lowercaseTopic == 'nutrition') {
      return [
        LearningCardModel(
          id: 'nut_adv_1',
          title: 'Sulforaphane Activation',
          content: 'Broccoli lacks active sulforaphane. It only forms when cell walls break and mix the enzyme myrosinase with glucoraphanin—a reaction destroyed by heat unless you chop and wait 40 minutes before cooking.',
          takeaway: 'Chop cruciferous vegetables 40 minutes before cooking to lock in anticancer compounds.',
        ),
        LearningCardModel(
          id: 'nut_adv_2',
          title: 'Adenosine & Caffeine',
          content: 'Caffeine doesn\'t create energy; it structurally mimics adenosine, plugging into receptors to block fatigue signals. When caffeine metabolizes, a backlog of accumulated adenosine floods the brain, triggering a crash.',
          takeaway: 'Delay your first coffee 90 minutes post-wake to allow natural adenosine clearance.',
        ),
        LearningCardModel(
          id: 'nut_adv_3',
          title: 'L-Theanine Synergy',
          content: 'Green tea contains L-theanine, an amino acid that crosses the blood-brain barrier to increase alpha brain waves and GABA. Combined with caffeine, it neutralizes jitteriness while boosting focus.',
          takeaway: 'Pair caffeine with L-theanine for sustained calm focus without the jitters.',
        ),
        LearningCardModel(
          id: 'nut_adv_4',
          title: 'Fructose Liver Pathway',
          content: 'Unlike glucose, which is metabolized by all body cells, fructose is processed exclusively by the liver. Excessive refined fructose mimics ethanol metabolism, inducing fatty liver disease without alcohol.',
          takeaway: 'Limit isolated liquid fructose to protect hepatic mitochondrial health.',
        ),
        LearningCardModel(
          id: 'nut_adv_5',
          title: 'Magnesium L-Threonate',
          content: 'Standard magnesium supplements (oxide, citrate) struggle to cross the blood-brain barrier. Magnesium L-threonate is chelated specifically to penetrate the central nervous system, enhancing synapse density.',
          takeaway: 'Choose Magnesium L-Threonate for targeted cognitive and memory enhancement.',
        ),
      ];
    }

    if (lowercaseTopic == 'space science') {
      return [
        LearningCardModel(
          id: 'space_adv_1',
          title: 'Vacuum Cold Welding',
          content: 'In the vacuum of space, clean, flat metal surfaces touching each other will fuse permanently without heat. Without atmospheric oxygen to form protective oxide layers, the atoms cannot tell the pieces apart.',
          takeaway: 'In a vacuum, bare metals fuse instantly upon contact.',
        ),
        LearningCardModel(
          id: 'space_adv_2',
          title: 'The Boötes Supervoid',
          content: 'Spanning 330 million light-years, the Boötes Void is a massive empty patch of space. While a region of this size should contain 10,000 galaxies, astronomers have found only about 60 scattered inside it.',
          takeaway: 'The Boötes Void is a cosmic mystery, representing 0.27% of the observable universe.',
        ),
        LearningCardModel(
          id: 'space_adv_3',
          title: 'Time Dilation Horizon',
          content: 'As an object falls toward a black hole\'s event horizon, its clock slows to a halt relative to an outside observer. From your perspective, you fall in; to the observer, you freeze and fade forever.',
          takeaway: 'Extreme gravity stretches time, rendering motion stationary to onlookers.',
        ),
        LearningCardModel(
          id: 'space_adv_4',
          title: 'Rogue Star Orbitals',
          content: 'Rogue planets do not orbit stars; they drift in absolute darkness through interstellar space. Expelled from young solar systems by gravitational turbulence, millions of these planets wander our galaxy alone.',
          takeaway: 'Milky Way contains billions of lonely, starless worlds drifting in dark voids.',
        ),
        LearningCardModel(
          id: 'space_adv_5',
          title: 'Cosmic Iron Stars',
          content: 'In the ultra-deep future (10^1500 years), all matter will decay. Cold fusion via quantum tunneling will slowly turn the cores of dead stars into pure Iron-56, forming cold, dead Iron Stars.',
          takeaway: 'Iron Stars represent the final solid structures in an expanding, cooling universe.',
        ),
      ];
    }

    // Generic programmatic builder for custom topics - designed to sound highly academic and specific
    return [
      LearningCardModel(
        id: '${cleanTopic.toLowerCase().replaceAll(' ', '_')}_adv_1',
        title: 'The Core Mechanism',
        content: 'Analyzing "$cleanTopic" reveals that its primary behavior is dictated by non-linear dynamics, where small changes in initial variables compound into highly complex, macro-level system responses.',
        takeaway: 'Focus on primary feedback loops rather than surface symptoms.',
      ),
      LearningCardModel(
        id: '${cleanTopic.toLowerCase().replaceAll(' ', '_')}_adv_2',
        title: 'Counter-Intuitive Limits',
        content: 'A major paradox in studying "$cleanTopic" is that optimizing isolated nodes often reduces the system\'s overall resilience, introducing hidden bottlenecks and systemic vulnerabilities.',
        takeaway: 'Systemic efficiency requires balancing, not just maximizing individual parts.',
      ),
      LearningCardModel(
        id: '${cleanTopic.toLowerCase().replaceAll(' ', '_')}_adv_3',
        title: 'Underlying Metrics',
        content: 'Empirical studies in "$cleanTopic" show that 80% of observable outcomes are driven by just 20% of latent variables, a statistical pattern known as the Pareto Distribution.',
        takeaway: 'Identify and isolate the critical 20% of variables driving your results.',
      ),
      LearningCardModel(
        id: '${cleanTopic.toLowerCase().replaceAll(' ', '_')}_adv_4',
        title: 'Cognitive Asymmetry',
        content: 'Novices approaching "$cleanTopic" suffer from the Dunning-Kruger effect, overestimating their comprehension until hitting the "valley of despair" where the true complexity of variables is realized.',
        takeaway: 'True expertise begins with recognizing the limits of what you know.',
      ),
      LearningCardModel(
        id: '${cleanTopic.toLowerCase().replaceAll(' ', '_')}_adv_5',
        title: 'The Future Paradigm',
        content: 'Contemporary research is shifting "$cleanTopic" toward decentralized, self-organizing frameworks, replacing old top-down models with adaptive agent-based systems.',
        takeaway: 'Adaptability in fluid ecosystems outperforms rigid, centralized design.',
      ),
    ];
  }

  /// Generates a quiz based on card content using Gemini or fallbacks.
  Future<List<QuizQuestionModel>> generateQuizForCards(String topic, List<LearningCardModel> cards) async {
    if (_model == null) {
      print('Gemini API is not configured. Using offline fallback quiz.');
      return _generateFallbackQuiz(topic, cards);
    }

    final cardsText = cards.map((c) => 'Title: ${c.title}\nContent: ${c.content}\nTakeaway: ${c.takeaway}').join('\n\n---\n\n');

    final prompt = '''
You are an expert cognitive psychologist and educational designer.
Based on the following 5 micro-learning cards for the topic "$topic", generate a highly engaging 3-question multiple-choice quiz (MCQ) to test what the reader retained.

Cards content:
$cardsText

Guidelines:
- Generate EXACTLY 3 questions.
- Each question must have EXACTLY 4 options. Make the incorrect options plausible but clearly incorrect based on the text.
- Set "correctOptionIndex" to the 0-based index of the correct option.
- Provide a brief 1-sentence "explanation" describing why the correct option is right.
- Focus questions on the specific, counter-intuitive mechanisms and terms mentioned in the cards (do not ask generic questions).

Return your output ONLY as a JSON array of objects. Do not include markdown code block syntax (like ```json).
Each object MUST have the following structure:
{
  "question": "Question text here?",
  "options": ["Option A", "Option B", "Option C", "Option D"],
  "correctOptionIndex": 0,
  "explanation": "Brief explanation why this option is correct."
}
''';

    try {
      final response = await _model!.generateContent([Content.text(prompt)]);
      final text = response.text;
      if (text == null || text.trim().isEmpty) {
        throw Exception('Gemini returned an empty response.');
      }

      final parsedList = _extractAndParseJson(text);
      if (parsedList.isEmpty) {
        throw Exception('Failed to parse quiz from response.');
      }

      return parsedList.map((e) => QuizQuestionModel.fromJson(e)).toList();
    } catch (e) {
      print('Error calling Gemini for quiz: $e. Falling back.');
      return _generateFallbackQuiz(topic, cards);
    }
  }

  List<QuizQuestionModel> _generateFallbackQuiz(String topic, List<LearningCardModel> cards) {
    final cleanTopic = topic.toLowerCase().trim();
    if (cleanTopic == 'nutrition') {
      return [
        QuizQuestionModel(
          question: 'How do you activate and lock in anticancer sulforaphane compounds in broccoli?',
          options: [
            'Boil the broccoli immediately at high temperatures.',
            'Chop the broccoli and wait 40 minutes before cooking.',
            'Freeze the broccoli for 2 hours before consumption.',
            'Steam the broccoli with acidic dressings like lemon juice.'
          ],
          correctOptionIndex: 1,
          explanation: 'Chop broccoli and wait 40 minutes to let the enzyme myrosinase mix with glucoraphanin before heat destroys it.'
        ),
        QuizQuestionModel(
          question: 'Why does caffeine cause a subsequent energy crash when it wears off?',
          options: [
            'It depletes the body of natural glucose resources.',
            'It physically blocks adenosine receptors, leading to an accumulated backlog of fatigue signals.',
            'It triggers a rapid decrease in the production of adrenaline.',
            'It forces the kidneys to excrete active sodium and magnesium.'
          ],
          correctOptionIndex: 1,
          explanation: 'Caffeine blocks adenosine receptors. When it metabolizes, the accumulated backlog of adenosine floods the brain, causing a crash.'
        ),
        QuizQuestionModel(
          question: 'Which compound crosses the blood-brain barrier to increase alpha waves and synergize with caffeine?',
          options: [
            'Magnesium Oxide',
            'Sulforaphane',
            'L-Theanine',
            'Liquid Fructose'
          ],
          correctOptionIndex: 2,
          explanation: 'L-theanine crosses the blood-brain barrier to increase GABA and alpha waves, neutralizing caffeinated jitters.'
        ),
      ];
    }

    if (cleanTopic == 'space science') {
      return [
        QuizQuestionModel(
          question: 'What is the cause of "cold welding" between flat metal surfaces in the vacuum of space?',
          options: [
            'Extreme sub-zero temperatures freezing them together.',
            'The lack of atmospheric oxygen preventing protective oxide layers from forming.',
            'Magnetic field loops created by solar wind friction.',
            'Electrostatic charge accumulation on bare copper hulls.'
          ],
          correctOptionIndex: 1,
          explanation: 'Without oxygen, metals cannot form protective oxide layers, so contact atoms fuse instantly as if they were one block.'
        ),
        QuizQuestionModel(
          question: 'What is the primary mystery surrounding the Boötes Supervoid?',
          options: [
            'It is expanding at twice the speed of light.',
            'It is completely devoid of dark matter but full of heavy elements.',
            'It contains only 60 galaxies when a region of its size should have around 10,000.',
            'It absorbs all ambient cosmic microwave background radiation.'
          ],
          correctOptionIndex: 2,
          explanation: 'The Boötes Void spans 330 million light-years but has only ~60 galaxies, making it a major cosmic anomaly.'
        ),
        QuizQuestionModel(
          question: 'To a stationary outside observer, what happens to an object falling into a black hole\'s event horizon?',
          options: [
            'It turns into pure iron-56 instantaneously.',
            'It accelerates beyond the speed of light and vanishes.',
            'It appears to freeze at the horizon and slowly fade away.',
            'It bounces back due to quantum gravitational pressure.'
          ],
          correctOptionIndex: 2,
          explanation: 'Gravitational time dilation slows the object\'s clock to a halt relative to the observer, making it look frozen.'
        )
      ];
    }

    // Generic programmatically generated quiz questions based on the card titles
    final list = <QuizQuestionModel>[];
    for (int i = 0; i < cards.length && i < 3; i++) {
      final card = cards[i];
      list.add(
        QuizQuestionModel(
          question: 'Based on the card "${card.title}", which of the following is correct about "$topic"?',
          options: [
            card.takeaway,
            'It is driven by linear relationships with no feedback variables.',
            'It can be resolved by ignoring the primary latent indicators.',
            'It requires centralized top-down systems to work properly.'
          ],
          correctOptionIndex: 0,
          explanation: 'As highlighted in the card: ${card.takeaway}'
        ),
      );
    }

    // Ensure we have at least some questions
    if (list.isEmpty) {
      list.add(
        QuizQuestionModel(
          question: 'What is the core principle of studying "$topic"?',
          options: [
            'Focusing on feedback loops and hidden system variables.',
            'Assuming variables are independent and linear.',
            'Avoiding technical terminology and specific formulas.',
            'Relying entirely on top-down centralized governance.'
          ],
          correctOptionIndex: 0,
          explanation: 'Understanding complex systems requires identifying core feedback mechanisms and latent variables.'
        )
      );
    }
    return list;
  }
}
