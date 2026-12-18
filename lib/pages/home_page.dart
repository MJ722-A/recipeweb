import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../models/recipe.dart';
import '../services/firebase_service.dart';
import '../services/recipe_api_service.dart';
import '../widgets/recipe_image.dart';
import 'detail_page.dart';
import 'my_page.dart';

class HomePage extends StatefulWidget {
  final User user;

  const HomePage({super.key, required this.user});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  static const int _pageSize = 24;

  static const List<String> _fridgeTags = [
    '계란',
    '두부',
    '닭가슴살',
    '김치',
    '돼지고기',
    '양파',
    '감자',
    '대파',
    '시금치',
    '새우',
    '참치',
    '버섯',
  ];

  static const List<String> _categories = [
    '전체',
    '밥',
    '국&찌개',
    '반찬',
    '일품',
    '후식',
  ];

  final _apiService = RecipeApiService();
  final _firebaseService = FirebaseService();
  final _searchController = TextEditingController();

  final List<String> _selectedIngredients = [];
  String _selectedCategory = '전체';
  String _userName = '';

  List<Recipe> _recipes = [];
  int _totalCount = 0;
  int _currentEndIdx = _pageSize;
  bool _isLoading = true;
  bool _isLoadingMore = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _loadUserName();
    _loadRecipes(reset: true);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadUserName() async {
    final name = await _firebaseService.getUserName(widget.user);
    if (mounted) {
      setState(() => _userName = name);
    }
  }

  Future<void> _loadRecipes({bool reset = false}) async {
    if (reset) {
      setState(() {
        _isLoading = true;
        _errorMessage = null;
        _currentEndIdx = _pageSize;
      });
    } else {
      setState(() {
        _isLoadingMore = true;
      });
    }

    final startIdx = reset ? 1 : (_currentEndIdx + 1);
    final endIdx = reset ? _pageSize : (_currentEndIdx + _pageSize);

    try {
      final result = await _apiService.fetchRecipes(
        startIdx: startIdx,
        endIdx: endIdx,
        query: _searchController.text,
        selectedIngredients: _selectedIngredients,
        category: _selectedCategory,
      );

      if (!mounted) return;
      setState(() {
        if (reset) {
          _recipes = result.recipes;
        } else {
          final existingIds = _recipes.map((e) => e.id).toSet();
          for (final r in result.recipes) {
            if (!existingIds.contains(r.id)) {
              _recipes.add(r);
            }
          }
          _currentEndIdx = endIdx;
        }
        _totalCount = result.totalCount;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = e.toString().replaceFirst('Exception: ', '');
      });
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _isLoadingMore = false;
        });
      }
    }
  }

  void _toggleIngredient(String ingredient) {
    setState(() {
      if (_selectedIngredients.contains(ingredient)) {
        _selectedIngredients.remove(ingredient);
      } else {
        _selectedIngredients.add(ingredient);
      }
    });
    _loadRecipes(reset: true);
  }

  void _clearFilters() {
    _searchController.clear();
    setState(() {
      _selectedIngredients.clear();
      _selectedCategory = '전체';
    });
    _loadRecipes(reset: true);
  }

  int _crossAxisCountForWidth(double width) {
    if (width >= 1100) return 4;
    if (width >= 800) return 3;
    if (width >= 520) return 2;
    return 1;
  }

  @override
  Widget build(BuildContext context) {
    final hasMore = _recipes.isNotEmpty &&
        _currentEndIdx < _totalCount &&
        _searchController.text.trim().isEmpty;

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 16,
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: const Color(0xFFFFEFE0),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(
                Icons.kitchen_rounded,
                color: Color(0xFFD95D24),
                size: 22,
              ),
            ),
            const SizedBox(width: 10),
            const Flexible(
              child: Text(
                '냉장고 파먹기 레시피 북',
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
        actions: [
          if (_userName.isNotEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6),
              child: Center(
                child: Text(
                  '$_userName 님',
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                  ),
                ),
              ),
            ),
          TextButton.icon(
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => MyPage(
                    user: widget.user,
                    userName: _userName.isNotEmpty ? _userName : '사용자',
                  ),
                ),
              );
            },
            icon: const Icon(Icons.person_outline),
            label: const Text('마이페이지'),
          ),
          IconButton(
            tooltip: '로그아웃',
            icon: const Icon(Icons.logout_rounded),
            onPressed: () => _firebaseService.signOut(),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: StreamBuilder<Set<String>>(
        stream: _firebaseService.streamBookmarkIds(widget.user.uid),
        builder: (context, bookmarkSnap) {
          final bookmarkIds = bookmarkSnap.data ?? <String>{};

          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1200),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Filter & Search panel
                  Container(
                    margin: const EdgeInsets.fromLTRB(16, 14, 16, 8),
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(18),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x0D000000),
                          blurRadius: 12,
                          offset: Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: TextField(
                                controller: _searchController,
                                decoration: InputDecoration(
                                  hintText: '메뉴명 또는 재료를 검색하세요 (예: 두부, 김치찌개)',
                                  prefixIcon: const Icon(Icons.search),
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  contentPadding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 12,
                                  ),
                                  suffixIcon: _searchController.text.isNotEmpty
                                      ? IconButton(
                                          icon: const Icon(Icons.clear),
                                          onPressed: () {
                                            _searchController.clear();
                                            _loadRecipes(reset: true);
                                          },
                                        )
                                      : null,
                                ),
                                onChanged: (_) => setState(() {}),
                                onSubmitted: (_) => _loadRecipes(reset: true),
                              ),
                            ),
                            const SizedBox(width: 10),
                            FilledButton(
                              onPressed: () => _loadRecipes(reset: true),
                              style: FilledButton.styleFrom(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 20,
                                  vertical: 16,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              child: const Text('검색'),
                            ),
                            if (_selectedIngredients.isNotEmpty ||
                                _selectedCategory != '전체' ||
                                _searchController.text.isNotEmpty) ...[
                              const SizedBox(width: 8),
                              OutlinedButton(
                                onPressed: _clearFilters,
                                style: OutlinedButton.styleFrom(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 16,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                                child: const Text('초기화'),
                              ),
                            ],
                          ],
                        ),
                        const SizedBox(height: 14),
                        Row(
                          children: [
                            const Icon(
                              Icons.sell_outlined,
                              size: 18,
                              color: Color(0xFFD95D24),
                            ),
                            const SizedBox(width: 6),
                            const Text(
                              '냉장고 파먹기 빠른 태그 (중복 선택 가능)',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: _fridgeTags.map((tag) {
                            final selected = _selectedIngredients.contains(tag);
                            return FilterChip(
                              label: Text('#$tag'),
                              selected: selected,
                              backgroundColor: Colors.white,
                              selectedColor: const Color(0xFFD95D24),
                              checkmarkColor: Colors.white,
                              surfaceTintColor: Colors.transparent,
                              elevation: 0,
                              pressElevation: 0,
                              labelStyle: TextStyle(
                                color: selected
                                    ? Colors.white
                                    : const Color(0xFF2B2118),
                                fontWeight: selected
                                    ? FontWeight.w700
                                    : FontWeight.w600,
                                fontSize: 13,
                              ),
                              side: BorderSide(
                                color: selected
                                    ? const Color(0xFFD95D24)
                                    : const Color(0xFFD6C7B8),
                                width: 1.2,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                              onSelected: (_) => _toggleIngredient(tag),
                            );
                          }).toList(),
                        ),
                        const SizedBox(height: 12),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            const Text(
                              '요리 종류:',
                              style: TextStyle(
                                fontWeight: FontWeight.w600,
                                fontSize: 13,
                                color: Color(0xFF2B2118),
                              ),
                            ),
                            ..._categories.map((cat) {
                              final selected = _selectedCategory == cat;
                              return ChoiceChip(
                                label: Text(cat),
                                selected: selected,
                                showCheckmark: false,
                                backgroundColor: Colors.white,
                                selectedColor: const Color(0xFFD95D24),
                                surfaceTintColor: Colors.transparent,
                                elevation: 0,
                                pressElevation: 0,
                                labelStyle: TextStyle(
                                  color: selected
                                      ? Colors.white
                                      : const Color(0xFF2B2118),
                                  fontWeight: selected
                                      ? FontWeight.w700
                                      : FontWeight.w600,
                                  fontSize: 13,
                                ),
                                side: BorderSide(
                                  color: selected
                                      ? const Color(0xFFD95D24)
                                      : const Color(0xFFD6C7B8),
                                  width: 1.2,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                onSelected: (_) {
                                  setState(() => _selectedCategory = cat);
                                  _loadRecipes(reset: true);
                                },
                              );
                            }),
                          ],
                        ),
                      ],
                    ),
                  ),

                  // Status bar
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 6,
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          _selectedIngredients.isEmpty
                              ? '레시피 ${_recipes.length}건 표시'
                              : '선택 재료(${_selectedIngredients.join(', ')}) 포함 레시피 ${_recipes.length}건',
                          style: TextStyle(
                            color: Colors.grey[700],
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        if (_totalCount > 0)
                          Text(
                            '전체 $_totalCount건',
                            style: TextStyle(
                              color: Colors.grey[600],
                              fontSize: 13,
                            ),
                          ),
                      ],
                    ),
                  ),

                  // Content area
                  Expanded(
                    child: _buildBody(bookmarkIds, hasMore),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildBody(Set<String> bookmarkIds, bool hasMore) {
    if (_isLoading) {
      return const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressIndicator(),
            SizedBox(height: 12),
            Text('공공데이터 레시피를 불러오는 중입니다...'),
          ],
        ),
      );
    }

    if (_errorMessage != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.cloud_off_rounded,
                size: 52,
                color: Colors.redAccent,
              ),
              const SizedBox(height: 12),
              Text(
                _errorMessage!,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 15),
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: () => _loadRecipes(reset: true),
                icon: const Icon(Icons.refresh),
                label: const Text('다시 시도'),
              ),
            ],
          ),
        ),
      );
    }

    if (_recipes.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.search_off_rounded,
              size: 56,
              color: Colors.black38,
            ),
            const SizedBox(height: 12),
            const Text(
              '조건에 맞는 레시피를 찾지 못했습니다.',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 8),
            const Text(
              '선택한 재료 태그를 줄이거나 다른 키워드로 검색해 보세요.',
              style: TextStyle(color: Colors.black54),
            ),
            const SizedBox(height: 16),
            OutlinedButton(
              onPressed: _clearFilters,
              child: const Text('필터 초기화'),
            ),
          ],
        ),
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final cols = _crossAxisCountForWidth(constraints.maxWidth);
        return CustomScrollView(
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
              sliver: SliverGrid(
                delegate: SliverChildBuilderDelegate(
                  (context, index) {
                    final recipe = _recipes[index];
                    final isBookmarked = bookmarkIds.contains(recipe.id);
                    return _RecipeCard(
                      recipe: recipe,
                      isBookmarked: isBookmarked,
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => DetailPage(
                              recipe: recipe,
                              user: widget.user,
                            ),
                          ),
                        );
                      },
                      onToggleBookmark: () async {
                        await _firebaseService.toggleBookmark(
                          widget.user.uid,
                          recipe,
                        );
                      },
                    );
                  },
                  childCount: _recipes.length,
                ),
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: cols,
                  mainAxisSpacing: 14,
                  crossAxisSpacing: 14,
                  childAspectRatio: 0.78,
                ),
              ),
            ),
            if (hasMore)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 28),
                  child: Center(
                    child: OutlinedButton.icon(
                      onPressed:
                          _isLoadingMore ? null : () => _loadRecipes(),
                      icon: _isLoadingMore
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.expand_more),
                      label: Text(_isLoadingMore ? '불러오는 중...' : '레시피 더 보기'),
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _RecipeCard extends StatelessWidget {
  final Recipe recipe;
  final bool isBookmarked;
  final VoidCallback onTap;
  final VoidCallback onToggleBookmark;

  const _RecipeCard({
    required this.recipe,
    required this.isBookmarked,
    required this.onTap,
    required this.onToggleBookmark,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      elevation: 2,
      shadowColor: Colors.black12,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              flex: 6,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  RecipeImage(
                    url: recipe.displayImageUrl,
                    fit: BoxFit.cover,
                  ),
                  Positioned(
                    top: 8,
                    right: 8,
                    child: Material(
                      color: Colors.white.withValues(alpha: 0.9),
                      shape: const CircleBorder(),
                      child: IconButton(
                        iconSize: 20,
                        constraints: const BoxConstraints(
                          minWidth: 36,
                          minHeight: 36,
                        ),
                        padding: EdgeInsets.zero,
                        icon: Icon(
                          isBookmarked
                              ? Icons.favorite
                              : Icons.favorite_border,
                          color:
                              isBookmarked ? Colors.redAccent : Colors.black54,
                        ),
                        onPressed: onToggleBookmark,
                      ),
                    ),
                  ),
                  if (recipe.calories.isNotEmpty)
                    Positioned(
                      bottom: 8,
                      left: 8,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.65),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          '${recipe.calories} kcal',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            Expanded(
              flex: 4,
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      recipe.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                      ),
                    ),
                    Row(
                      children: [
                        if (recipe.category.isNotEmpty)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFFFEFE0),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              recipe.category,
                              style: const TextStyle(
                                fontSize: 11,
                                color: Color(0xFFD95D24),
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        const SizedBox(width: 6),
                        if (recipe.way.isNotEmpty)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFEAF4EC),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              recipe.way,
                              style: const TextStyle(
                                fontSize: 11,
                                color: Color(0xFF3E7B58),
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
