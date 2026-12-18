class RecipeStep {
  final int stepNumber;
  final String description;
  final String imageUrl;

  const RecipeStep({
    required this.stepNumber,
    required this.description,
    required this.imageUrl,
  });

  Map<String, dynamic> toMap() => {
        'stepNumber': stepNumber,
        'description': description,
        'imageUrl': imageUrl,
      };

  factory RecipeStep.fromMap(Map<String, dynamic> map) => RecipeStep(
        stepNumber: (map['stepNumber'] as num?)?.toInt() ?? 0,
        description: (map['description'] ?? '').toString(),
        imageUrl: (map['imageUrl'] ?? '').toString(),
      );
}

class Recipe {
  final String id;
  final String name;
  final String way;
  final String category;
  final String calories;
  final String carbs;
  final String protein;
  final String fat;
  final String sodium;
  final String hashTag;
  final String imageUrl;
  final String largeImageUrl;
  final String ingredientsRaw;
  final List<RecipeStep> steps;

  const Recipe({
    required this.id,
    required this.name,
    required this.way,
    required this.category,
    required this.calories,
    required this.carbs,
    required this.protein,
    required this.fat,
    required this.sodium,
    required this.hashTag,
    required this.imageUrl,
    required this.largeImageUrl,
    required this.ingredientsRaw,
    required this.steps,
  });

  static String normalizeImageUrl(String? raw) {
    if (raw == null) return '';
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return '';
    if (trimmed.startsWith('http://')) {
      return trimmed.replaceFirst('http://', 'https://');
    }
    return trimmed;
  }

  double get caloriesValue => double.tryParse(calories) ?? 0;

  List<String> get ingredientItems {
    if (ingredientsRaw.trim().isEmpty) return [];
    return ingredientsRaw
        .split(RegExp(r'[\n,]'))
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();
  }

  String get displayImageUrl =>
      largeImageUrl.isNotEmpty ? largeImageUrl : imageUrl;

  factory Recipe.fromApiJson(Map<String, dynamic> json) {
    final steps = <RecipeStep>[];
    for (int i = 1; i <= 20; i++) {
      final numStr = i.toString().padLeft(2, '0');
      final desc = (json['MANUAL$numStr'] ?? '').toString().trim();
      final img = normalizeImageUrl(json['MANUAL_IMG$numStr']?.toString());
      if (desc.isNotEmpty || img.isNotEmpty) {
        final cleanedDesc = desc.replaceFirst(RegExp(r'^\d+\.\s*'), '');
        steps.add(
          RecipeStep(
            stepNumber: steps.length + 1,
            description: cleanedDesc.isNotEmpty ? cleanedDesc : desc,
            imageUrl: img,
          ),
        );
      }
    }

    return Recipe(
      id: (json['RCP_SEQ'] ?? '').toString().trim(),
      name: (json['RCP_NM'] ?? '').toString().trim(),
      way: (json['RCP_WAY2'] ?? '').toString().trim(),
      category: (json['RCP_PAT2'] ?? '').toString().trim(),
      calories: (json['INFO_ENG'] ?? '0').toString().trim(),
      carbs: (json['INFO_CAR'] ?? '0').toString().trim(),
      protein: (json['INFO_PRO'] ?? '0').toString().trim(),
      fat: (json['INFO_FAT'] ?? '0').toString().trim(),
      sodium: (json['INFO_NA'] ?? '0').toString().trim(),
      hashTag: (json['HASH_TAG'] ?? '').toString().trim(),
      imageUrl: normalizeImageUrl(json['ATT_FILE_NO_MAIN']?.toString()),
      largeImageUrl: normalizeImageUrl(json['ATT_FILE_NO_MK']?.toString()),
      ingredientsRaw: (json['RCP_PARTS_DTLS'] ?? '').toString().trim(),
      steps: steps,
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'name': name,
        'way': way,
        'category': category,
        'calories': calories,
        'carbs': carbs,
        'protein': protein,
        'fat': fat,
        'sodium': sodium,
        'hashTag': hashTag,
        'imageUrl': imageUrl,
        'largeImageUrl': largeImageUrl,
        'ingredientsRaw': ingredientsRaw,
        'steps': steps.map((s) => s.toMap()).toList(),
      };

  factory Recipe.fromMap(Map<String, dynamic> map) {
    final rawSteps = map['steps'] as List<dynamic>? ?? [];
    return Recipe(
      id: (map['id'] ?? '').toString(),
      name: (map['name'] ?? '').toString(),
      way: (map['way'] ?? '').toString(),
      category: (map['category'] ?? '').toString(),
      calories: (map['calories'] ?? '0').toString(),
      carbs: (map['carbs'] ?? '0').toString(),
      protein: (map['protein'] ?? '0').toString(),
      fat: (map['fat'] ?? '0').toString(),
      sodium: (map['sodium'] ?? '0').toString(),
      hashTag: (map['hashTag'] ?? '').toString(),
      imageUrl: (map['imageUrl'] ?? '').toString(),
      largeImageUrl: (map['largeImageUrl'] ?? '').toString(),
      ingredientsRaw: (map['ingredientsRaw'] ?? '').toString(),
      steps: rawSteps
          .whereType<Map<String, dynamic>>()
          .map(RecipeStep.fromMap)
          .toList(),
    );
  }
}

class RecipeNote {
  final String recipeId;
  final String recipeName;
  final String recipeImageUrl;
  final int rating;
  final String memo;
  final DateTime updatedAt;
  final Recipe? recipe;

  const RecipeNote({
    required this.recipeId,
    required this.recipeName,
    required this.recipeImageUrl,
    required this.rating,
    required this.memo,
    required this.updatedAt,
    this.recipe,
  });

  factory RecipeNote.fromMap(Map<String, dynamic> map) {
    final updatedRaw = map['updatedAt'];
    DateTime updatedAt = DateTime.now();
    if (updatedRaw is int) {
      updatedAt = DateTime.fromMillisecondsSinceEpoch(updatedRaw);
    }
    final recipeData = map['recipe'];
    return RecipeNote(
      recipeId: (map['recipeId'] ?? '').toString(),
      recipeName: (map['recipeName'] ?? '').toString(),
      recipeImageUrl: (map['recipeImageUrl'] ?? '').toString(),
      rating: (map['rating'] as num?)?.toInt() ?? 5,
      memo: (map['memo'] ?? '').toString(),
      updatedAt: updatedAt,
      recipe: recipeData is Map<String, dynamic>
          ? Recipe.fromMap(recipeData)
          : null,
    );
  }
}

enum MealType {
  breakfast('breakfast', '아침'),
  lunch('lunch', '점심'),
  dinner('dinner', '저녁');

  final String key;
  final String label;
  const MealType(this.key, this.label);
}

class MealEntry {
  final String title;
  final String? recipeId;
  final String? calories;
  final String? imageUrl;
  final Recipe? recipe;
  final bool isCustom;

  const MealEntry({
    required this.title,
    this.recipeId,
    this.calories,
    this.imageUrl,
    this.recipe,
    this.isCustom = false,
  });

  double get caloriesValue => double.tryParse(calories ?? '') ?? 0;

  factory MealEntry.fromRecipe(Recipe recipe) => MealEntry(
        title: recipe.name,
        recipeId: recipe.id,
        calories: recipe.calories,
        imageUrl: recipe.displayImageUrl,
        recipe: recipe,
        isCustom: false,
      );

  Map<String, dynamic> toMap() => {
        'title': title,
        'recipeId': recipeId,
        'calories': calories,
        'imageUrl': imageUrl,
        'isCustom': isCustom,
        if (recipe != null) 'recipe': recipe!.toMap(),
      };

  factory MealEntry.fromMap(Map<String, dynamic> map) {
    final recipeData = map['recipe'];
    return MealEntry(
      title: (map['title'] ?? '').toString(),
      recipeId: map['recipeId']?.toString(),
      calories: map['calories']?.toString(),
      imageUrl: map['imageUrl']?.toString(),
      isCustom: (map['isCustom'] as bool?) ?? false,
      recipe: recipeData is Map<String, dynamic>
          ? Recipe.fromMap(recipeData)
          : null,
    );
  }
}

class DailyMealLog {
  final String dateKey;
  final MealEntry? breakfast;
  final MealEntry? lunch;
  final MealEntry? dinner;

  const DailyMealLog({
    required this.dateKey,
    this.breakfast,
    this.lunch,
    this.dinner,
  });

  bool get hasAnyMeal =>
      breakfast != null || lunch != null || dinner != null;

  double get totalCalories =>
      (breakfast?.caloriesValue ?? 0) +
      (lunch?.caloriesValue ?? 0) +
      (dinner?.caloriesValue ?? 0);

  MealEntry? entryFor(MealType type) {
    switch (type) {
      case MealType.breakfast:
        return breakfast;
      case MealType.lunch:
        return lunch;
      case MealType.dinner:
        return dinner;
    }
  }

  factory DailyMealLog.fromMap(String dateKey, Map<String, dynamic> map) {
    MealEntry? parseEntry(String key) {
      final raw = map[key];
      if (raw is Map<String, dynamic>) {
        return MealEntry.fromMap(raw);
      }
      return null;
    }

    return DailyMealLog(
      dateKey: dateKey,
      breakfast: parseEntry(MealType.breakfast.key),
      lunch: parseEntry(MealType.lunch.key),
      dinner: parseEntry(MealType.dinner.key),
    );
  }
}

