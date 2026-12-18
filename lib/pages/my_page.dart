import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../models/recipe.dart';
import '../services/firebase_service.dart';
import '../widgets/recipe_image.dart';
import '../widgets/weekly_meal_planner.dart';
import 'detail_page.dart';

class MyPage extends StatelessWidget {
  final User user;
  final String userName;

  const MyPage({
    super.key,
    required this.user,
    required this.userName,
  });

  @override
  Widget build(BuildContext context) {
    final firebaseService = FirebaseService();

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('마이페이지'),
        ),
        body: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 960),
            child: NestedScrollView(
              headerSliverBuilder: (context, innerBoxIsScrolled) => [
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // Profile & Calorie Summary
                        StreamBuilder<List<Recipe>>(
                          stream: firebaseService.streamBookmarks(user.uid),
                          builder: (context, bookmarkSnap) {
                            final bookmarks = bookmarkSnap.data ?? [];
                            final avgCalories = bookmarks.isEmpty
                                ? 0
                                : (bookmarks
                                            .map((r) => r.caloriesValue)
                                            .reduce((a, b) => a + b) /
                                        bookmarks.length)
                                    .round();

                            return StreamBuilder<List<RecipeNote>>(
                              stream: firebaseService.streamNotes(user.uid),
                              builder: (context, noteSnap) {
                                final notes = noteSnap.data ?? [];
                                return Card(
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(18),
                                  ),
                                  child: Padding(
                                    padding: const EdgeInsets.all(20),
                                    child: LayoutBuilder(
                                      builder: (context, constraints) {
                                        final isWide =
                                            constraints.maxWidth > 600;
                                        final profile = Row(
                                          children: [
                                            CircleAvatar(
                                              radius: 28,
                                              backgroundColor:
                                                  const Color(0xFFFFEFE0),
                                              child: Text(
                                                userName.isNotEmpty
                                                    ? userName[0]
                                                    : 'U',
                                                style: const TextStyle(
                                                  fontSize: 22,
                                                  fontWeight: FontWeight.bold,
                                                  color: Color(0xFFD95D24),
                                                ),
                                              ),
                                            ),
                                            const SizedBox(width: 14),
                                            Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Text(
                                                  '$userName 님의 레시피 북',
                                                  style: const TextStyle(
                                                    fontSize: 18,
                                                    fontWeight: FontWeight.bold,
                                                  ),
                                                ),
                                                const SizedBox(height: 4),
                                                Text(
                                                  user.email ?? '',
                                                  style: TextStyle(
                                                    color: Colors.grey[600],
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ],
                                        );

                                        final stats = Wrap(
                                          spacing: 12,
                                          runSpacing: 12,
                                          children: [
                                            _StatChip(
                                              icon: Icons.favorite_rounded,
                                              color: Colors.redAccent,
                                              label: '즐겨찾기',
                                              value: '${bookmarks.length}개',
                                            ),
                                            _StatChip(
                                              icon:
                                                  Icons.local_fire_department,
                                              color: const Color(0xFFD95D24),
                                              label: '평균 열량',
                                              value: '$avgCalories kcal',
                                            ),
                                            _StatChip(
                                              icon: Icons.edit_note_rounded,
                                              color: const Color(0xFF3E7B58),
                                              label: '요리 메모',
                                              value: '${notes.length}개',
                                            ),
                                          ],
                                        );

                                        if (isWide) {
                                          return Row(
                                            mainAxisAlignment:
                                                MainAxisAlignment.spaceBetween,
                                            children: [profile, stats],
                                          );
                                        }
                                        return Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            profile,
                                            const SizedBox(height: 16),
                                            stats,
                                          ],
                                        );
                                      },
                                    ),
                                  ),
                                );
                              },
                            );
                          },
                        ),
                        const SizedBox(height: 14),
                        // Weekly Meal Calendar & Breakfast/Lunch/Dinner Planner
                        WeeklyMealPlanner(user: user),
                      ],
                    ),
                  ),
                ),
                SliverPersistentHeader(
                  pinned: true,
                  delegate: _TabBarHeaderDelegate(
                    const TabBar(
                      tabs: [
                        Tab(
                          icon: Icon(Icons.favorite_outline),
                          text: '즐겨찾기 레시피',
                        ),
                        Tab(
                          icon: Icon(Icons.edit_note),
                          text: '내 요리 메모',
                        ),
                      ],
                    ),
                  ),
                ),
              ],
              body: TabBarView(
                children: [
                  _BookmarksTab(
                    user: user,
                    firebaseService: firebaseService,
                  ),
                  _NotesTab(
                    user: user,
                    firebaseService: firebaseService,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _TabBarHeaderDelegate extends SliverPersistentHeaderDelegate {
  final TabBar tabBar;

  const _TabBarHeaderDelegate(this.tabBar);

  @override
  double get minExtent => tabBar.preferredSize.height;

  @override
  double get maxExtent => tabBar.preferredSize.height;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    return Container(
      color: const Color(0xFFFAF8F5),
      child: tabBar,
    );
  }

  @override
  bool shouldRebuild(_TabBarHeaderDelegate oldDelegate) => false;
}

class _StatChip extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String label;
  final String value;

  const _StatChip({
    required this.icon,
    required this.color,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                label,
                style: TextStyle(fontSize: 11, color: Colors.grey[700]),
              ),
              Text(
                value,
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _BookmarksTab extends StatelessWidget {
  final User user;
  final FirebaseService firebaseService;

  const _BookmarksTab({
    required this.user,
    required this.firebaseService,
  });

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<Recipe>>(
      stream: firebaseService.streamBookmarks(user.uid),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return Center(
            child: Text('불러오기 오류: ${snapshot.error}'),
          );
        }
        final bookmarks = snapshot.data ?? [];
        if (bookmarks.isEmpty) {
          return const Center(
            child: Text(
              '아직 즐겨찾기한 레시피가 없습니다.\n마음에 드는 레시피에 하트를 눌러보세요!',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.black54, fontSize: 15),
            ),
          );
        }

        return ListView.separated(
          padding: const EdgeInsets.all(20),
          itemCount: bookmarks.length,
          separatorBuilder: (_, _) => const SizedBox(height: 12),
          itemBuilder: (context, index) {
            final recipe = bookmarks[index];
            return Card(
              clipBehavior: Clip.antiAlias,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
              child: ListTile(
                contentPadding: const EdgeInsets.all(12),
                leading: RecipeImage(
                  url: recipe.displayImageUrl,
                  width: 72,
                  height: 72,
                  borderRadius: BorderRadius.circular(10),
                ),
                title: Text(
                  recipe.name,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                subtitle: Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                    '${recipe.category} · ${recipe.way} · ${recipe.calories} kcal',
                  ),
                ),
                trailing: IconButton(
                  tooltip: '즐겨찾기 삭제',
                  icon: const Icon(Icons.favorite, color: Colors.redAccent),
                  onPressed: () {
                    firebaseService.toggleBookmark(user.uid, recipe);
                  },
                ),
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => DetailPage(recipe: recipe, user: user),
                    ),
                  );
                },
              ),
            );
          },
        );
      },
    );
  }
}

class _NotesTab extends StatelessWidget {
  final User user;
  final FirebaseService firebaseService;

  const _NotesTab({
    required this.user,
    required this.firebaseService,
  });

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<RecipeNote>>(
      stream: firebaseService.streamNotes(user.uid),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return Center(
            child: Text('불러오기 오류: ${snapshot.error}'),
          );
        }
        final notes = snapshot.data ?? [];
        if (notes.isEmpty) {
          return const Center(
            child: Text(
              '작성한 요리 메모가 없습니다.\n레시피 상세 페이지에서 한줄 메모를 남겨보세요!',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.black54, fontSize: 15),
            ),
          );
        }

        return ListView.separated(
          padding: const EdgeInsets.all(20),
          itemCount: notes.length,
          separatorBuilder: (_, _) => const SizedBox(height: 12),
          itemBuilder: (context, index) {
            final note = notes[index];
            final dateStr =
                '${note.updatedAt.year}.${note.updatedAt.month.toString().padLeft(2, '0')}.${note.updatedAt.day.toString().padLeft(2, '0')}';

            return Card(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
              child: ListTile(
                contentPadding: const EdgeInsets.all(14),
                leading: RecipeImage(
                  url: note.recipeImageUrl,
                  width: 64,
                  height: 64,
                  borderRadius: BorderRadius.circular(10),
                ),
                title: Row(
                  children: [
                    Expanded(
                      child: Text(
                        note.recipeName,
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.star_rounded,
                          color: Colors.amber[700],
                          size: 18,
                        ),
                        const SizedBox(width: 2),
                        Text(
                          '${note.rating}',
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                      ],
                    ),
                  ],
                ),
                subtitle: Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        note.memo,
                        style: const TextStyle(color: Colors.black87),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        dateStr,
                        style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                      ),
                    ],
                  ),
                ),
                trailing: IconButton(
                  tooltip: '메모 삭제',
                  icon: const Icon(Icons.delete_outline),
                  onPressed: () {
                    firebaseService.deleteNote(user.uid, note.recipeId);
                  },
                ),
                onTap: note.recipe == null
                    ? null
                    : () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => DetailPage(
                              recipe: note.recipe!,
                              user: user,
                            ),
                          ),
                        );
                      },
              ),
            );
          },
        );
      },
    );
  }
}
