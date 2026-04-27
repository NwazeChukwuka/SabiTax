import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';

class TaxScenarioRecord {
  const TaxScenarioRecord({
    required this.id,
    required this.taxType,
    required this.title,
    required this.assessmentYear,
    required this.regimeKey,
    required this.totalTax,
    required this.payload,
    required this.createdAt,
  });

  final String id;
  final String taxType;
  final String title;
  final int assessmentYear;
  final String regimeKey;
  final double totalTax;
  final Map<String, dynamic> payload;
  final DateTime createdAt;

  factory TaxScenarioRecord.fromMap(Map<String, dynamic> map) {
    return TaxScenarioRecord(
      id: map['id']?.toString() ?? '',
      taxType: map['tax_type']?.toString() ?? 'unknown',
      title: map['title']?.toString() ?? 'Saved scenario',
      assessmentYear:
          (map['assessment_year'] as num?)?.toInt() ?? DateTime.now().year,
      regimeKey: map['regime_key']?.toString() ?? 'auto',
      totalTax: (map['total_tax'] as num?)?.toDouble() ?? 0,
      payload: map['payload'] is Map<String, dynamic>
          ? Map<String, dynamic>.from(map['payload'] as Map<String, dynamic>)
          : const {},
      createdAt: DateTime.tryParse(map['created_at']?.toString() ?? '') ??
          DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'tax_type': taxType,
      'title': title,
      'assessment_year': assessmentYear,
      'regime_key': regimeKey,
      'total_tax': totalTax,
      'payload': payload,
      'created_at': createdAt.toIso8601String(),
    };
  }
}

class TaxScenarioStore extends StateNotifier<List<TaxScenarioRecord>> {
  TaxScenarioStore() : super(const []) {
    _restore();
  }

  static const _boxName = 'tax_scenarios_store';
  static const _itemsKey = 'items';
  Box<dynamic>? _box;

  Future<void> _restore() async {
    _box ??= await Hive.openBox(_boxName);
    final raw = _box!.get(_itemsKey);
    if (raw is! List) return;
    state = raw
        .map((entry) =>
            TaxScenarioRecord.fromMap(Map<String, dynamic>.from(entry as Map)))
        .toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  }

  Future<void> _persist() async {
    _box ??= await Hive.openBox(_boxName);
    await _box!.put(_itemsKey, state.map((item) => item.toMap()).toList());
  }

  Future<void> saveScenario(TaxScenarioRecord record) async {
    state = [record, ...state];
    await _persist();
  }
}

final taxScenarioStoreProvider =
    StateNotifierProvider<TaxScenarioStore, List<TaxScenarioRecord>>(
        (ref) => TaxScenarioStore());
