import 'dart:convert';

import 'package:flutter/material.dart';

import '../services/gemini_service.dart';

/// AI Nutrition & Meal Planner Screen.
///
/// Collects Age, Weight, and Goal, sends a structured prompt to Gemini via
/// GeminiService (which retries and falls back to other models when Google
/// is overloaded), and renders a 3-meal Indian diet plan
/// (Breakfast/Lunch/Dinner) in Emerald Green (#10B981) themed cards.
///
/// The model and API key live in lib/services/gemini_service.dart and
/// lib/services/api_keys.dart.
class DietPlannerScreen extends StatefulWidget {
  const DietPlannerScreen({super.key});

  @override
  State<DietPlannerScreen> createState() => _DietPlannerScreenState();
}

class _MealPlan {
  final String title;
  final List<String> items;
  final String calories;

  _MealPlan({required this.title, required this.items, required this.calories});

  factory _MealPlan.fromJson(Map<String, dynamic> json) {
    return _MealPlan(
      title: json['title']?.toString() ?? '',
      items: (json['items'] as List<dynamic>? ?? [])
          .map((e) => e.toString())
          .toList(),
      calories: json['calories']?.toString() ?? '',
    );
  }
}

class _DietPlannerScreenState extends State<DietPlannerScreen> {
  final _ageController = TextEditingController();
  final _weightController = TextEditingController();
  String _selectedGoal = 'Weight Loss';

  final List<String> _goals = ['Weight Loss', 'Muscle Gain', 'Diabetes Care'];

  bool _isLoading = false;
  String? _errorMessage;
  _MealPlan? _breakfast;
  _MealPlan? _lunch;
  _MealPlan? _dinner;

  // Deep Teal theme (matches Vaidya's palette)
  static const Color deepTeal = Color(0xFF0F4C4C);
  static const Color emerald = Color(0xFF10B981);

  @override
  void dispose() {
    _ageController.dispose();
    _weightController.dispose();
    super.dispose();
  }

  Future<void> _generatePlan() async {
    final age = _ageController.text.trim();
    final weight = _weightController.text.trim();

    if (age.isEmpty || weight.isEmpty) {
      setState(() => _errorMessage = 'Please enter both age and weight.');
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
      _breakfast = null;
      _lunch = null;
      _dinner = null;
    });

    try {
      final plan = await _fetchMealPlan(
        age: age,
        weight: weight,
        goal: _selectedGoal,
      );
      if (!mounted) return;
      setState(() {
        _breakfast = plan['breakfast'];
        _lunch = plan['lunch'];
        _dinner = plan['dinner'];
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _errorMessage = 'Could not generate plan: $e');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<Map<String, _MealPlan>> _fetchMealPlan({
    required String age,
    required String weight,
    required String goal,
  }) async {
    final prompt = '''
You are a certified Indian nutritionist. Create a one-day Indian meal plan for:
- Age: $age years
- Weight: $weight kg
- Goal: $goal

Respond ONLY with valid JSON (no markdown, no extra text) in exactly this shape:
{
  "breakfast": {"title": string, "items": [string, ...], "calories": string},
  "lunch": {"title": string, "items": [string, ...], "calories": string},
  "dinner": {"title": string, "items": [string, ...], "calories": string}
}
Use common Indian dishes and ingredients. Keep each item short, e.g. "2 Moong Dal Chilla".
The "calories" field should be a short string like "~350 kcal".
''';

    // Retry + fallback models are handled inside GeminiService.
    var rawText = await GeminiService.generateText(prompt: prompt, json: true);

    // Strip any ```json fences just in case.
    if (rawText.startsWith('```')) {
      rawText = rawText
          .replaceAll(RegExp(r'^```(json)?', caseSensitive: false), '')
          .replaceAll(RegExp(r'```$'), '')
          .trim();
    }

    final Map<String, dynamic> planJson;
    try {
      planJson = jsonDecode(rawText) as Map<String, dynamic>;
    } catch (_) {
      throw GeminiException('Couldn\'t read the meal plan. Please try again.');
    }

    return {
      'breakfast': _MealPlan.fromJson(planJson['breakfast'] as Map<String, dynamic>),
      'lunch': _MealPlan.fromJson(planJson['lunch'] as Map<String, dynamic>),
      'dinner': _MealPlan.fromJson(planJson['dinner'] as Map<String, dynamic>),
    };
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4FBF9),
      appBar: AppBar(
        backgroundColor: deepTeal,
        title: const Text(
          'AI Nutrition Planner',
          style: TextStyle(color: Colors.white),
        ),
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildInputCard(),
            const SizedBox(height: 24),
            if (_errorMessage != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: Text(
                  _errorMessage!,
                  style: const TextStyle(color: Colors.red),
                ),
              ),
            if (_isLoading)
              const Center(
                child: Padding(
                  padding: EdgeInsets.all(32),
                  child: CircularProgressIndicator(color: emerald),
                ),
              )
            else ...[
              if (_breakfast != null) _buildMealCard('🍳 Breakfast', _breakfast!),
              if (_lunch != null) _buildMealCard('🍛 Lunch', _lunch!),
              if (_dinner != null) _buildMealCard('🍲 Dinner', _dinner!),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildInputCard() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Tell us about yourself',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: deepTeal,
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(child: _buildTextField(_ageController, 'Age', 'years')),
              const SizedBox(width: 12),
              Expanded(child: _buildTextField(_weightController, 'Weight', 'kg')),
            ],
          ),
          const SizedBox(height: 16),
          const Text('Goal', style: TextStyle(fontSize: 13, color: Colors.black54)),
          const SizedBox(height: 6),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(
              border: Border.all(color: Colors.black12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<String>(
                value: _selectedGoal,
                isExpanded: true,
                items: _goals
                    .map((g) => DropdownMenuItem(value: g, child: Text(g)))
                    .toList(),
                onChanged: (val) =>
                    setState(() => _selectedGoal = val ?? _selectedGoal),
              ),
            ),
          ),
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _isLoading ? null : _generatePlan,
              style: ElevatedButton.styleFrom(
                backgroundColor: emerald,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: const Text(
                'Generate Meal Plan',
                style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTextField(
    TextEditingController controller,
    String label,
    String suffix,
  ) {
    return TextField(
      controller: controller,
      keyboardType: TextInputType.number,
      decoration: InputDecoration(
        labelText: label,
        suffixText: suffix,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      ),
    );
  }

  Widget _buildMealCard(String title, _MealPlan meal) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: emerald.withOpacity(0.08),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: emerald.withOpacity(0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                    color: deepTeal,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: emerald,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  meal.calories,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(meal.title, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
          const SizedBox(height: 8),
          ...meal.items.map(
            (item) => Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.check_circle, color: emerald, size: 16),
                  const SizedBox(width: 6),
                  Expanded(child: Text(item, style: const TextStyle(fontSize: 13))),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}