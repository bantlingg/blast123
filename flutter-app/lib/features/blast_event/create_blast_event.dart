import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/auth/auth_provider.dart';
import '../../core/theme/app_theme.dart';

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
  String? _errorMessage;

  @override
  void dispose() {
    _descCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() {
      _loading = true;
      _errorMessage = null;
    });
    try {
      final dio = ref.read(dioProvider);
      final resp = await dio.post('/blast-events', data: {
        'blast_site_id': widget.siteId,
        'blast_date': _blastDate.toIso8601String().substring(0, 10),
        if (_descCtrl.text.trim().isNotEmpty)
          'description': _descCtrl.text.trim(),
      });
      final eventId = resp.data['id'] as String;
      if (mounted) context.go('/blast-events/$eventId');
    } catch (e) {
      if (mounted) {
        setState(() => _errorMessage = e.toString());
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  String _formatDate(DateTime dt) =>
      '${dt.day.toString().padLeft(2, '0')}.${dt.month.toString().padLeft(2, '0')}.${dt.year}';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('New Blast Event')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // ── Error banner ────────────────────────────────────────────
            if (_errorMessage != null) ...[
              Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 12, vertical: 10),
                decoration: BoxDecoration(
                  color: const Color(0xFF2A0A0A),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                      color: AppColors.error.withValues(alpha: 0.4)),
                ),
                child: Text(
                  _errorMessage!,
                  style:
                      const TextStyle(fontSize: 12, color: AppColors.error),
                  maxLines: 3,
                ),
              ),
              const SizedBox(height: 16),
            ],

            // ── Date picker ─────────────────────────────────────────────
            Container(
              decoration: BoxDecoration(
                color: AppColors.surfaceAlt,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: AppColors.outline),
              ),
              child: ListTile(
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                leading: const Icon(Icons.calendar_today_outlined,
                    size: 18, color: AppColors.textSecondary),
                title: const Text('Blast Date',
                    style: TextStyle(
                        fontSize: 12, color: AppColors.textSecondary)),
                subtitle: Text(
                  _formatDate(_blastDate),
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
                trailing: const Icon(Icons.edit_outlined,
                    size: 16, color: AppColors.textSecondary),
                onTap: () async {
                  final picked = await showDatePicker(
                    context: context,
                    initialDate: _blastDate,
                    firstDate: DateTime(2020),
                    lastDate: DateTime.now(),
                  );
                  if (picked != null && mounted) {
                    setState(() => _blastDate = picked);
                  }
                },
              ),
            ),

            const SizedBox(height: 16),

            // ── Description ─────────────────────────────────────────────
            TextField(
              controller: _descCtrl,
              decoration: const InputDecoration(
                labelText: 'Description (optional)',
                hintText: 'Additional notes about this blast event',
              ),
              maxLines: 3,
            ),

            const SizedBox(height: 24),

            // ── Submit ──────────────────────────────────────────────────
            FilledButton(
              onPressed: _loading ? null : _submit,
              child: _loading
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: Colors.white),
                    )
                  : const Text('Create Event'),
            ),
          ],
        ),
      ),
    );
  }
}
