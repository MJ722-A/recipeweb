import 'dart:math';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../models/recipe.dart';
import '../services/firebase_service.dart';
import '../widgets/recipe_image.dart';
import '../widgets/weekly_meal_planner.dart';
import 'detail_page.dart';

class MealCalendarPage extends StatefulWidget {
  final User user;

  const MealCalendarPage({super.key, required this.user});

  @override
  State<MealCalendarPage> createState() => _MealCalendarPageState();
}

class _MealCalendarPageState extends State<MealCalendarPage> {
  final _firebaseService = FirebaseService();
  late DateTime _focusedMonth;
  late DateTime _selectedDate;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _selectedDate = DateTime(now.year, now.month, now.day);
    _focusedMonth = DateTime(now.year, now.month, 1);
  }

  void _shiftMonth(int deltaMonths) {
    setState(() {
      _focusedMonth = DateTime(
        _focusedMonth.year,
        _focusedMonth.month + deltaMonths,
        1,
      );
    });
  }

  void _goToToday() {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    setState(() {
      _selectedDate = today;
      _focusedMonth = DateTime(today.year, today.month, 1);
    });
  }

  String _weekdayLabel(DateTime date) {
    const names = ['일', '월', '화', '수', '목', '금', '토'];
    return names[date.weekday % 7];
  }

  /// Returns list of nullable DateTimes aligned to Sunday..Saturday grid.
  /// Leading/trailing slots outside [_focusedMonth] are null (empty cells).
  List<DateTime?> _buildMonthCells(DateTime month) {
    final firstDay = DateTime(month.year, month.month, 1);
    final leadingEmpty = firstDay.weekday % 7;
    final nextMonth = DateTime(month.year, month.month + 1, 1);
    final daysInMonth = nextMonth.subtract(const Duration(days: 1)).day;

    final cells = <DateTime?>[
      for (int i = 0; i < leadingEmpty; i++) null,
      for (int d = 1; d <= daysInMonth; d++) DateTime(month.year, month.month, d),
    ];

    while (cells.length % 7 != 0) {
      cells.add(null);
    }
    return cells;
  }

  /// Picks 1 image URL randomly (seeded per dateKey so UI stays stable across rebuilds)
  /// from the meals logged on that date.
  String? _pickRandomMealImage(String dateKey, DailyMealLog? log) {
    if (log == null) return null;
    final images = [log.breakfast, log.lunch, log.dinner]
        .whereType<MealEntry>()
        .map((e) => e.imageUrl?.trim() ?? '')
        .where((url) => url.isNotEmpty)
        .toList();
    if (images.isEmpty) return null;
    final index = Random(dateKey.hashCode).nextInt(images.length);
    return images[index];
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
    final cells = _buildMonthCells(_focusedMonth);
    final selectedKey = FirebaseService.formatDateKey(_selectedDate);
    final todayKey = FirebaseService.formatDateKey(DateTime.now());

    return Scaffold(
      appBar: AppBar(
        title: const Text('식단 캘린더'),
        actions: [
          TextButton.icon(
            onPressed: _goToToday,
            icon: const Icon(Icons.today_rounded, size: 18),
            label: const Text('오늘'),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: StreamBuilder<Map<String, DailyMealLog>>(
        stream: _firebaseService.streamMealLogs(widget.user.uid),
        builder: (context, snapshot) {
          final logsMap = snapshot.data ?? <String, DailyMealLog>{};
          final selectedLog =
              logsMap[selectedKey] ?? DailyMealLog(dateKey: selectedKey);

          return Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1020),
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final isWide = constraints.maxWidth >= 820;

                    final calendarSection = ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 460),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          // Top Header: Large Month + < [YYYY년 M월] >
                          Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 4,
                              vertical: 6,
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  '${_focusedMonth.month}월',
                                  style: const TextStyle(
                                    fontSize: 28,
                                    fontWeight: FontWeight.w800,
                                    color: Color(0xFF2B2118),
                                  ),
                                ),
                                Row(
                                  children: [
                                    _CircleNavButton(
                                      icon: Icons.chevron_left_rounded,
                                      tooltip: '이전 달',
                                      onTap: () => _shiftMonth(-1),
                                    ),
                                    const SizedBox(width: 8),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 14,
                                        vertical: 7,
                                      ),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFFF3EFEA),
                                        borderRadius: BorderRadius.circular(20),
                                      ),
                                      child: Text(
                                        '${_focusedMonth.year}년 ${_focusedMonth.month}월',
                                        style: const TextStyle(
                                          fontWeight: FontWeight.bold,
                                          fontSize: 13,
                                          color: Color(0xFF2B2118),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    _CircleNavButton(
                                      icon: Icons.chevron_right_rounded,
                                      tooltip: '다음 달',
                                      onTap: () => _shiftMonth(1),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 10),

                          // Rounded White Calendar Card
                          Container(
                            padding: const EdgeInsets.all(18),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(24),
                              boxShadow: const [
                                BoxShadow(
                                  color: Color(0x0D000000),
                                  blurRadius: 16,
                                  offset: Offset(0, 6),
                                ),
                              ],
                            ),
                            child: Column(
                              children: [
                                // Weekday Headers
                                Row(
                                  children: ['일', '월', '화', '수', '목', '금', '토']
                                      .asMap()
                                      .entries
                                      .map((entry) {
                                    final idx = entry.key;
                                    final label = entry.value;
                                    Color color = const Color(0xFF7A726B);
                                    if (idx == 0) {
                                      color = const Color(0xFFE57B6B);
                                    } else if (idx == 6) {
                                      color = const Color(0xFF6CA9D0);
                                    }
                                    return Expanded(
                                      child: Center(
                                        child: Text(
                                          label,
                                          style: TextStyle(
                                            fontWeight: FontWeight.bold,
                                            fontSize: 12,
                                            color: color,
                                          ),
                                        ),
                                      ),
                                    );
                                  }).toList(),
                                ),
                                const SizedBox(height: 12),

                                // 7-Column Tile Grid
                                GridView.builder(
                                  shrinkWrap: true,
                                  physics: const NeverScrollableScrollPhysics(),
                                  itemCount: cells.length,
                                  gridDelegate:
                                      const SliverGridDelegateWithFixedCrossAxisCount(
                                    crossAxisCount: 7,
                                    mainAxisSpacing: 8,
                                    crossAxisSpacing: 8,
                                    childAspectRatio: 0.88,
                                  ),
                                  itemBuilder: (context, index) {
                                    final day = cells[index];
                                    if (day == null) {
                                      return const SizedBox.shrink();
                                    }

                                    final dayKey =
                                        FirebaseService.formatDateKey(day);
                                    final isSelected = dayKey == selectedKey;
                                    final isToday = dayKey == todayKey;
                                    final log = logsMap[dayKey];
                                    final hasAnyMeal = log?.hasAnyMeal ?? false;
                                    final randomImg =
                                        _pickRandomMealImage(dayKey, log);

                                    return _CalendarDayTile(
                                      day: day.day,
                                      isSelected: isSelected,
                                      isToday: isToday,
                                      hasAnyMeal: hasAnyMeal,
                                      imageUrl: randomImg,
                                      onTap: () {
                                        setState(() => _selectedDate = day);
                                      },
                                    );
                                  },
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    );

                    final detailSection = Card(
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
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
                                      '${_selectedDate.month}월 ${_selectedDate.day}일 (${_weekdayLabel(_selectedDate)}) 식단',
                                      style: const TextStyle(
                                        fontSize: 16,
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
                            const SizedBox(height: 14),
                            ...MealType.values.map((type) {
                              final entry = selectedLog.entryFor(type);
                              return Padding(
                                padding: const EdgeInsets.only(bottom: 10),
                                child: MealSlotCard(
                                  mealType: type,
                                  entry: entry,
                                  onAddOrEdit: () =>
                                      _openMealEditor(type, entry),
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
                                ),
                              );
                            }),
                          ],
                        ),
                      ),
                    );

                    if (isWide) {
                      return Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          calendarSection,
                          const SizedBox(width: 24),
                          Expanded(child: detailSection),
                        ],
                      );
                    }
                    return Column(
                      children: [
                        calendarSection,
                        const SizedBox(height: 20),
                        detailSection,
                      ],
                    );
                  },
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _CircleNavButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  const _CircleNavButton({
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: const Color(0xFFF3EFEA),
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: Tooltip(
          message: tooltip,
          child: SizedBox(
            width: 32,
            height: 32,
            child: Icon(icon, size: 20, color: const Color(0xFF53483F)),
          ),
        ),
      ),
    );
  }
}

class _CalendarDayTile extends StatelessWidget {
  final int day;
  final bool isSelected;
  final bool isToday;
  final bool hasAnyMeal;
  final String? imageUrl;
  final VoidCallback onTap;

  const _CalendarDayTile({
    required this.day,
    required this.isSelected,
    required this.isToday,
    required this.hasAnyMeal,
    required this.imageUrl,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final hasImage = imageUrl != null && imageUrl!.isNotEmpty;

    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: hasAnyMeal && !hasImage
              ? const Color(0xFFFFF2E6)
              : const Color(0xFFF7F5F2),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isSelected
                ? const Color(0xFFD95D24)
                : isToday
                    ? const Color(0xFFB59E8C)
                    : Colors.transparent,
            width: isSelected ? 2 : 1.2,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (hasImage)
              Padding(
                padding: const EdgeInsets.all(3),
                child: RecipeImage(
                  url: imageUrl!,
                  fit: BoxFit.cover,
                  borderRadius: BorderRadius.circular(11),
                ),
              )
            else if (hasAnyMeal)
              Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    '$day',
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF2B2118),
                    ),
                  ),
                  const SizedBox(height: 2),
                  const Icon(
                    Icons.fastfood_rounded,
                    size: 16,
                    color: Color(0xFFD95D24),
                  ),
                ],
              )
            else
              Center(
                child: Text(
                  '$day',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: isSelected || isToday
                        ? FontWeight.bold
                        : FontWeight.w600,
                    color: const Color(0xFF2B2118),
                  ),
                ),
              ),
            if (hasImage)
              Positioned(
                top: 4,
                left: 4,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 5,
                    vertical: 1,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.55),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    '$day',
                    style: const TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
