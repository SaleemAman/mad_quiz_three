// lib/screens/quiz_screen.dart

import 'dart:math';
import 'package:flutter/material.dart';
// Make sure this package name matches your project's name in pubspec.yaml
import 'package:mad_quiz_three/models/flashcard.dart';
import 'package:mad_quiz_three/widgets/flashcard_widget.dart';

class QuizScreen extends StatefulWidget {
  const QuizScreen({super.key});

  @override
  State<QuizScreen> createState() => _QuizScreenState();
}

class _QuizScreenState extends State<QuizScreen> {
  final GlobalKey<AnimatedListState> _listKey = GlobalKey<AnimatedListState>();
  final List<Flashcard> _flashcards = [];
  int _learnedCount = 0;
  bool _isLoading = true;
  bool _isMaxedOut = false;

  final List<Flashcard> _allFlashcards = [
    Flashcard(id: 1, question: "What is the capital of France?", answer: "Paris"),
    Flashcard(id: 2, question: "What element does 'O' represent on the periodic table?", answer: "Oxygen"),
    Flashcard(id: 3, question: "Who wrote 'To Kill a Mockingbird'?", answer: "Harper Lee"),
    Flashcard(id: 4, question: "What is the powerhouse of the cell?", answer: "Mitochondria"),
    Flashcard(id: 5, question: "In what year did the Titanic sink?", answer: "1912"),
    Flashcard(id: 6, question: "What is the largest planet in our solar system?", answer: "Jupiter"),
    Flashcard(id: 7, question: "What is the main ingredient in guacamole?", answer: "Avocado"),
    Flashcard(id: 8, question: "Which framework is this app built with?", answer: "Flutter"),
    Flashcard(id: 9, question: "What is `setState` used for?", answer: "To notify the framework that the internal state of an object has changed."),
    Flashcard(id: 10, question: "What does 'API' stand for?", answer: "Application Programming Interface"),
  ];

  @override
  void initState() {
    super.initState();
    _resetQuiz();
  }

  /// Resets the quiz to a new set of cards
  Future<void> _resetQuiz() async {
    setState(() {
      _isLoading = true;
      _isMaxedOut = false;
    });

    // BUG FIX: The old way was corrupting the list state.
    // This new, simpler way correctly resets the list for animation.
    final int oldListLength = _flashcards.length;
    if (oldListLength > 0) {
      // Remove all items without animation to prevent state corruption.
      _flashcards.clear();
      _listKey.currentState?.setState(() {}); // Force the list to acknowledge it's empty
    }

    // Simulate network delay
    await Future.delayed(const Duration(milliseconds: 500));

    // Get a random new set of 5 cards
    final random = Random();
    _allFlashcards.shuffle(random);
    final newCards = _allFlashcards.take(5).toList();

    // Animate the new cards into the now-empty list
    for (int i = 0; i < newCards.length; i++) {
      _flashcards.insert(i, newCards[i]);
      _listKey.currentState?.insertItem(i, duration: const Duration(milliseconds: 300));
    }

    setState(() {
      _learnedCount = 0;
      _isLoading = false;
    });
  }

  void _removeCard(int index) {
    final removedCard = _flashcards.removeAt(index);
    _listKey.currentState?.removeItem(
      index,
          (context, animation) => _buildRemovedItem(removedCard, animation),
      duration: const Duration(milliseconds: 400),
    );

    setState(() {
      _learnedCount++;
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('"${removedCard.question}" marked as learned!'),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  void _addCard() {
    // Find a card from the master list that is not already in the quiz list
    final remainingCards = _allFlashcards.where((fc) => !_flashcards.any((quizCard) => quizCard.id == fc.id)).toList();

    if (remainingCards.isNotEmpty) {
      final newCard = remainingCards.first;
      final insertIndex = _flashcards.length;

      // 1. Update the data source
      _flashcards.insert(insertIndex, newCard);
      // 2. Tell the AnimatedList to animate the new item
      _listKey.currentState?.insertItem(insertIndex, duration: const Duration(milliseconds: 500));

      // 3. Update the state for the title and button
      setState(() {
        if (_flashcards.length == _allFlashcards.length) {
          _isMaxedOut = true;
        }
      });
    }
  }

  Widget _buildRemovedItem(Flashcard card, Animation<double> animation) {
    return SizeTransition(
      sizeFactor: animation,
      child: Opacity(
        opacity: 0.0,
        child: FlashcardWidget(flashcard: card),
      ),
    );
  }

  String _getAppBarTitle() {
    if (_isLoading) return "Loading Quiz...";
    if (_isMaxedOut) return 'Max Cards Reached ($_learnedCount/${_allFlashcards.length})';
    return '$_learnedCount of ${_flashcards.length} Learned';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      floatingActionButton: FloatingActionButton(
        onPressed: _isMaxedOut ? null : _addCard,
        backgroundColor: _isMaxedOut ? Colors.grey : Theme.of(context).colorScheme.secondary,
        tooltip: _isMaxedOut ? 'Max cards reached' : 'Add New Card',
        child: const Icon(Icons.add),
      ),
      body: RefreshIndicator(
        onRefresh: _resetQuiz,
        child: CustomScrollView(
          slivers: [
            SliverAppBar(
              pinned: true,
              expandedHeight: 120.0,
              flexibleSpace: FlexibleSpaceBar(
                title: Text(_getAppBarTitle()),
                centerTitle: true,
              ),
            ),

            if (_isLoading && _flashcards.isEmpty)
              const SliverFillRemaining(
                child: Center(
                  child: CircularProgressIndicator(),
                ),
              )
            else
              SliverAnimatedList(
                key: _listKey,
                initialItemCount: _flashcards.length,
                itemBuilder: (context, index, animation) {
                  // This check prevents errors during fast reloads
                  if (index >= _flashcards.length) return const SizedBox.shrink();

                  final flashcard = _flashcards[index];
                  return SizeTransition(
                    sizeFactor: animation,
                    child: Dismissible(
                      key: ValueKey(flashcard.id),
                      onDismissed: (direction) => _removeCard(index),
                      background: Container(
                        color: Colors.green.shade700,
                        alignment: Alignment.centerLeft,
                        padding: const EdgeInsets.symmetric(horizontal: 20.0),
                        child: const Icon(Icons.check_circle_outline, color: Colors.white),
                      ),
                      secondaryBackground: Container(
                        color: Colors.red.shade700,
                        alignment: Alignment.centerRight,
                        padding: const EdgeInsets.symmetric(horizontal: 20.0),
                        child: const Icon(Icons.cancel_outlined, color: Colors.white),
                      ),
                      child: FlashcardWidget(flashcard: flashcard),
                    ),
                  );
                },
              ),
          ],
        ),
      ),
    );
  }
}