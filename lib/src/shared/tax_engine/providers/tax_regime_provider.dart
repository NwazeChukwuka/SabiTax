import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';

enum RegimeSelection { auto, legacy, nta2025 }

class TaxRegimeState {
  final int assessmentYear;
  final RegimeSelection regimeSelection;

  const TaxRegimeState({
    required this.assessmentYear,
    required this.regimeSelection,
  });

  TaxRegimeState copyWith({
    int? assessmentYear,
    RegimeSelection? regimeSelection,
  }) {
    return TaxRegimeState(
      assessmentYear: assessmentYear ?? this.assessmentYear,
      regimeSelection: regimeSelection ?? this.regimeSelection,
    );
  }

  String get regimeKey {
    switch (regimeSelection) {
      case RegimeSelection.legacy:
        return 'legacy';
      case RegimeSelection.nta2025:
        return 'nta_2025';
      case RegimeSelection.auto:
        return 'auto';
    }
  }
}

class TaxRegimeNotifier extends Notifier<TaxRegimeState> {
  static const _boxName = 'tax_engine_prefs';
  static const _yearKey = 'assessment_year';
  static const _selectionKey = 'regime_selection';

  Box<dynamic>? _box;

  @override
  TaxRegimeState build() {
    final currentYear = DateTime.now().year;
    _restoreState();
    return TaxRegimeState(
      assessmentYear: currentYear,
      regimeSelection: RegimeSelection.auto,
    );
  }

  Future<void> _restoreState() async {
    _box ??= await Hive.openBox(_boxName);
    final persistedYear = _box!.get(_yearKey) as int?;
    final persistedSelection = _box!.get(_selectionKey) as String?;

    if (persistedYear == null && persistedSelection == null) {
      return;
    }

    final selection = RegimeSelection.values.firstWhere(
      (candidate) => candidate.name == persistedSelection,
      orElse: () => RegimeSelection.auto,
    );

    state = state.copyWith(
      assessmentYear: persistedYear ?? state.assessmentYear,
      regimeSelection: selection,
    );
  }

  Future<void> _persist() async {
    _box ??= await Hive.openBox(_boxName);
    await _box!.put(_yearKey, state.assessmentYear);
    await _box!.put(_selectionKey, state.regimeSelection.name);
  }

  Future<void> setAssessmentYear(int year) async {
    state = state.copyWith(assessmentYear: year);
    await _persist();
  }

  Future<void> setRegimeSelection(RegimeSelection selection) async {
    state = state.copyWith(regimeSelection: selection);
    await _persist();
  }
}

final taxRegimeProvider =
    NotifierProvider<TaxRegimeNotifier, TaxRegimeState>(TaxRegimeNotifier.new);
