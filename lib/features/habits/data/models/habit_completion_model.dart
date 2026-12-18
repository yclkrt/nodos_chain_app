/// Bir alışkanlığın belirli bir günkü tamamlama kaydı.
/// SQLite'te `habit_completions` tablosuna karşılık gelir.
class HabitCompletion {
  const HabitCompletion({
    this.id,
    required this.habitId,
    required this.date,
    this.completed = true,
    required this.createdAt,
  });

  final int? id;
  final int habitId;
  final DateTime date;
  final bool completed;
  final DateTime createdAt;

  /// Verilen tarihi SQLite `date` sütunu için standart `YYYY-MM-DD` anahtarına dönüştürür.
  static String formatDateKey(DateTime date) {
    return '${date.year.toString().padLeft(4, '0')}-'
        '${date.month.toString().padLeft(2, '0')}-'
        '${date.day.toString().padLeft(2, '0')}';
  }

  /// Saat bilgisini sıfırlayarak gün bazlı [DateTime] döndürür.
  static DateTime normalizeDate(DateTime date) {
    return DateTime(date.year, date.month, date.day);
  }

  /// Map'den HabitCompletion nesnesine dönüştürür (veritabanından okuma).
  factory HabitCompletion.fromMap(Map<String, dynamic> map) {
    final parsedDate = DateTime.parse(map['date'] as String);
    final rawCreatedAt = map['created_at'] as String?;
    return HabitCompletion(
      id: map['id'] as int?,
      habitId: map['habit_id'] as int,
      date: normalizeDate(parsedDate),
      completed: (map['completed'] as int) == 1,
      createdAt: rawCreatedAt != null
          ? (DateTime.tryParse(rawCreatedAt) ?? DateTime.now())
          : DateTime.now(),
    );
  }

  /// HabitCompletion nesnesini Map'e dönüştürür (veritabanına yazma).
  /// `date` alanı UNIQUE kısıtlaması ve sorgularla uyumlu olması için `YYYY-MM-DD` saklanır.
  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'habit_id': habitId,
      'date': dateKey,
      'completed': completed ? 1 : 0,
      'created_at': createdAt.toIso8601String(),
    };
  }

  /// Sadece "YYYY-MM-DD" kısmını içeren dize (UNIQUE kısıtlaması için).
  String get dateKey => formatDateKey(date);

  HabitCompletion copyWith({
    int? id,
    int? habitId,
    DateTime? date,
    bool? completed,
    DateTime? createdAt,
  }) {
    return HabitCompletion(
      id: id ?? this.id,
      habitId: habitId ?? this.habitId,
      date: date ?? this.date,
      completed: completed ?? this.completed,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is HabitCompletion &&
        other.id == id &&
        other.habitId == habitId &&
        other.dateKey == dateKey &&
        other.completed == completed &&
        other.createdAt == createdAt;
  }

  @override
  int get hashCode {
    return Object.hash(id, habitId, dateKey, completed, createdAt);
  }

  @override
  String toString() {
    return 'HabitCompletion(id: $id, habitId: $habitId, date: $dateKey, completed: $completed)';
  }
}
