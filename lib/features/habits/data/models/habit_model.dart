import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

/// Bir alışkanlık (habit) varlığı. SQLite'te `habits` tablosuna karşılık gelir.
class Habit {
  const Habit({
    this.id,
    required this.name,
    required this.category,
    required this.iconCode,
    required this.color,
    this.targetDays = 30,
    required this.createdDate,
    this.isActive = true,
  });

  final int? id;
  final String name;
  final String category;
  final int iconCode;
  final int color;
  final int targetDays;
  final DateTime createdDate;
  final bool isActive;

  /// Sabit (const) ikon eşlemesi — release build'de tree-shaking hatası olmaması için.
  static final Map<int, IconData> _iconMap = {
    Icons.favorite_rounded.codePoint: Icons.favorite_rounded,
    Icons.menu_book_rounded.codePoint: Icons.menu_book_rounded,
    Icons.self_improvement_rounded.codePoint: Icons.self_improvement_rounded,
    Icons.code_rounded.codePoint: Icons.code_rounded,
    Icons.fitness_center_rounded.codePoint: Icons.fitness_center_rounded,
    Icons.directions_walk_rounded.codePoint: Icons.directions_walk_rounded,
    Icons.water_drop_rounded.codePoint: Icons.water_drop_rounded,
    Icons.link_rounded.codePoint: Icons.link_rounded,
  };

  /// [iconCode] değerine karşılık gelen güvenli [IconData] nesnesini döndürür.
  IconData get iconData => _iconMap[iconCode] ?? Icons.link_rounded;

  /// Map'den Habit nesnesine dönüştürür (veritabanından okuma).
  factory Habit.fromMap(Map<String, dynamic> map) {
    return Habit(
      id: map['id'] as int?,
      name: map['name'] as String,
      category: map['category'] as String,
      iconCode: map['icon_code'] as int,
      color: map['color'] as int,
      targetDays: map['target_days'] as int? ?? 30,
      createdDate: DateTime.parse(map['created_date'] as String),
      isActive: (map['is_active'] as int) == 1,
    );
  }

  /// Habit nesnesini Map'e dönüştürür (veritabanına yazma).
  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'name': name,
      'category': category,
      'icon_code': iconCode,
      'color': color,
      'target_days': targetDays,
      'created_date': createdDate.toIso8601String(),
      'is_active': isActive ? 1 : 0,
    };
  }

  Habit copyWith({
    int? id,
    String? name,
    String? category,
    int? iconCode,
    int? color,
    int? targetDays,
    DateTime? createdDate,
    bool? isActive,
  }) {
    return Habit(
      id: id ?? this.id,
      name: name ?? this.name,
      category: category ?? this.category,
      iconCode: iconCode ?? this.iconCode,
      color: color ?? this.color,
      targetDays: targetDays ?? this.targetDays,
      createdDate: createdDate ?? this.createdDate,
      isActive: isActive ?? this.isActive,
    );
  }

  /// Kısa tarih dizgesi (örn. "20 Ara").
  String get shortCreatedDate {
    return DateFormat('dd MMM', 'tr_TR').format(createdDate);
  }

  @override
  String toString() {
    return 'Habit(id: $id, name: $name, category: $category, targetDays: $targetDays)';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is Habit &&
        other.id == id &&
        other.name == name &&
        other.category == category &&
        other.iconCode == iconCode &&
        other.color == color &&
        other.targetDays == targetDays &&
        other.createdDate == createdDate &&
        other.isActive == isActive;
  }

  @override
  int get hashCode {
    return Object.hash(
      id,
      name,
      category,
      iconCode,
      color,
      targetDays,
      createdDate,
      isActive,
    );
  }
}
