import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../models/recipe.dart';
import '../services/firebase_service.dart';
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

  List<DateTime> _buildCalendarDays(DateTime month) {
    final firstDay = DateTime(month.year, month.month, 1);
    final leadingDays = firstDay.weekday % 7;
    final gridStart = firstDay.subtract(Duration(days: leadingDays));

    final nextMonth = DateTime(month.year, month.month + 1, 1);
    final daysInMonth = nextMonth.subtract(const Duration(days: 1)).day;
    final totalNeeded = leadingDays + daysInMonth;
    final totalCells = ((totalNeeded + 6) ~/ 7) * 7;

    return List.generate(
      totalCells,
      (index) => gridStart.add(Duration(days: index)),
    );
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
    final calendarDays = _buildCalendarDays(_focusedMonth);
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
                constraints: const BoxConstraints(maxWidth: 960),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Monthly Calendar Card
                    Card(
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          children: [
                            // Month Navigation
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                IconButton(
                                  tooltip: '이전 달',
                                  onPressed: () => _shiftMonth(-1),
                                  icon: const Icon(
                                    Icons.chevron_left_rounded,
                                    color: Color(0xFF9E826C),
                                    size: 28,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Text(
                                  '${_focusedMonth.year}년 ${_focusedMonth.month}월',
                                  style: const TextStyle(
                                    fontSize: 20,
                                    fontWeight: FontWeight.bold,
                                    color: Color(0xFF53483F),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                IconButton(
                                  tooltip: '다음 달',
                                  onPressed: () => _shiftMonth(1),
                                  icon: const Icon(
                                    Icons.chevron_right_rounded,
                                    color: Color(0xFF9E826C),
                                    size: 28,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),

                            // Weekday Headers
                            Row(
                              children: ['일', '월', '화', '수', '목', '금', '토']
                                  .asMap()
                                  .entries
                                  .map((entry) {
                                final idx = entry.key;
                                final label = entry.value;
                                Color color = const Color(0xFF6B6057);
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
                                        fontSize: 13,
                                        color: color,
                                      ),
                                    ),
                                  ),
                                );
                              }).toList(),
                            ),
                            const SizedBox(height: 10),

                            // Monthly 7-column Grid
                            GridView.builder(
                              shrinkWrap: true,
                              physics: const NeverScrollableScrollPhysics(),
                              itemCount: calendarDays.length,
                              gridDelegate:
                                  const SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount: 7,
                                mainAxisSpacing: 6,
                                crossAxisSpacing: 6,
                                childAspectRatio: 1.05,
                              ),
                              itemBuilder: (context, index) {
                                final day = calendarDays[index];
                                final isCurrentMonth =
                                    day.month == _focusedMonth.month;
                                final dayKey =
                                    FirebaseService.formatDateKey(day);
                                final isSelected = dayKey == selectedKey;
                                final isToday = dayKey == todayKey;
                                final log = logsMap[dayKey];
                                final weekdayIdx = day.weekday % 7;

                                Color textColor = const Color(0xFF53483F);
                                if (weekdayIdx == 0) {
                                  textColor = const Color(0xFFE57B6B);
                                } else if (weekdayIdx == 6) {
                                  textColor = const Color(0xFF6CA9D0);
                                }
                                if (!isCurrentMonth) {
                                  textColor = textColor.withValues(alpha: 0.35);
                                }

                                final mealCount = [
                                  log?.breakfast,
                                  log?.lunch,
                                  log?.dinner,
                                ].where((e) => e != null).length;

                                return InkWell(
                                  borderRadius: BorderRadius.circular(12),
                                  onTap: () {
                                    setState(() {
                                      _selectedDate = day;
                                      if (day.month != _focusedMonth.month ||
                                          day.year != _focusedMonth.year) {
                                        _focusedMonth = DateTime(
                                          day.year,
                                          day.month,
                                          1,
                                        );
                                      }
                                    });
                                  },
                                  child: Container(
                                    decoration: BoxDecoration(
                                      color: isSelected
                                          ? const Color(0xFFFFEFE0)
                                          : isToday
                                              ? const Color(0xFFFAF8F5)
                                              : Colors.transparent,
                                      borderRadius: BorderRadius.circular(12),
                                      border: Border.all(
                                        color: isSelected
                                            ? const Color(0xFFD95D24)
                                            : isToday
                                                ? const Color(0xFFD6C7B8)
                                                : Colors.transparent,
                                        width: 1.2,
                                      ),
                                    ),
                                    child: Column(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        Container(
                                          width: 30,
                                          height: 30,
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
                                              fontSize: 14,
                                              fontWeight: isSelected || isToday
                                                  ? FontWeight.bold
                                                  : FontWeight.w500,
                                              color: isSelected
                                                  ? Colors.white
                                                  : textColor,
                                            ),
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        if (mealCount > 0)
                                          Row(
                                            mainAxisAlignment:
                                                MainAxisAlignment.center,
                                            children: List.generate(
                                              mealCount,
                                              (_) => Container(
                                                width: 5,
                                                height: 5,
                                                margin:
                                                    const EdgeInsets.symmetric(
                                                  horizontal: 1.5,
                                                ),
                                                decoration: const BoxDecoration(
                                                  shape: BoxShape.circle,
                                                  color: Color(0xFFD95D24),
                                                ),
                                              ),
                                            ),
                                          )
                                        else
                                          const SizedBox(height: 5),
                                      ],
                                    ),
                                  ),
                                );
                              },
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Selected Date Meal Details
                    Card(
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(18),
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
                                      '${_selectedDate.year}년 ${_selectedDate.month}월 ${_selectedDate.day}일 (${_weekdayLabel(_selectedDate)}) 식단',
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
                            LayoutBuilder(
                              builder: (context, constraints) {
                                final isWide = constraints.maxWidth > 680;
                                final slots = MealType.values.map((type) {
                                  final entry = selectedLog.entryFor(type);
                                  return MealSlotCard(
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
                                  );
                                }).toList();

                                if (isWide) {
                                  return Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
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
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
