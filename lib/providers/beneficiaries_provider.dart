import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/database/db_helper.dart';
import '../models/beneficiary.dart';

class BeneficiariesNotifier extends StateNotifier<List<Beneficiary>> {
  BeneficiariesNotifier() : super([]) {
    refresh();
  }

  Future<void> refresh() async {
    state = await DbHelper.instance.getBeneficiaries();
  }

  Future<Beneficiary> add(Beneficiary beneficiary) async {
    final id = await DbHelper.instance.insertBeneficiary(beneficiary);
    final created = beneficiary.copyWith(id: id);
    state = [...state, created];
    return created;
  }

  Future<void> update(Beneficiary beneficiary) async {
    await DbHelper.instance.updateBeneficiary(beneficiary);
    state = [
      for (final item in state) item.id == beneficiary.id ? beneficiary : item,
    ];
  }

  Future<void> remove(int id) async {
    await DbHelper.instance.deleteBeneficiary(id);
    state = state.where((item) => item.id != id).toList();
  }
}

final beneficiariesProvider =
    StateNotifierProvider<BeneficiariesNotifier, List<Beneficiary>>(
  (ref) => BeneficiariesNotifier(),
);
