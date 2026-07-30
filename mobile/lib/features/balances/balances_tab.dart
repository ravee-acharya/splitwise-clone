import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/models/balance.dart';
import '../../core/models/group.dart';
import '../../core/providers/auth_provider.dart';
import '../../core/providers/data_providers.dart';

class BalancesTab extends ConsumerWidget {
  final String groupId;
  const BalancesTab({super.key, required this.groupId});

  Future<void> _settleUp(BuildContext context, WidgetRef ref, SimplifiedPayment payment, List<GroupMember> members) async {
    String nameFor(String userId) {
      final match = members.where((m) => m.userId == userId);
      return match.isNotEmpty ? match.first.user.name : 'Someone';
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Record payment'),
        content: Text(
          '${nameFor(payment.fromUserId)} pays ${nameFor(payment.toUserId)} '
          '\$${payment.amount.toStringAsFixed(2)}. Mark as settled?',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Confirm')),
        ],
      ),
    );
    if (confirmed != true) return;

    await ref.read(repositoryProvider).recordSettlement(
          groupId: groupId,
          fromUserId: payment.fromUserId,
          toUserId: payment.toUserId,
          amount: payment.amount,
        );
    ref.invalidate(balancesProvider(groupId));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final balancesAsync = ref.watch(balancesProvider(groupId));
    final groupAsync = ref.watch(groupProvider(groupId));

    return RefreshIndicator(
      onRefresh: () async => ref.invalidate(balancesProvider(groupId)),
      child: balancesAsync.when(
        data: (data) {
          final members = groupAsync.value?.members ?? [];
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text('Balances', style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 8),
              ...data.balances.map((b) {
                final isPositive = b.net > 0.005;
                final isZero = b.net.abs() <= 0.005;
                final label = isZero
                    ? 'settled up'
                    : isPositive
                        ? 'is owed \$${b.net.toStringAsFixed(2)}'
                        : 'owes \$${(-b.net).toStringAsFixed(2)}';
                return ListTile(
                  leading: const CircleAvatar(child: Icon(Icons.person)),
                  title: Text(b.name ?? b.userId),
                  trailing: Text(
                    label,
                    style: TextStyle(
                      color: isZero
                          ? null
                          : isPositive
                              ? Colors.green
                              : Colors.red,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                );
              }),
              const Divider(height: 32),
              Text('Settle up', style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 8),
              if (data.simplifiedPayments.isEmpty)
                const Padding(padding: EdgeInsets.all(8), child: Text('Everyone is settled up.'))
              else
                ...data.simplifiedPayments.map((p) {
                  String nameFor(String userId) {
                    final match = members.where((m) => m.userId == userId);
                    return match.isNotEmpty ? match.first.user.name : 'Someone';
                  }

                  return Card(
                    child: ListTile(
                      title: Text('${nameFor(p.fromUserId)} → ${nameFor(p.toUserId)}'),
                      trailing: Text('\$${p.amount.toStringAsFixed(2)}'),
                      onTap: () => _settleUp(context, ref, p, members),
                    ),
                  );
                }),
            ],
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, _) => Center(child: Text('Failed to load balances: $err')),
      ),
    );
  }
}
