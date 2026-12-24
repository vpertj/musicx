// GD budget gate: at most 3 calls per 10s and 7 per 60s (pure function).
import 'package:flutter_test/flutter_test.dart';
import 'package:musicx/core/plugins/plugin_manager.dart';

void main() {
  final base = DateTime(2026, 12, 24, 12);
  test('empty: allowed', () {
    expect(PluginManager.gdBudgetAllows(<DateTime>[], base), isTrue);
  });

  test('4 in 10s: rejected', () {
    final calls = [
      for (var i = 0; i < 4; i++) base.subtract(const Duration(seconds: 5)),
    ];
    expect(PluginManager.gdBudgetAllows(calls, base), isFalse);
  });

  test('3 fresh in 10s + 1 at 30s ago: allowed', () {
    final calls = [
      ...List.generate(3, (i) => base.subtract(Duration(seconds: 5 + i * 2))),
      base.subtract(const Duration(seconds: 30)),
    ];
    expect(PluginManager.gdBudgetAllows(calls, base), isTrue);
  });

  test('8 in 60s (none in 10s): rejected', () {
    final calls = List.generate(8, (i) => base.subtract(Duration(seconds: 20 + i)));
    expect(PluginManager.gdBudgetAllows(calls, base), isFalse);
  });

  test('stale >60s pruned: allowed', () {
    final calls = List.generate(9, (i) => base.subtract(const Duration(minutes: 2)));
    expect(PluginManager.gdBudgetAllows(calls, base), isTrue);
  });
}
