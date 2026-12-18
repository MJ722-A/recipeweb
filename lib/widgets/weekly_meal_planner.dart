import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../models/recipe.dart';
import '../pages/detail_page.dart';
import '../pages/meal_calendar_page.dart';
import '../services/firebase_service.dart';
import 'recipe_image.dart';

class WeeklyMealPlanner extends StatefulWidget {
  final User user;

  const WeeklyMealPlanner({super.key, required this.user});

  @override
  State<WeeklyMealPlanner> createState() => _WeeklyMealPlannerState();
}

class _WeeklyMealPlannerState extends State<WeeklyMealPlanner> {
  final _firebaseService = FirebaseService();
  late DateTime _selectedDate;
  late DateTime _weekStartSunday;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _selectedDate = DateTime(now.year, now.month, now.day);
    _weekStartSunday = _sundayOfWeek(_selectedDate);
  }

  DateTime _sundayOfWeek(DateTime date) {
    // DateTime.weekday: Mon=1..Sun=7 -> days since Sunday = weekday % 7
    final daysFromSunday = date.weekday % 7;
    return DateTime(date.year, date.month, date.day - daysFromSunday);
  }

  void _shiftWeek(int deltaWeeks) {
    setState(() {
      _weekStartSunday = _weekStartSunday.add(Duration(days: 7 * deltaWeeks));
      _selectedDate = _selectedDate.add(Duration(days: 7 * deltaWeeks));
    });
  }

  void _goToToday() {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    setState(() {
      _selectedDate = today;
      _weekStartSunday = _sundayOfWeek(today);
    });
  }

  String _weekdayLabel(DateTime date) {
    const names = ['일', '월', '화', '수', '목', '금', '토'];
    return names[date.weekday % 7];
  }

  Future<void> _openMealEditor(MealType mealType, MealEntry? existing) async {
    await showDialog<void>(
      context: context,
      builder: (context) => MealEntryDialog(
        user: widget.user,
        date: _selectedDate,
        mealType: mealType,
        existing: existing,
        firebaseService: _firebaseService,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final weekDays = List.generate(
      7,
      (i) => _weekStartSunday.add(Duration(days: i)),
    );

    return StreamBuilder<Map<String, DailyMealLog>>(
      stream: _firebaseService.streamMealLogs(widget.user.uid),
      builder: (context, snapshot) {
        final logsMap = snapshot.data ?? <String, DailyMealLog>{};
        final selectedKey = FirebaseService.formatDateKey(_selectedDate);
        final selectedLog =
            logsMap[selectedKey] ?? DailyMealLog(dateKey: selectedKey);

        return Card(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Calendar Header: Year & Month + Today button
                Stack(
                  alignment: Alignment.center,
                  children: [
                    Text(
                      '${_selectedDate.year}년 ${_selectedDate.month}월',
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF53483F),
                      ),
                    ),
                    Align(
                      alignment: Alignment.centerRight,
                      child: Wrap(
                        spacing: 4,
                        children: [
                          TextButton.icon(
                            onPressed: _goToToday,
                            icon: const Icon(Icons.today_rounded, size: 16),
                            label: const Text('오늘'),
                            style: TextButton.styleFrom(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 6,
                              ),
                              visualDensity: VisualDensity.compact,
                            ),
                          ),
                          OutlinedButton.icon(
                            onPressed: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) =>
                                      MealCalendarPage(user: widget.user),
                                ),
                              );
                            },
                            icon: const Icon(
                              Icons.calendar_month_outlined,
                              size: 16,
                            ),
                            label: const Text('전체보기'),
                            style: OutlinedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 6,
                              ),
                              visualDensity: VisualDensity.compact,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                // Weekly Strip: < Sun Mon Tue Wed Thu Fri Sat >
                Row(
                  children: [
                    IconButton(
                      tooltip: '이전 주',
                      onPressed: () => _shiftWeek(-1),
                      icon: const Icon(
                        Icons.chevron_left_rounded,
                        color: Color(0xFF9E826C),
                        size: 28,
                      ),
                    ),
                    Expanded(
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceAround,
                        children: weekDays.map((day) {
                          final dayKey = FirebaseService.formatDateKey(day);
                          final isSelected = dayKey == selectedKey;
                          final hasLog = logsMap[dayKey]?.hasAnyMeal ?? false;
                          final weekdayIndex = day.weekday % 7;

                          Color dayLabelColor = const Color(0xFF6B6057);
                          Color dayNumColor = const Color(0xFF53483F);
                          if (weekdayIndex == 0) {
                            dayLabelColor = const Color(0xFFE57B6B);
                            dayNumColor = const Color(0xFFE57B6B);
                          } else if (weekdayIndex == 6) {
                            dayLabelColor = const Color(0xFF6CA9D0);
                            dayNumColor = const Color(0xFF6CA9D0);
                          }

                          return InkWell(
                            borderRadius: BorderRadius.circular(14),
                            onTap: () {
                              setState(() => _selectedDate = day);
                            },
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 4,
                                vertical: 4,
                              ),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    _weekdayLabel(day),
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      color: dayLabelColor,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Container(
                                    width: 36,
                                    height: 36,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: isSelected
                                          ? const Color(0xFF9E826C)
                                          : Colors.transparent,
                                    ),
                                    alignment: Alignment.center,
                                    child: Text(
                                      '${day.day}',
                                      style: TextStyle(
                                        fontSize: 17,
                                        fontWeight: FontWeight.w600,
                                        color: isSelected
                                            ? Colors.white
                                            : dayNumColor,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Container(
                                    width: 5,
                                    height: 5,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: hasLog
                                          ? const Color(0xFFD95D24)
                                          : Colors.transparent,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                    IconButton(
                      tooltip: '다음 주',
                      onPressed: () => _shiftWeek(1),
                      icon: const Icon(
                        Icons.chevron_right_rounded,
                        color: Color(0xFF9E826C),
                        size: 28,
                      ),
                    ),
                  ],
                ),

                const Divider(height: 24),

                // Selected date meal summary header
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        const Icon(
                          Icons.restaurant_rounded,
                          size: 18,
                          color: Color(0xFFD95D24),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          '${_selectedDate.month}월 ${_selectedDate.day}일 (${_weekdayLabel(_selectedDate)}) 식단 기록',
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF2B2118),
                          ),
                        ),
                      ],
                    ),
                    if (selectedLog.totalCalories > 0)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFFEFE0),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          '총 ${selectedLog.totalCalories.round()} kcal',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFFD95D24),
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 12),

                // Breakfast / Lunch / Dinner Slots
                LayoutBuilder(
                  builder: (context, constraints) {
                    final isWide = constraints.maxWidth > 680;
                    final slots = MealType.values.map((type) {
                      final entry = selectedLog.entryFor(type);
                      return MealSlotCard(
                        mealType: type,
                        entry: entry,
                        onAddOrEdit: () => _openMealEditor(type, entry),
                        onDelete: entry == null
                            ? null
                            : () => _firebaseService.deleteMealEntry(
                                  uid: widget.user.uid,
                                  date: _selectedDate,
                                  mealType: type,
                                ),
                        onOpenRecipe: entry?.recipe == null
                            ? null
                            : () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => DetailPage(
                                      recipe: entry!.recipe!,
                                      user: widget.user,
                                    ),
                                  ),
                                );
                              },
                      );
                    }).toList();

                    if (isWide) {
                      return Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(child: slots[0]),
                          const SizedBox(width: 12),
                          Expanded(child: slots[1]),
                          const SizedBox(width: 12),
                          Expanded(child: slots[2]),
                        ],
                      );
                    }
                    return Column(
                      children: [
                        slots[0],
                        const SizedBox(height: 10),
                        slots[1],
                        const SizedBox(height: 10),
                        slots[2],
                      ],
                    );
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class MealSlotCard extends StatelessWidget {
  final MealType mealType;
  final MealEntry? entry;
  final VoidCallback onAddOrEdit;
  final VoidCallback? onDelete;
  final VoidCallback? onOpenRecipe;

  const MealSlotCard({
    required this.mealType,
    required this.entry,
    required this.onAddOrEdit,
    this.onDelete,
    this.onOpenRecipe,
  });

  IconData _iconForMeal(MealType type) {
    switch (type) {
      case MealType.breakfast:
        return Icons.wb_sunny_outlined;
      case MealType.lunch:
        return Icons.light_mode_outlined;
      case MealType.dinner:
        return Icons.nights_stay_outlined;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFFAF8F5),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: entry != null
              ? const Color(0xFFE5C8B0)
              : const Color(0xFFE5DFD7),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(
                _iconForMeal(mealType),
                size: 16,
                color: const Color(0xFFD95D24),
              ),
              const SizedBox(width: 6),
              Text(
                mealType.label,
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                  color: Color(0xFF2B2118),
                ),
              ),
              const Spacer(),
              if (entry != null) ...[
                InkWell(
                  onTap: onAddOrEdit,
                  borderRadius: BorderRadius.circular(6),
                  child: const Padding(
                    padding: EdgeInsets.all(4),
                    child: Icon(
                      Icons.edit_outlined,
                      size: 16,
                      color: Colors.black54,
                    ),
                  ),
                ),
                if (onDelete != null)
                  InkWell(
                    onTap: onDelete,
                    borderRadius: BorderRadius.circular(6),
                    child: const Padding(
                      padding: EdgeInsets.all(4),
                      child: Icon(
                        Icons.close_rounded,
                        size: 16,
                        color: Colors.black45,
                      ),
                    ),
                  ),
              ],
            ],
          ),
          const SizedBox(height: 10),
          if (entry == null)
            OutlinedButton.icon(
              onPressed: onAddOrEdit,
              icon: const Icon(Icons.add_rounded, size: 18),
              label: const Text('메뉴 추가'),
              style: OutlinedButton.styleFrom(
                foregroundColor: const Color(0xFF6B6057),
                side: const BorderSide(color: Color(0xFFD6C7B8)),
                padding: const EdgeInsets.symmetric(vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            )
          else
            InkWell(
              onTap: onOpenRecipe ?? onAddOrEdit,
              borderRadius: BorderRadius.circular(10),
              child: Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  children: [
                    if (entry!.imageUrl != null &&
                        entry!.imageUrl!.isNotEmpty) ...[
                      RecipeImage(
                        url: entry!.imageUrl!,
                        width: 44,
                        height: 44,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      const SizedBox(width: 10),
                    ] else ...[
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: const Color(0xFFFFEFE0),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Icon(
                          Icons.fastfood_outlined,
                          size: 20,
                          color: Color(0xFFD95D24),
                        ),
                      ),
                      const SizedBox(width: 10),
                    ],
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            entry!.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Wrap(
                            spacing: 6,
                            runSpacing: 4,
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: entry!.isCustom
                                      ? const Color(0xFFEAF4EC)
                                      : const Color(0xFFFFEFE0),
                                  borderRadius: BorderRadius.circular(5),
                                ),
                                child: Text(
                                  entry!.isCustom ? '직접 입력' : '저장 레시피',
                                  style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w600,
                                    color: entry!.isCustom
                                        ? const Color(0xFF3E7B58)
                                        : const Color(0xFFD95D24),
                                  ),
                                ),
                              ),
                              if (entry!.calories != null &&
                                  entry!.calories!.isNotEmpty)
                                Text(
                                  '${entry!.calories} kcal',
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: Colors.grey[700],
                                  ),
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class MealEntryDialog extends StatefulWidget {
  final User user;
  final DateTime date;
  final MealType mealType;
  final MealEntry? existing;
  final FirebaseService firebaseService;

  const MealEntryDialog({
    required this.user,
    required this.date,
    required this.mealType,
    required this.existing,
    required this.firebaseService,
  });

  @override
  State<MealEntryDialog> createState() => MealEntryDialogState();
}

class MealEntryDialogState extends State<MealEntryDialog> {
  late bool _useSavedMode;
  final _titleController = TextEditingController();
  final _calController = TextEditingController();
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _useSavedMode = !(widget.existing?.isCustom ?? false);
    if (widget.existing != null && widget.existing!.isCustom) {
      _titleController.text = widget.existing!.title;
      _calController.text = widget.existing!.calories ?? '';
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _calController.dispose();
    super.dispose();
  }

  Future<void> _saveRecipe(Recipe recipe) async {
    setState(() => _isSaving = true);
    try {
      await widget.firebaseService.saveMealEntry(
        uid: widget.user.uid,
        date: widget.date,
        mealType: widget.mealType,
        entry: MealEntry.fromRecipe(recipe),
      );
      if (mounted) Navigator.pop(context);
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _saveCustom() async {
    final title = _titleController.text.trim();
    if (title.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('먹은 메뉴 이름을 입력해 주세요.')),
      );
      return;
    }

    setState(() => _isSaving = true);
    try {
      await widget.firebaseService.saveMealEntry(
        uid: widget.user.uid,
        date: widget.date,
        mealType: widget.mealType,
        entry: MealEntry(
          title: title,
          calories: _calController.text.trim(),
          isCustom: true,
        ),
      );
      if (mounted) Navigator.pop(context);
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(
        '${widget.date.month}월 ${widget.date.day}일 ${widget.mealType.label} 기록',
      ),
      content: SizedBox(
        width: 440,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SegmentedButton<bool>(
              segments: const [
                ButtonSegment<bool>(
                  value: true,
                  label: Text('저장한 레시피'),
                  icon: Icon(Icons.favorite_border, size: 18),
                ),
                ButtonSegment<bool>(
                  value: false,
                  label: Text('직접 입력'),
                  icon: Icon(Icons.edit_outlined, size: 18),
                ),
              ],
              selected: {_useSavedMode},
              onSelectionChanged: (sel) {
                setState(() => _useSavedMode = sel.first);
              },
            ),
            const SizedBox(height: 16),
            if (_useSavedMode)
              SizedBox(
                height: 260,
                child: StreamBuilder<List<Recipe>>(
                  stream: widget.firebaseService.streamBookmarks(widget.user.uid),
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Center(child: CircularProgressIndicator());
                    }
                    final bookmarks = snapshot.data ?? [];
                    if (bookmarks.isEmpty) {
                      return Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Text(
                              '즐겨찾기한 레시피가 없습니다.\n직접 입력 탭에서 메뉴를 기록해 보세요.',
                              textAlign: TextAlign.center,
                              style: TextStyle(color: Colors.black54),
                            ),
                            const SizedBox(height: 12),
                            OutlinedButton(
                              onPressed: () {
                                setState(() => _useSavedMode = false);
                              },
                              child: const Text('직접 입력으로 전환'),
                            ),
                          ],
                        ),
                      );
                    }

                    return ListView.separated(
                      itemCount: bookmarks.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 8),
                      itemBuilder: (context, index) {
                        final recipe = bookmarks[index];
                        return ListTile(
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                            side: const BorderSide(color: Color(0xFFE5DFD7)),
                          ),
                          leading: RecipeImage(
                            url: recipe.displayImageUrl,
                            width: 48,
                            height: 48,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          title: Text(
                            recipe.name,
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                          subtitle: Text(
                            '${recipe.category} · ${recipe.calories} kcal',
                          ),
                          trailing: const Icon(Icons.add_circle_outline),
                          onTap: _isSaving ? null : () => _saveRecipe(recipe),
                        );
                      },
                    );
                  },
                ),
              )
            else ...[
              TextField(
                controller: _titleController,
                decoration: const InputDecoration(
                  labelText: '먹은 메뉴 이름 *',
                  hintText: '예: 제육볶음 정식, 집밥 김치볶음밥',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _calController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: '열량 (kcal, 선택)',
                  hintText: '예: 550',
                  border: OutlineInputBorder(),
                ),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isSaving ? null : () => Navigator.pop(context),
          child: const Text('닫기'),
        ),
        if (!_useSavedMode)
          FilledButton(
            onPressed: _isSaving ? null : _saveCustom,
            child: _isSaving
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Text('저장'),
          ),
      ],
    );
  }
}
