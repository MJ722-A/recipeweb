import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/recipe.dart';

class RecipeSearchResult {
  final List<Recipe> recipes;
  final int totalCount;

  const RecipeSearchResult({
    required this.recipes,
    required this.totalCount,
  });
}

class RecipeApiService {
  static const String _apiKey = '6db87559700a440ebf4a';
  static const String _baseUrl =
      'https://openapi.foodsafetykorea.go.kr/api/$_apiKey/COOKRCP01/json';

  Future<RecipeSearchResult> fetchRecipes({
    int startIdx = 1,
    int endIdx = 24,
    String query = '',
    List<String> selectedIngredients = const [],
    String category = '전체',
  }) async {
    final trimmedQuery = query.trim();

    if (trimmedQuery.isNotEmpty && selectedIngredients.isEmpty) {
      // Sequential requests prevent FoodSafetyKorea API INFO-500 concurrent-key errors.
      final byName = await _requestWithRetry(
        startIdx: startIdx,
        endIdx: endIdx,
        params: {
          'RCP_NM': trimmedQuery,
          if (category != '전체') 'RCP_PAT2': category,
        },
      );

      final byIngredient = await _requestWithRetry(
        startIdx: startIdx,
        endIdx: endIdx,
        params: {
          'RCP_PARTS_DTLS': trimmedQuery,
          if (category != '전체') 'RCP_PAT2': category,
        },
      );

      final mergedMap = <String, Recipe>{};
      for (final r in byName.recipes) {
        mergedMap[r.id] = r;
      }
      for (final r in byIngredient.recipes) {
        mergedMap[r.id] = r;
      }
      final mergedList = mergedMap.values.toList();
      return RecipeSearchResult(
        recipes: mergedList,
        totalCount: mergedList.length,
      );
    }

    final params = <String, String>{};
    if (selectedIngredients.isNotEmpty) {
      params['RCP_PARTS_DTLS'] = selectedIngredients.first;
    }
    if (category != '전체') {
      params['RCP_PAT2'] = category;
    }

    final res = await _requestWithRetry(
      startIdx: startIdx,
      endIdx: endIdx,
      params: params,
    );

    var filtered = res.recipes;
    if (selectedIngredients.length > 1) {
      final extra = selectedIngredients.skip(1).toList();
      filtered = filtered.where((r) {
        final target = '${r.name} ${r.ingredientsRaw}';
        return extra.every((ing) => target.contains(ing));
      }).toList();
    }
    if (trimmedQuery.isNotEmpty) {
      final q = trimmedQuery.toLowerCase();
      filtered = filtered.where((r) {
        return r.name.toLowerCase().contains(q) ||
            r.ingredientsRaw.toLowerCase().contains(q);
      }).toList();
    }

    return RecipeSearchResult(
      recipes: filtered,
      totalCount: res.totalCount,
    );
  }

  Future<RecipeSearchResult> _requestWithRetry({
    required int startIdx,
    required int endIdx,
    Map<String, String> params = const {},
  }) async {
    const maxAttempts = 3;
    for (int attempt = 1; attempt <= maxAttempts; attempt++) {
      try {
        return await _request(
          startIdx: startIdx,
          endIdx: endIdx,
          params: params,
        );
      } on _ConcurrentKeyException {
        if (attempt == maxAttempts) {
          throw Exception('API 동시 접속 제한(INFO-500)으로 잠시 후 다시 시도해 주세요.');
        }
        await Future.delayed(Duration(milliseconds: 500 * attempt));
      }
    }
    throw Exception('공공데이터 API 요청에 실패했습니다.');
  }

  Future<RecipeSearchResult> _request({
    required int startIdx,
    required int endIdx,
    Map<String, String> params = const {},
  }) async {
    final buffer = StringBuffer('$_baseUrl/$startIdx/$endIdx');
    if (params.isNotEmpty) {
      final paramQuery = params.entries
          .map((e) => '${e.key}=${Uri.encodeComponent(e.value)}')
          .join('&');
      buffer.write('/$paramQuery');
    }

    final uri = Uri.parse(buffer.toString());
    final response =
        await http.get(uri).timeout(const Duration(seconds: 15));

    if (response.statusCode != 200) {
      throw Exception('API 서버 응답 오류 (HTTP ${response.statusCode})');
    }

    final bodyText = utf8.decode(response.bodyBytes);
    if (bodyText.trimLeft().startsWith('<')) {
      throw Exception('공공데이터 API 요청 형식 오류가 발생했습니다.');
    }

    final decoded = jsonDecode(bodyText);
    if (decoded is! Map<String, dynamic> ||
        decoded['COOKRCP01'] is! Map<String, dynamic>) {
      throw Exception('올바르지 않은 API 응답 형식입니다.');
    }

    final root = decoded['COOKRCP01'] as Map<String, dynamic>;
    final resultInfo = root['RESULT'] as Map<String, dynamic>?;
    final code = resultInfo?['CODE']?.toString() ?? '';
    final msg = resultInfo?['MSG']?.toString() ?? '';

    if (code == 'INFO-200') {
      return const RecipeSearchResult(recipes: [], totalCount: 0);
    }
    if (code == 'INFO-500') {
      throw const _ConcurrentKeyException();
    }
    if (code.isNotEmpty && code != 'INFO-000') {
      throw Exception('공공데이터 API 오류 ($code): $msg');
    }

    final totalCount =
        int.tryParse(root['total_count']?.toString() ?? '0') ?? 0;
    final rows = root['row'] as List<dynamic>? ?? [];
    final recipes = rows
        .whereType<Map<String, dynamic>>()
        .map(Recipe.fromApiJson)
        .toList();

    return RecipeSearchResult(recipes: recipes, totalCount: totalCount);
  }
}

class _ConcurrentKeyException implements Exception {
  const _ConcurrentKeyException();
}
