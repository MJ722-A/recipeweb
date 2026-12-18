import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../models/recipe.dart';
import '../services/firebase_service.dart';
import '../widgets/recipe_image.dart';

class DetailPage extends StatefulWidget {
  final Recipe recipe;
  final User user;

  const DetailPage({
    super.key,
    required this.recipe,
    required this.user,
  });

  @override
  State<DetailPage> createState() => _DetailPageState();
}

class _DetailPageState extends State<DetailPage> {
  final _firebaseService = FirebaseService();
  final _memoController = TextEditingController();
  final Set<int> _checkedIngredients = {};

  int _rating = 5;
  bool _hasExistingNote = false;
  bool _isNoteLoading = true;
  bool _isSavingNote = false;

  @override
  void initState() {
    super.initState();
    _loadNote();
  }

  @override
  void dispose() {
    _memoController.dispose();
    super.dispose();
  }

  Future<void> _loadNote() async {
    try {
      final note = await _firebaseService.getNote(
        widget.user.uid,
        widget.recipe.id,
      );
      if (mounted && note != null) {
        setState(() {
          _rating = note.rating;
          _memoController.text = note.memo;
          _hasExistingNote = true;
        });
      }
    } catch (_) {
      // Ignore note load error
    } finally {
      if (mounted) {
        setState(() {
          _isNoteLoading = false;
        });
      }
    }
  }

  Future<void> _saveNote() async {
    final memo = _memoController.text.trim();
    if (memo.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('한줄 메모 내용을 입력해 주세요.')),
      );
      return;
    }

    setState(() => _isSavingNote = true);
    try {
      await _firebaseService.saveNote(
        uid: widget.user.uid,
        recipe: widget.recipe,
        rating: _rating,
        memo: memo,
      );
      if (mounted) {
        setState(() => _hasExistingNote = true);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('요리 메모가 저장되었습니다.')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('저장 실패: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isSavingNote = false);
      }
    }
  }

  Future<void> _deleteNote() async {
    setState(() => _isSavingNote = true);
    try {
      await _firebaseService.deleteNote(widget.user.uid, widget.recipe.id);
      if (mounted) {
        setState(() {
          _hasExistingNote = false;
          _rating = 5;
          _memoController.clear();
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('요리 메모가 삭제되었습니다.')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('삭제 실패: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isSavingNote = false);
      }
    }
  }

  Future<void> _openAddToMealDialog() async {
    DateTime selectedDate = DateTime.now();
    MealType selectedMeal = MealType.lunch;

    await showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) {
          final dateText =
              '${selectedDate.year}년 ${selectedDate.month}월 ${selectedDate.day}일';
          return AlertDialog(
            title: const Text('내 식단에 기록하기'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  widget.recipe.name,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                  ),
                ),
                const SizedBox(height: 16),
                OutlinedButton.icon(
                  onPressed: () async {
                    final picked = await showDatePicker(
                      context: context,
                      initialDate: selectedDate,
                      firstDate: DateTime(2020),
                      lastDate: DateTime(2035),
                    );
                    if (picked != null) {
                      setDialogState(() => selectedDate = picked);
                    }
                  },
                  icon: const Icon(Icons.calendar_today_outlined, size: 18),
                  label: Text('날짜: $dateText'),
                ),
                const SizedBox(height: 14),
                SegmentedButton<MealType>(
                  segments: MealType.values
                      .map(
                        (m) => ButtonSegment<MealType>(
                          value: m,
                          label: Text(m.label),
                        ),
                      )
                      .toList(),
                  selected: {selectedMeal},
                  onSelectionChanged: (sel) {
                    setDialogState(() => selectedMeal = sel.first);
                  },
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext),
                child: const Text('취소'),
              ),
              FilledButton(
                onPressed: () async {
                  await _firebaseService.saveMealEntry(
                    uid: widget.user.uid,
                    date: selectedDate,
                    mealType: selectedMeal,
                    entry: MealEntry.fromRecipe(widget.recipe),
                  );
                  if (dialogContext.mounted) {
                    Navigator.pop(dialogContext);
                  }
                  if (mounted) {
                    ScaffoldMessenger.of(this.context).showSnackBar(
                      SnackBar(
                        content: Text(
                          '${selectedDate.month}월 ${selectedDate.day}일 ${selectedMeal.label} 식단에 추가했습니다.',
                        ),
                      ),
                    );
                  }
                },
                child: const Text('기록하기'),
              ),
            ],
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final recipe = widget.recipe;
    final ingredients = recipe.ingredientItems;

    return Scaffold(
      appBar: AppBar(
        title: Text(recipe.name),
        actions: [
          TextButton.icon(
            onPressed: _openAddToMealDialog,
            icon: const Icon(Icons.calendar_month_outlined, size: 18),
            label: const Text('식단 추가'),
          ),
          StreamBuilder<Set<String>>(
            stream: _firebaseService.streamBookmarkIds(widget.user.uid),
            builder: (context, snapshot) {
              final isBookmarked =
                  snapshot.data?.contains(recipe.id) ?? false;
              return IconButton(
                tooltip: isBookmarked ? '즐겨찾기 해제' : '즐겨찾기 추가',
                icon: Icon(
                  isBookmarked ? Icons.favorite : Icons.favorite_border,
                  color: isBookmarked ? Colors.redAccent : null,
                ),
                onPressed: () async {
                  final added = await _firebaseService.toggleBookmark(
                    widget.user.uid,
                    recipe,
                  );
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          added ? '즐겨찾기에 추가했습니다.' : '즐겨찾기에서 제거했습니다.',
                        ),
                        duration: const Duration(seconds: 1),
                      ),
                    );
                  }
                },
              );
            },
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 960),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Header card
                Card(
                  clipBehavior: Clip.antiAlias,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final isWide = constraints.maxWidth > 680;
                      final imageWidget = SizedBox(
                        width: isWide ? 360 : double.infinity,
                        height: 260,
                        child: RecipeImage(
                          url: recipe.displayImageUrl,
                          fit: BoxFit.cover,
                        ),
                      );
                      final infoWidget = Padding(
                        padding: const EdgeInsets.all(22),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                if (recipe.category.isNotEmpty)
                                  Chip(
                                    label: Text(recipe.category),
                                    backgroundColor: const Color(0xFFFFEFE0),
                                  ),
                                if (recipe.way.isNotEmpty)
                                  Chip(
                                    label: Text(recipe.way),
                                    backgroundColor: const Color(0xFFEAF4EC),
                                  ),
                                if (recipe.hashTag.isNotEmpty)
                                  Chip(
                                    label: Text('#${recipe.hashTag}'),
                                  ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            Text(
                              recipe.name,
                              style: Theme.of(context)
                                  .textTheme
                                  .headlineSmall
                                  ?.copyWith(fontWeight: FontWeight.bold),
                            ),
                            const SizedBox(height: 16),
                            const Text(
                              '영양 성분 (1인분 기준)',
                              style: TextStyle(
                                fontWeight: FontWeight.w600,
                                color: Colors.black54,
                              ),
                            ),
                            const SizedBox(height: 10),
                            Wrap(
                              spacing: 10,
                              runSpacing: 10,
                              children: [
                                _NutrientBadge(
                                  label: '열량',
                                  value: '${recipe.calories} kcal',
                                  color: const Color(0xFFD95D24),
                                ),
                                _NutrientBadge(
                                  label: '탄수화물',
                                  value: '${recipe.carbs} g',
                                  color: const Color(0xFF3E7B58),
                                ),
                                _NutrientBadge(
                                  label: '단백질',
                                  value: '${recipe.protein} g',
                                  color: const Color(0xFF2B6CB0),
                                ),
                                _NutrientBadge(
                                  label: '지방',
                                  value: '${recipe.fat} g',
                                  color: const Color(0xFFB7791F),
                                ),
                                _NutrientBadge(
                                  label: '나트륨',
                                  value: '${recipe.sodium} mg',
                                  color: const Color(0xFF6B46C1),
                                ),
                              ],
                            ),
                          ],
                        ),
                      );

                      if (isWide) {
                        return Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            imageWidget,
                            Expanded(child: infoWidget),
                          ],
                        );
                      }
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [imageWidget, infoWidget],
                      );
                    },
                  ),
                ),
                const SizedBox(height: 20),

                // Ingredients checklist
                Card(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Row(
                              children: [
                                const Icon(
                                  Icons.checklist_rounded,
                                  color: Color(0xFFD95D24),
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  '재료 체크리스트',
                                  style: Theme.of(context)
                                      .textTheme
                                      .titleMedium
                                      ?.copyWith(fontWeight: FontWeight.bold),
                                ),
                              ],
                            ),
                            if (ingredients.isNotEmpty)
                              Text(
                                '보유 ${_checkedIngredients.length} / ${ingredients.length}',
                                style: const TextStyle(
                                  color: Color(0xFF3E7B58),
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        if (ingredients.isEmpty)
                          const Text('등록된 재료 정보가 없습니다.')
                        else
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: List.generate(ingredients.length, (i) {
                              final checked = _checkedIngredients.contains(i);
                              return FilterChip(
                                label: Text(
                                  ingredients[i],
                                  style: TextStyle(
                                    decoration: checked
                                        ? TextDecoration.lineThrough
                                        : null,
                                  ),
                                ),
                                selected: checked,
                                onSelected: (val) {
                                  setState(() {
                                    if (val) {
                                      _checkedIngredients.add(i);
                                    } else {
                                      _checkedIngredients.remove(i);
                                    }
                                  });
                                },
                              );
                            }),
                          ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 20),

                // Cooking steps
                Card(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Icon(
                              Icons.menu_book_rounded,
                              color: Color(0xFFD95D24),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              '조리 순서',
                              style: Theme.of(context)
                                  .textTheme
                                  .titleMedium
                                  ?.copyWith(fontWeight: FontWeight.bold),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        if (recipe.steps.isEmpty)
                          const Text('등록된 조리 순서가 없습니다.')
                        else
                          ListView.separated(
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            itemCount: recipe.steps.length,
                            separatorBuilder: (_, _) =>
                                const Divider(height: 24),
                            itemBuilder: (context, index) {
                              final step = recipe.steps[index];
                              return Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  CircleAvatar(
                                    radius: 15,
                                    backgroundColor: const Color(0xFFD95D24),
                                    foregroundColor: Colors.white,
                                    child: Text(
                                      '${step.stepNumber}',
                                      style: const TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 14),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          step.description,
                                          style: const TextStyle(
                                            fontSize: 15,
                                            height: 1.5,
                                          ),
                                        ),
                                        if (step.imageUrl.isNotEmpty) ...[
                                          const SizedBox(height: 10),
                                          RecipeImage(
                                            url: step.imageUrl,
                                            width: 240,
                                            height: 160,
                                            borderRadius:
                                                BorderRadius.circular(12),
                                          ),
                                        ],
                                      ],
                                    ),
                                  ),
                                ],
                              );
                            },
                          ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 20),

                // Personal memo & rating
                Card(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Icon(
                              Icons.edit_note_rounded,
                              color: Color(0xFFD95D24),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              '나만의 한줄 요리 메모 & 별점',
                              style: Theme.of(context)
                                  .textTheme
                                  .titleMedium
                                  ?.copyWith(fontWeight: FontWeight.bold),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        if (_isNoteLoading)
                          const Center(child: CircularProgressIndicator())
                        else ...[
                          Row(
                            children: [
                              const Text(
                                '별점: ',
                                style: TextStyle(fontWeight: FontWeight.w600),
                              ),
                              ...List.generate(5, (index) {
                                final star = index + 1;
                                return IconButton(
                                  icon: Icon(
                                    star <= _rating
                                        ? Icons.star_rounded
                                        : Icons.star_border_rounded,
                                    color: Colors.amber[700],
                                    size: 28,
                                  ),
                                  onPressed: () {
                                    setState(() => _rating = star);
                                  },
                                );
                              }),
                              Text(
                                '$_rating / 5',
                                style: const TextStyle(color: Colors.black54),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          TextField(
                            controller: _memoController,
                            maxLines: 2,
                            decoration: const InputDecoration(
                              hintText:
                                  '예: 간장 1스푼 더 넣으니 딱 맞아요! 다음엔 청양고추 추가하기',
                              border: OutlineInputBorder(),
                            ),
                          ),
                          const SizedBox(height: 12),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              if (_hasExistingNote) ...[
                                OutlinedButton.icon(
                                  onPressed: _isSavingNote ? null : _deleteNote,
                                  icon: const Icon(Icons.delete_outline),
                                  label: const Text('메모 삭제'),
                                ),
                                const SizedBox(width: 10),
                              ],
                              FilledButton.icon(
                                onPressed: _isSavingNote ? null : _saveNote,
                                icon: const Icon(Icons.save_outlined),
                                label: Text(
                                  _hasExistingNote ? '메모 수정' : '메모 저장',
                                ),
                              ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _NutrientBadge extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _NutrientBadge({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              color: color,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}
