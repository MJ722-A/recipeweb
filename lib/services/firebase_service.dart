import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/recipe.dart';

class FirebaseService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  Stream<User?> get authStateChanges => _auth.authStateChanges();
  User? get currentUser => _auth.currentUser;

  Future<void> signIn({
    required String email,
    required String password,
  }) async {
    await _auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
  }

  Future<void> signUp({
    required String email,
    required String password,
    required String name,
  }) async {
    final trimmedName = name.trim();
    final trimmedEmail = email.trim();

    final credential = await _auth.createUserWithEmailAndPassword(
      email: trimmedEmail,
      password: password,
    );

    final user = credential.user;
    if (user != null) {
      await user.updateDisplayName(trimmedName);
      await _db.collection('users').doc(user.uid).set({
        'uid': user.uid,
        'email': trimmedEmail,
        'name': trimmedName,
        'createdAt': DateTime.now().millisecondsSinceEpoch,
      });
    }
  }

  Future<void> signOut() async {
    await _auth.signOut();
  }

  Future<String> getUserName(User user) async {
    final displayName = user.displayName?.trim() ?? '';
    if (displayName.isNotEmpty) return displayName;

    try {
      final doc = await _db.collection('users').doc(user.uid).get();
      final name = doc.data()?['name']?.toString().trim() ?? '';
      if (name.isNotEmpty) return name;
    } catch (_) {}

    return user.email?.split('@').first ?? '사용자';
  }

  CollectionReference<Map<String, dynamic>> _bookmarkCol(String uid) =>
      _db.collection('users').doc(uid).collection('bookmarks');

  CollectionReference<Map<String, dynamic>> _noteCol(String uid) =>
      _db.collection('users').doc(uid).collection('notes');

  Stream<Set<String>> streamBookmarkIds(String uid) {
    return _bookmarkCol(uid).snapshots().map(
          (snap) => snap.docs.map((d) => d.id).toSet(),
        );
  }

  Stream<List<Recipe>> streamBookmarks(String uid) {
    return _bookmarkCol(uid)
        .orderBy('savedAt', descending: true)
        .snapshots()
        .map((snap) {
      return snap.docs
          .map((d) => d.data()['recipe'])
          .whereType<Map<String, dynamic>>()
          .map(Recipe.fromMap)
          .toList();
    });
  }

  Future<bool> toggleBookmark(String uid, Recipe recipe) async {
    final docRef = _bookmarkCol(uid).doc(recipe.id);
    final doc = await docRef.get();
    if (doc.exists) {
      await docRef.delete();
      return false;
    } else {
      await docRef.set({
        'recipeId': recipe.id,
        'savedAt': DateTime.now().millisecondsSinceEpoch,
        'recipe': recipe.toMap(),
      });
      return true;
    }
  }

  Stream<List<RecipeNote>> streamNotes(String uid) {
    return _noteCol(uid)
        .orderBy('updatedAt', descending: true)
        .snapshots()
        .map((snap) {
      return snap.docs.map((d) => RecipeNote.fromMap(d.data())).toList();
    });
  }

  Future<RecipeNote?> getNote(String uid, String recipeId) async {
    final doc = await _noteCol(uid).doc(recipeId).get();
    if (!doc.exists || doc.data() == null) return null;
    return RecipeNote.fromMap(doc.data()!);
  }

  Future<void> saveNote({
    required String uid,
    required Recipe recipe,
    required int rating,
    required String memo,
  }) async {
    await _noteCol(uid).doc(recipe.id).set({
      'recipeId': recipe.id,
      'recipeName': recipe.name,
      'recipeImageUrl': recipe.displayImageUrl,
      'rating': rating,
      'memo': memo.trim(),
      'updatedAt': DateTime.now().millisecondsSinceEpoch,
      'recipe': recipe.toMap(),
    });
  }

  Future<void> deleteNote(String uid, String recipeId) async {
    await _noteCol(uid).doc(recipeId).delete();
  }

  CollectionReference<Map<String, dynamic>> _mealCol(String uid) =>
      _db.collection('users').doc(uid).collection('meal_logs');

  static String formatDateKey(DateTime date) {
    final y = date.year.toString().padLeft(4, '0');
    final m = date.month.toString().padLeft(2, '0');
    final d = date.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  Stream<Map<String, DailyMealLog>> streamMealLogs(String uid) {
    return _mealCol(uid).snapshots().map((snap) {
      final result = <String, DailyMealLog>{};
      for (final doc in snap.docs) {
        result[doc.id] = DailyMealLog.fromMap(doc.id, doc.data());
      }
      return result;
    });
  }

  Future<void> saveMealEntry({
    required String uid,
    required DateTime date,
    required MealType mealType,
    required MealEntry entry,
  }) async {
    final dateKey = formatDateKey(date);
    await _mealCol(uid).doc(dateKey).set({
      'dateKey': dateKey,
      mealType.key: entry.toMap(),
      'updatedAt': DateTime.now().millisecondsSinceEpoch,
    }, SetOptions(merge: true));
  }

  Future<void> deleteMealEntry({
    required String uid,
    required DateTime date,
    required MealType mealType,
  }) async {
    final dateKey = formatDateKey(date);
    await _mealCol(uid).doc(dateKey).set({
      mealType.key: FieldValue.delete(),
      'updatedAt': DateTime.now().millisecondsSinceEpoch,
    }, SetOptions(merge: true));
  }
}
