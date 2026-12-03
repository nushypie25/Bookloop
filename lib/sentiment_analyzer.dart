import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:tflite_flutter/tflite_flutter.dart';

class SentimentAnalyzer {
  late Interpreter _interpreter;

  late List<String> _vocabulary;
  late List<String> _labels;
  late List<double> _idfWeights;

  late Map<String, int> _wordIndex;

  // Model initialization
  static Future<SentimentAnalyzer> create() async {
    final analyzer = SentimentAnalyzer();
    await analyzer._loadModel();
    return analyzer;
  }

  // Load model and required assets
  Future<void> _loadModel() async {
    _interpreter = await Interpreter.fromAsset(
      'assets/ml/sentiment_model.tflite',
    );

    final vocabularyJson =
        await rootBundle.loadString('assets/ml/vocabulary.json');

    final labelsJson =
        await rootBundle.loadString('assets/ml/labels.json');

    final idfJson =
        await rootBundle.loadString('assets/ml/idf_weights.json');

    _vocabulary = List<String>.from(jsonDecode(vocabularyJson));

    _labels = List<String>.from(jsonDecode(labelsJson));

    _idfWeights = List<double>.from(
      (jsonDecode(idfJson) as List).map((e) => (e as num).toDouble()),
    );

    _wordIndex = {
      for (int i = 0; i < _vocabulary.length; i++)
        _vocabulary[i]: i,
    };

    if (_vocabulary.length != 2000 ||
        _idfWeights.length != 2000 ||
        _labels.length != 3) {
      throw Exception('Sentiment model asset dimensions do not match.');
    }
  }

  // Convert review text into TF-IDF vector
  List<double> _convertToVector(String review) {
    final features = List<double>.filled(2000, 0.0);

    String cleanedText = review.toLowerCase();

    cleanedText = cleanedText.replaceAll(
      RegExp(r'[^a-z0-9\s]'),
      '',
    );

    final words = cleanedText.split(RegExp(r'\s+'));

    for (final word in words) {
      if (word.isEmpty) continue;

      int index = _wordIndex[word] ?? 1;

      features[index] += _idfWeights[index];
    }

    return features;
  }

  // Analyze review sentiment
  Map<String, dynamic> analyze(String review) {
    if (review.trim().isEmpty) {
      return {
        'sentiment': 'Neutral',
        'confidence': 0.0,
      };
    }

    final inputVector = _convertToVector(review);

    final input = [inputVector];

    final output = [
      List<double>.filled(3, 0.0),
    ];

    _interpreter.run(input, output);

    final predictions = output[0];

    int predictedIndex = 0;

    for (int i = 1; i < predictions.length; i++) {
      if (predictions[i] > predictions[predictedIndex]) {
        predictedIndex = i;
      }
    }

    return {
      'sentiment': _labels[predictedIndex],
      'confidence': predictions[predictedIndex],
    };
  }

  // Close model
  void dispose() {
    _interpreter.close();
  }
}