import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/auth/auth_provider.dart';

class CreateBlastEventScreen extends ConsumerStatefulWidget {
  final String mineId;
  final String siteId;
  const CreateBlastEventScreen({
    super.key,
    required this.mineId,
    required this.siteId,
  });

  @override
  ConsumerState<CreateBlastEventScreen> createState() =>
      _CreateBlastEventScreenState();
}

class _CreateBlastEventScreenState
    extends ConsumerState<CreateBlastEventScreen> {
  DateTime _blastDate = DateTime.now();
  final _descCtrl = TextEditingController();
  bool _loading = false;

  @override
  void dispose() {
    _descCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() => _loading = true);
    try {
      final dio = ref.read(dioProvider);
      final resp = await dio.post('/blast-events', data: {
        'blast_site_id': widget.siteId,
        'blast_date': _blastDate.toIso8601String().substring(0, 10),
        if (_descCtrl.text.isNotEmpty) 'description': _descCtrl.text,
      });
      final eventId = resp.data['id'] as String;
      if (mounted) context.go('/blast-events/$eventId');
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('New Blast Event')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Blast Date'),
              subtitle: Text(_blastDate.toIso8601String().substring(0, 10)),
              trailing: const Icon(Icons.calendar_today),
              onTap: () async {
                final picked = await showDatePicker(
                  context: context,
                  initialDate: _blastDate,
                  firstDate: DateTime(2020),
                  lastDate: DateTime.now(),
                );
                if (picked != null) setState(() => _blastDate = picked);
              },
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _descCtrl,
              decoration: const InputDecoration(
                labelText: 'Description (optional)',
                border: OutlineInputBorder(),
              ),
              maxLines: 3,
            ),
            const SizedBox(height: 24),
            FilledButton(
              onPressed: _loading ? null : _submit,
              child: _loading
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Create Event'),
            ),
          ],
        ),
      ),
    );
  }
}
