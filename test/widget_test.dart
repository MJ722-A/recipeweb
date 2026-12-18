import 'package:flutter_test/flutter_test.dart';
import 'package:recipeweb/models/recipe.dart';

void main() {
  test('Recipe.fromApiJson parses fields and normalizes http image URLs', () {
    final recipe = Recipe.fromApiJson({
      'RCP_SEQ': '28',
      'RCP_NM': '새우두부계란찜',
      'RCP_WAY2': '찌기',
      'RCP_PAT2': '반찬',
      'INFO_ENG': '220',
      'INFO_CAR': '5',
      'INFO_PRO': '14',
      'INFO_FAT': '17',
      'INFO_NA': '99',
      'HASH_TAG': '연두부',
      'ATT_FILE_NO_MAIN': 'http://www.foodsafetykorea.go.kr/uploadimg/cook/20_00028_1.png',
      'RCP_PARTS_DTLS': '연두부 75g, 달걀 30g, 시금치 10g',
      'MANUAL01': '1. 재료를 섞어 찜기에 찐다.',
      'MANUAL_IMG01': 'http://www.foodsafetykorea.go.kr/uploadimg/cook/20_00028_1.png',
    });

    expect(recipe.id, '28');
    expect(recipe.name, '새우두부계란찜');
    expect(
      recipe.imageUrl,
      'https://www.foodsafetykorea.go.kr/uploadimg/cook/20_00028_1.png',
    );
    expect(recipe.ingredientItems.length, 3);
    expect(recipe.steps.length, 1);
    expect(recipe.steps.first.description, '재료를 섞어 찜기에 찐다.');
  });

  test('DailyMealLog calculates total calories across meals', () {
    final log = DailyMealLog.fromMap('2026-12-18', {
      'breakfast': {
        'title': '새우두부계란찜',
        'calories': '220',
        'isCustom': false,
      },
      'lunch': {
        'title': '제육볶음 정식',
        'calories': '650',
        'isCustom': true,
      },
    });

    expect(log.hasAnyMeal, true);
    expect(log.breakfast?.title, '새우두부계란찜');
    expect(log.lunch?.isCustom, true);
    expect(log.dinner, isNull);
    expect(log.totalCalories, 870);
  });
}
