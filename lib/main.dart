import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

void main() {
  runApp(const TriviaApp());
}

class TriviaApp extends StatelessWidget {
  const TriviaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Trivia Showdown',
      theme: ThemeData(colorSchemeSeed: Colors.indigo, useMaterial3: true),
      home: const TriviaScreen(),
    );
  }
}

class Question {
  final String questionText;
  final String correctAnswer;
  final List<String> options;

  Question({
    required this.questionText,
    required this.correctAnswer,
    required this.options,
  });

  static String decodeText(String text) {
    return text
        .replaceAll('&quot;', '"')
        .replaceAll('&#039;', "'")
        .replaceAll('&#39;', "'")
        .replaceAll('&apos;', "'")
        .replaceAll('&lt;', '<')
        .replaceAll('&gt;', '>')
        .replaceAll('&amp;', '&');
  }

  factory Question.fromJson(Map<String, dynamic> json) {
    final correct = decodeText(json['correct_answer'] as String);

    final options = [
      correct,
      ...(json['incorrect_answers'] as List).map(
        (answer) => decodeText(answer as String),
      ),
    ]..shuffle();

    return Question(
      questionText: decodeText(json['question'] as String),
      correctAnswer: correct,
      options: options,
    );
  }
}

class TriviaScreen extends StatefulWidget {
  const TriviaScreen({super.key});

  @override
  State<TriviaScreen> createState() => _TriviaScreenState();
}

class _TriviaScreenState extends State<TriviaScreen> {
  List<Question> questions = [];
  int currentIndex = 0;
  int score = 0;

  bool isLoading = true;
  bool isFinished = false;
  bool isSyncing = false;
  bool isSynced = false;

  String? errorMessage;
  String? selectedAnswer;

  @override
  void initState() {
    super.initState();
    fetchQuestions();
  }

  Future<void> fetchQuestions() async {
    setState(() {
      isLoading = true;
      errorMessage = null;
      questions = [];
      currentIndex = 0;
      score = 0;
      selectedAnswer = null;
      isFinished = false;
      isSyncing = false;
      isSynced = false;
    });

    try {
      final url = Uri.parse(
        'https://opentdb.com/api.php?amount=5'
        '&category=9&difficulty=easy&type=multiple',
      );

      final response = await http.get(url).timeout(const Duration(seconds: 15));

      debugPrint('HTTP Status: ${response.statusCode}');

      if (response.statusCode != 200) {
        throw Exception('HTTP error: ${response.statusCode}');
      }

      final data = jsonDecode(response.body) as Map<String, dynamic>;

      debugPrint('API Response Code: ${data['response_code']}');

      if (data['response_code'] != 0) {
        throw Exception('Trivia API error: ${data['response_code']}');
      }

      final results = data['results'] as List<dynamic>;

      if (results.length != 5) {
        throw Exception('Expected exactly five questions.');
      }

      final loadedQuestions = results.map((item) {
        return Question.fromJson(item as Map<String, dynamic>);
      }).toList();

      if (!mounted) return;

      setState(() {
        questions = loadedQuestions;
        isLoading = false;
      });

      debugPrint('Loaded ${questions.length} questions.');
    } catch (error) {
      if (!mounted) return;

      setState(() {
        errorMessage = 'Unable to load questions.\n$error';
        isLoading = false;
      });
    }
  }

  void selectAnswer(String answer) {
    if (selectedAnswer != null || isFinished) return;

    setState(() {
      selectedAnswer = answer;

      if (answer == questions[currentIndex].correctAnswer) {
        score++;
      }
    });
  }

  void nextQuestion() {
    if (selectedAnswer == null || isFinished) return;

    setState(() {
      if (currentIndex < questions.length - 1) {
        currentIndex++;
        selectedAnswer = null;
      } else {
        isFinished = true;
      }
    });
  }

  Future<void> syncScore() async {
    if (isSyncing || isSynced || !isFinished) return;

    setState(() {
      isSyncing = true;
    });

    final payload = {
      'score': score,
      'total_questions': questions.length,
      'timestamp': DateTime.now().toUtc().toIso8601String(),
      'mode': 'simulation',
    };

    debugPrint('Simulated payload: ${jsonEncode(payload)}');

    await Future.delayed(const Duration(seconds: 2));

    if (!mounted) return;

    setState(() {
      isSyncing = false;
      isSynced = true;
    });

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Simulation successful! No backend request was sent.'),
      ),
    );
  }

  Color optionColor(String option) {
    if (selectedAnswer == null) {
      return Theme.of(context).colorScheme.surfaceContainerHighest;
    }

    if (option == questions[currentIndex].correctAnswer) {
      return Colors.green.shade600;
    }

    if (option == selectedAnswer) {
      return Colors.red.shade600;
    }

    return Theme.of(context).colorScheme.surfaceContainerHighest;
  }

  Widget buildQuestion() {
    final question = questions[currentIndex];

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Question ${currentIndex + 1}/${questions.length}',
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Text('Score: $score', style: const TextStyle(fontSize: 18)),
            ],
          ),
          const SizedBox(height: 16),
          LinearProgressIndicator(value: (currentIndex + 1) / questions.length),
          const SizedBox(height: 32),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Text(
                question.questionText,
                style: const TextStyle(
                  fontSize: 23,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
          const SizedBox(height: 24),
          ...question.options.map((option) {
            final highlighted =
                selectedAnswer != null &&
                (option == question.correctAnswer || option == selectedAnswer);

            return Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Material(
                color: optionColor(option),
                borderRadius: BorderRadius.circular(12),
                child: InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: selectedAnswer == null
                      ? () => selectAnswer(option)
                      : null,
                  child: Padding(
                    padding: const EdgeInsets.all(18),
                    child: Text(
                      option,
                      style: TextStyle(
                        fontSize: 17,
                        color: highlighted ? Colors.white : null,
                      ),
                    ),
                  ),
                ),
              ),
            );
          }),
          if (selectedAnswer != null) ...[
            const SizedBox(height: 12),
            Text(
              selectedAnswer == question.correctAnswer
                  ? 'Correct! Well done.'
                  : 'Incorrect! The correct answer is '
                        '${question.correctAnswer}.',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: selectedAnswer == question.correctAnswer
                    ? Colors.green
                    : Colors.red,
              ),
            ),
            const SizedBox(height: 20),
            FilledButton(
              onPressed: nextQuestion,
              child: Text(
                currentIndex == questions.length - 1
                    ? 'View Final Score'
                    : 'Next Question',
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget buildResult() {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.emoji_events, size: 100, color: Colors.amber),
            const SizedBox(height: 20),
            const Text(
              'Round Complete!',
              style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 20),
            Text(
              '$score / ${questions.length}',
              style: const TextStyle(fontSize: 56, fontWeight: FontWeight.bold),
            ),
            Text(
              'Accuracy: '
              '${(score / questions.length * 100).round()}%',
              style: const TextStyle(fontSize: 20),
            ),
            const SizedBox(height: 30),
            FilledButton.icon(
              onPressed: isSyncing || isSynced ? null : syncScore,
              icon: const Icon(Icons.cloud_upload),
              label: Text(
                isSyncing
                    ? 'Simulating submission...'
                    : isSynced
                    ? 'Simulation Complete'
                    : 'Sync Score to Leaderboard (Simulation)',
              ),
            ),
            if (isSyncing)
              const Padding(
                padding: EdgeInsets.all(16),
                child: CircularProgressIndicator(),
              ),
            if (isSynced)
              const Padding(
                padding: EdgeInsets.all(12),
                child: Text(
                  'Score submission simulated successfully.\n'
                  'No data was stored on a remote server.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.green),
                ),
              ),
            const SizedBox(height: 16),
            OutlinedButton.icon(
              onPressed: isSyncing ? null : fetchQuestions,
              icon: const Icon(Icons.refresh),
              label: const Text('Play Again'),
            ),
          ],
        ),
      ),
    );
  }

  Widget buildError() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.wifi_off, size: 72, color: Colors.red),
            const SizedBox(height: 20),
            Text(
              errorMessage!,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 17),
            ),
            const SizedBox(height: 20),
            FilledButton.icon(
              onPressed: fetchQuestions,
              icon: const Icon(Icons.refresh),
              label: const Text('Retry'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Trivia Showdown'),
        centerTitle: true,
        backgroundColor: Colors.indigo,
        foregroundColor: Colors.white,
      ),
      body: SafeArea(
        child: isLoading
            ? const Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    CircularProgressIndicator(),
                    SizedBox(height: 16),
                    Text('Fetching live trivia questions...'),
                  ],
                ),
              )
            : errorMessage != null
            ? buildError()
            : isFinished
            ? buildResult()
            : buildQuestion(),
      ),
    );
  }
}
