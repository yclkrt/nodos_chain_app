import 'package:flutter_test/flutter_test.dart';
import 'package:nodos_chain_app/features/habits/data/models/habit_completion_model.dart';
import 'package:nodos_chain_app/features/habits/data/models/habit_model.dart';
import 'package:nodos_chain_app/features/habits/data/providers/habit_providers.dart';

void main() {
  group('Habit model tests', () {
    test('toMap and fromMap preserve fields', () {
      final created = DateTime(2026, 12, 19);
      final habit = Habit(
        id: 1,
        name: 'Sabah Yürüyüşü',
        category: 'Sağlık',
        iconCode: 0xe3af,
        color: 0xFF1ABC9C,
        targetDays: 21,
        createdDate: created,
        isActive: true,
      );

      final restored = Habit.fromMap(habit.toMap());
      expect(restored, equals(habit));
    });
  });

  group('HabitCompletion model tests', () {
    test('toMap stores date in YYYY-MM-DD format', () {
      final completion = HabitCompletion(
        habitId: 2,
        date: DateTime(2026, 12, 19, 14, 35),
        completed: true,
        createdAt: DateTime(2026, 12, 19, 14, 35),
      );

      final map = completion.toMap();
      expect(map['date'], '2026-12-19');
      expect(map.containsKey('id'), isFalse);
      expect(map['completed'], 1);
    });
  });

  group('HabitChainCalculator tests', () {
    test('currentStreak keeps streak active when today is not yet completed', () {
      final refDate = DateTime(2026, 12, 19);
      final completed = {'2026-12-16', '2026-12-17', '2026-12-18'};

      expect(
        HabitChainCalculator.currentStreak(completed, reference: refDate),
        3,
      );
    });

    test('currentStreak returns 0 when both today and yesterday are missed', () {
      final refDate = DateTime(2026, 12, 19);
      final completed = {'2026-12-15', '2026-12-16', '2026-12-17'};

      expect(
        HabitChainCalculator.currentStreak(completed, reference: refDate),
        0,
      );
    });

    test('longestStreak finds best consecutive chain across gaps', () {
      final completed = {
        '2026-12-01',
        '2026-12-02',
        '2026-12-05',
        '2026-12-06',
        '2026-12-07',
        '2026-12-08',
        '2026-12-12',
      };

      expect(HabitChainCalculator.longestStreak(completed), 4);
    });

    test('isChainBroken returns true when yesterday was missed (even 1 day)', () {
      final created = DateTime(2026, 12, 20);
      final today = DateTime(2026, 12, 26);
      // Completed 20..24, missed 25th, 26th not done yet
      final completed = {
        '2026-12-20',
        '2026-12-21',
        '2026-12-22',
        '2026-12-23',
        '2026-12-24',
      };

      expect(
        HabitChainCalculator.isChainBroken(
          completedKeys: completed,
          createdDate: created,
          reference: today,
        ),
        isTrue,
      );
      expect(
        HabitChainCalculator.currentStreak(completed, reference: today),
        0,
      );
      expect(
        HabitChainCalculator.missedDates(
          completedKeys: completed,
          createdDate: created,
          reference: today,
        ),
        [DateTime(2026, 12, 25)],
      );
    });

    test('completing today after a broken day restarts chain from 1', () {
      final created = DateTime(2026, 12, 20);
      final today = DateTime(2026, 12, 26);
      final completed = {
        '2026-12-20',
        '2026-12-21',
        '2026-12-22',
        '2026-12-23',
        '2026-12-24',
        '2026-12-26', // missed 25th, restarted on 26th
      };

      expect(
        HabitChainCalculator.isChainBroken(
          completedKeys: completed,
          createdDate: created,
          reference: today,
        ),
        isFalse,
      );
      expect(
        HabitChainCalculator.currentStreak(completed, reference: today),
        1,
      );
      expect(HabitChainCalculator.longestStreak(completed), 5);
    });

    test('newly created habit today is pending, not broken', () {
      final today = DateTime(2026, 12, 26);
      expect(
        HabitChainCalculator.isChainBroken(
          completedKeys: const {},
          createdDate: today,
          reference: today,
        ),
        isFalse,
      );
      expect(
        HabitChainCalculator.resolveStatus(
          currentStreak: 0,
          targetDays: 30,
          isBroken: false,
        ),
        ChainStatus.pending,
      );
    });
  });
}
