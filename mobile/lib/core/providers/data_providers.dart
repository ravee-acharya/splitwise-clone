import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/group.dart';
import '../models/expense.dart';
import '../models/balance.dart';
import 'auth_provider.dart';

final groupsProvider = FutureProvider.autoDispose<List<Group>>((ref) {
  return ref.watch(repositoryProvider).listGroups();
});

final groupProvider = FutureProvider.autoDispose.family<Group, String>((ref, groupId) {
  return ref.watch(repositoryProvider).getGroup(groupId);
});

final expensesProvider = FutureProvider.autoDispose.family<List<Expense>, String>((ref, groupId) {
  return ref.watch(repositoryProvider).listExpenses(groupId);
});

final balancesProvider = FutureProvider.autoDispose.family<GroupBalances, String>((ref, groupId) {
  return ref.watch(repositoryProvider).getBalances(groupId);
});
