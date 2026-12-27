import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

const String _kBookChargesKey = 'bds_book_charges';

/// A book charge configured for a specific class.
class BookCharge {
  const BookCharge({
    required this.className,
    this.classCode = '',
    required this.booksCharge,
    this.isActive = true,
    this.createdAt,
  });

  factory BookCharge.fromJson(Map<String, dynamic> j) {
    return BookCharge(
      className: j['className']?.toString() ?? '',
      classCode: j['classCode']?.toString() ?? '',
      booksCharge: (j['booksCharge'] as num?)?.toDouble() ?? 0.0,
      isActive: j['isActive'] as bool? ?? true,
      createdAt: j['createdAt'] != null
          ? DateTime.tryParse(j['createdAt'] as String)
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'className': className,
      'classCode': classCode,
      'booksCharge': booksCharge,
      'isActive': isActive,
      'createdAt': createdAt?.toIso8601String(),
    };
  }

  final String className;
  final String classCode;
  final double booksCharge;
  final bool isActive;
  final DateTime? createdAt;
}

/// Repository for managing class-wise book charges. Data persists via
/// [shared_preferences] so charges survive app restarts.
class BooksRepository {
  BooksRepository() : _prefs = null;

  BooksRepository.withPrefs(SharedPreferences prefs) : _prefs = prefs;

  final SharedPreferences? _prefs;
  final List<BookCharge> _charges = [];
  bool _loaded = false;

  Future<SharedPreferences> _getPrefs() async {
    if (_prefs != null) return _prefs;
    return SharedPreferences.getInstance();
  }

  Future<void> _load() async {
    if (_loaded) return;
    _loaded = true;
    final prefs = await _getPrefs();
    final raw = prefs.getString(_kBookChargesKey);
    if (raw == null || raw.isEmpty) return;
    try {
      final list = jsonDecode(raw) as List<dynamic>;
      _charges
        ..clear()
        ..addAll(
          list.map((e) => BookCharge.fromJson(e as Map<String, dynamic>)),
        );
    } catch (_) {
      // Corrupt cache — start fresh.
    }
  }

  Future<void> _save() async {
    final prefs = await _getPrefs();
    final raw = jsonEncode(_charges.map((c) => c.toJson()).toList());
    await prefs.setString(_kBookChargesKey, raw);
  }

  List<BookCharge> get charges => List.unmodifiable(_charges);

  Future<List<BookCharge>> fetchCharges() async {
    await _load();
    return List<BookCharge>.from(_charges);
  }

  /// Returns true if the charge was added, false if a duplicate class exists.
  Future<bool> addCharge(BookCharge charge) async {
    await _load();
    final exists = _charges.any(
      (c) => c.className.toLowerCase() == charge.className.toLowerCase(),
    );
    if (exists) return false;
    _charges.add(charge);
    await _save();
    return true;
  }

  Future<bool> updateCharge(String className, BookCharge updated) async {
    await _load();
    final idx = _charges.indexWhere(
      (c) => c.className.toLowerCase() == className.toLowerCase(),
    );
    if (idx < 0) return false;
    final existingClassNameLower = _charges[idx].className.toLowerCase();
    final newClassNameLower = updated.className.toLowerCase();
    if (existingClassNameLower != newClassNameLower &&
        _charges.any((c) => c.className.toLowerCase() == newClassNameLower)) {
      return false;
    }
    _charges[idx] = updated;
    await _save();
    return true;
  }

  Future<bool> deleteCharge(String className) async {
    await _load();
    final before = _charges.length;
    _charges.removeWhere(
      (c) => c.className.toLowerCase() == className.toLowerCase(),
    );
    if (_charges.length == before) return false;
    await _save();
    return true;
  }

  double? chargeForClass(String className) {
    final match = _charges.firstWhere(
      (c) => c.className.toLowerCase() == className.toLowerCase(),
      orElse: () => BookCharge(className: '', booksCharge: 0),
    );
    if (match.className.isEmpty) return null;
    return match.booksCharge;
  }
}
