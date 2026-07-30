import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../core/models/expense.dart';
import '../../core/providers/auth_provider.dart';
import '../../core/providers/data_providers.dart';
import '../balances/balances_tab.dart';

class GroupDetailScreen extends ConsumerWidget {
  final String groupId;
  const GroupDetailScreen({super.key, required this.groupId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final groupAsync = ref.watch(groupProvider(groupId));

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: Text(groupAsync.value?.name ?? 'Group'),
          actions: [
            IconButton(
              icon: const Icon(Icons.person_add_alt),
              onPressed: () => context.push('/groups/$groupId/invite'),
            ),
          ],
          bottom: const TabBar(tabs: [Tab(text: 'Activity'), Tab(text: 'Balances')]),
        ),
        body: TabBarView(
          children: [
            _ActivityTab(groupId: groupId),
            BalancesTab(groupId: groupId),
          ],
        ),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: () => context.push('/groups/$groupId/add-expense'),
          icon: const Icon(Icons.add),
          label: const Text('Add expense'),
        ),
      ),
    );
  }
}

class _ActivityTab extends ConsumerWidget {
  final String groupId;
  const _ActivityTab({required this.groupId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final expensesAsync = ref.watch(expensesProvider(groupId));
    final groupAsync = ref.watch(groupProvider(groupId));

    String nameFor(String userId) {
      final members = groupAsync.value?.members ?? [];
      final match = members.where((m) => m.userId == userId);
      return match.isNotEmpty ? match.first.user.name : 'Someone';
    }

    return RefreshIndicator(
      onRefresh: () async {
        ref.invalidate(expensesProvider(groupId));
        ref.invalidate(balancesProvider(groupId));
      },
      child: expensesAsync.when(
        data: (expenses) {
          if (expenses.isEmpty) {
            return LayoutBuilder(
              builder: (context, constraints) => SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                child: SizedBox(
                  height: constraints.maxHeight,
                  child: const Center(child: Text('No expenses yet.')),
                ),
              ),
            );
          }
          return ListView.builder(
            itemCount: expenses.length,
            itemBuilder: (context, index) {
              final Expense expense = expenses[index];
              return ListTile(
                leading: const CircleAvatar(child: Icon(Icons.receipt_long)),
                title: Text(expense.description),
                subtitle: Text(
                  '${nameFor(expense.paidById)} paid \$${expense.amount.toStringAsFixed(2)} · '
                  '${DateFormat.yMMMd().format(expense.date)}',
                ),
                onLongPress: () async {
                  final confirmed = await showDialog<bool>(
                    context: context,
                    builder: (context) => AlertDialog(
                      title: const Text('Delete expense?'),
                      actions: [
                        TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
                        TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('Delete')),
                      ],
                    ),
                  );
                  if (confirmed == true) {
                    await ref.read(repositoryProvider).deleteExpense(groupId, expense.id);
                    ref.invalidate(expensesProvider(groupId));
                    ref.invalidate(balancesProvider(groupId));
                  }
                },
              );
            },
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, _) => Center(child: Text('Failed to load expenses: $err')),
      ),
    );
  }
}
