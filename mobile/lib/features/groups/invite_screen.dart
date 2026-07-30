import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/providers/auth_provider.dart';
import '../../core/providers/data_providers.dart';

class InviteScreen extends ConsumerStatefulWidget {
  final String groupId;
  const InviteScreen({super.key, required this.groupId});

  @override
  ConsumerState<InviteScreen> createState() => _InviteScreenState();
}

class _InviteScreenState extends ConsumerState<InviteScreen> {
  final _email = TextEditingController();
  bool _sending = false;
  String? _message;

  Future<void> _invite() async {
    if (_email.text.trim().isEmpty) return;
    setState(() {
      _sending = true;
      _message = null;
    });
    try {
      await ref.read(repositoryProvider).inviteToGroup(widget.groupId, _email.text.trim());
      setState(() => _message = 'Invite sent to ${_email.text.trim()}');
      _email.clear();
    } catch (e) {
      setState(() => _message = e.toString());
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final groupAsync = ref.watch(groupProvider(widget.groupId));

    return Scaffold(
      appBar: AppBar(title: const Text('Invite & members')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              controller: _email,
              decoration: const InputDecoration(labelText: 'Invite by email'),
              keyboardType: TextInputType.emailAddress,
            ),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: _sending ? null : _invite,
              child: _sending
                  ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2))
                  : const Text('Send invite'),
            ),
            if (_message != null) ...[
              const SizedBox(height: 12),
              Text(_message!),
            ],
            const SizedBox(height: 24),
            Text('Members', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            Expanded(
              child: groupAsync.when(
                data: (group) => ListView(
                  children: group.members
                      .map((m) => ListTile(
                            leading: const CircleAvatar(child: Icon(Icons.person)),
                            title: Text(m.user.name),
                            subtitle: Text(m.user.email),
                          ))
                      .toList(),
                ),
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (err, _) => Center(child: Text('Failed to load members: $err')),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
