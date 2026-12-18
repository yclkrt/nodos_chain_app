import 'package:nodos_chain_app/features/habits/data/models/habit_completion_model.dart';
import 'package:nodos_chain_app/features/habits/data/models/habit_model.dart';

/// Alışkanlık veri erişim arayüzü.
///
/// Uygulama katmanı bu arayüz üzerinden çalışır; gerçek SQLite implementasyonu
/// [HabitRepositoryImpl] sınıfındadır.
abstract class HabitRepository {
  /// Tüm aktif (veya [includeInactive] true ise tüm) alışkanlıkları döndürür.
  Future<List<Habit>> getHabits({bool includeInactive = false});

  /// ID'ye göre tek bir alışkanlık döndürür.
  Future<Habit?> getHabitById(int id);

  /// Yeni bir alışkanlık ekler ve oluşturulan ID'yi döndürür.
  Future<int> insertHabit(Habit habit);

  /// Mevcut bir alışkanlığı günceller.
  Future<int> updateHabit(Habit habit);

  /// Bir alışkanlığı siler (ilişkili tamamlamalar da CASCADE ile silinir).
  Future<int> deleteHabit(int id);

  /// Tüm tamamlama kayıtlarını döndürür.
  Future<List<HabitCompletion>> getAllCompletions();

  /// Belirli bir alışkanlığın tüm tamamlama kayıtlarını döndürür.
  Future<List<HabitCompletion>> getCompletionsForHabit(int habitId);

  /// Belirli bir tarihteki tamamlamaları döndürür.
  Future<List<HabitCompletion>> getCompletionsByDate(DateTime date);

  /// Belirli bir alışkanlık + tarih için tamamlama kaydını döndürür (varsa).
  Future<HabitCompletion?> getCompletion(int habitId, DateTime date);

  /// Bir alışkanlık için bir günkü tamamlamayı ekler veya günceller (upsert).
  Future<int> upsertCompletion(HabitCompletion completion);

  /// Belirli bir günkü tamamlama kaydını tersine çevirir (tamamlandı <-> tamamlanmadı).
  Future<void> toggleCompletion(int habitId, DateTime date);

  /// Bir alışkanlık için bir günkü tamamlamayı siler.
  Future<int> deleteCompletion(int habitId, DateTime date);

  /// Tüm aktif alışkanlıkları veritabanı değişikliklerinde otomatik yayınlayan akış.
  Stream<List<Habit>> watchHabits();

  /// Tüm tamamlama kayıtlarını veritabanı değişikliklerinde otomatik yayınlayan akış.
  Stream<List<HabitCompletion>> watchAllCompletions();

  /// Belirli bir alışkanlığın tamamlama geçmişini dinleyen akış.
  Stream<List<HabitCompletion>> watchCompletionsForHabit(int habitId);

  /// Açık stream kaynaklarını temizler.
  void dispose();
}
