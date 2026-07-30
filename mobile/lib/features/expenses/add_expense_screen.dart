import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/models/expense.dart';
import '../../core/models/group.dart';
import '../../core/providers/auth_provider.dart';
import '../../core/providers/data_providers.dart';

class AddExpenseScreen extends ConsumerStatefulWidget {
  final String groupId;
  const AddExpenseScreen({super.key, required this.groupId});

  @override
  ConsumerState<AddExpenseScreen> createState() => _AddExpenseScreenState();
}

class _AddExpenseScreenState extends ConsumerState<AddExpenseScreen> {
  final _formKey = GlobalKey<FormState>();
  final _description = TextEditingController();
  final _amount = TextEditingController();
  SplitType _splitType = SplitType.equal;
  String? _paidById;
  final Set<String> _selectedParticipants = {};
  final Map<String, TextEditingController> _valueControllers = {};
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _description.dispose();
    _amount.dispose();
    for (final c in _valueControllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  void _ensureControllersFor(List<GroupMember> members) {
    for (final m in members) {
      _valueControllers.putIfAbsent(m.userId, () => TextEditingController());
    }
  }

  double get _totalAmount => double.tryParse(_amount.text) ?? 0;

  Future<void> _submit(List<GroupMember> members) async {
    if (!_formKey.currentState!.validate()) return;
    if (_paidById == null) {
      setState(() => _error = 'Choose who paid');
      return;
    }
    if (_selectedParticipants.isEmpty) {
      setState(() => _error = 'Select at least one participant');
      return;
    }

    final participants = _selectedParticipants.map((userId) {
      final valueText = _valueControllers[userId]?.text;
      final value = _splitType == SplitType.equal ? null : double.tryParse(valueText ?? '');
      return {'userId': userId, if (value != null) 'value': value};
    }).toList();

    setState(() {
      _saving = true;
      _error = null;
    });

    try {
      await ref.read(repositoryProvider).createExpense(
            groupId: widget.groupId,
            description: _description.text.trim(),
            amount: _totalAmount,
            paidById: _paidById!,
            splitType: _splitType,
            participants: participants,
          );
      ref.invalidate(expensesProvider(widget.groupId));
      ref.invalidate(balancesProvider(widget.groupId));
      if (mounted) Navigator.pop(context);
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final groupAsync = ref.watch(groupProvider(widget.groupId));

    return Scaffold(
      appBar: AppBar(title: const Text('Add expense')),
      body: groupAsync.when(
        data: (group) {
          _ensureControllersFor(group.members);
          if (_selectedParticipants.isEmpty) {
            _selectedParticipants.addAll(group.members.map((m) => m.userId));
          }
          _paidById ??= group.members.isNotEmpty ? group.members.first.userId : null;

          return Form(
            key: _formKey,
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                TextFormField(
                  controller: _description,
                  decoration: const InputDecoration(labelText: 'Description'),
                  validator: (v) => v == null || v.isEmpty ? 'Required' : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _amount,
                  decoration: const InputDecoration(labelText: 'Amount', prefixText: '\$ '),
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  onChanged: (_) => setState(() {}),
                  validator: (v) {
                    final n = double.tryParse(v ?? '');
                    return n == null || n <= 0 ? 'Enter a valid amount' : null;
                  },
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  value: _paidById,
                  decoration: const InputDecoration(labelText: 'Paid by'),
                  items: group.members
                      .map((m) => DropdownMenuItem(value: m.userId, child: Text(m.user.name)))
                      .toList(),
                  onChanged: (v) => setState(() => _paidById = v),
                ),
                const SizedBox(height: 12),
                SegmentedButton<SplitType>(
                  segments: const [
                    ButtonSegment(value: SplitType.equal, label: Text('Equal')),
                    ButtonSegment(value: SplitType.exact, label: Text('Exact')),
                    ButtonSegment(value: SplitType.percent, label: Text('Percent')),
                  ],
                  selected: {_splitType},
                  onSelectionChanged: (s) => setState(() => _splitType = s.first),
                ),
                const SizedBox(height: 16),
                Text('Split between', style: Theme.of(context).textTheme.titleMedium),
                ...group.members.map((m) {
                  final selected = _selectedParticipants.contains(m.userId);
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(
                      children: [
                        Checkbox(
                          value: selected,
                          onChanged: (v) => setState(() {
                            if (v == true) {
                              _selectedParticipants.add(m.userId);
                            } else {
                              _selectedParticipants.remove(m.userId);
                            }
                          }),
                        ),
                        Expanded(child: Text(m.user.name)),
                        if (_splitType != SplitType.equal && selected)
                          SizedBox(
                            width: 100,
                            child: TextFormField(
                              controller: _valueControllers[m.userId],
                              keyboardType: const TextInputType.numberWithOptions(decimal: true),
                              decoration: InputDecoration(
                                labelText: _splitType == SplitType.exact ? '\$' : '%',
                                isDense: true,
                              ),
                            ),
                          ),
                      ],
                    ),
                  );
                }),
                if (_error != null) ...[
                  const SizedBox(height: 12),
                  Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
                ],
                const SizedBox(height: 24),
                FilledButton(
                  onPressed: _saving ? null : () => _submit(group.members),
                  child: _saving
                      ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2))
                      : const Text('Save expense'),
                ),
              ],
            ),
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, _) => Center(child: Text('Failed to load group: $err')),
      ),
    );
  }
}
