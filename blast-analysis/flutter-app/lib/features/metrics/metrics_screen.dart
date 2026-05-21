import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/auth/auth_provider.dart';
import '../reports/reports_screen.dart';

final fragmentMetricsProvider =
    FutureProvider.autoDispose.family<Map<String, dynamic>?, String>(
  (ref, eventId) async {
    final dio = ref.watch(dioProvider);
    final resp = await dio.get('/blast-events/$eventId/fragment-metrics');
    if (resp.data == null) return null;
    return Map<String, dynamic>.from(resp.data as Map);
  },
);

class MetricsScreen extends ConsumerWidget {
  final String eventId;
  const MetricsScreen({super.key, required this.eventId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final metrics = ref.watch(fragmentMetricsProvider(eventId));
    return Scaffold(
      appBar: AppBar(title: const Text('Fragment Metrics')),
      body: metrics.when(
        data: (data) {
          if (data == null) {
            return const Center(child: Text('No metrics available yet'));
          }
          return _MetricsBody(eventId: eventId, data: data);
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
      ),
    );
  }
}

class _MetricsBody extends StatelessWidget {
  final String eventId;
  final Map<String, dynamic> data;
  const _MetricsBody({required this.eventId, required this.data});

  @override
  Widget build(BuildContext context) {
    final p20 = (data['p20_mm'] as num?)?.toDouble() ?? 0;
    final p50 = (data['p50_mm'] as num?)?.toDouble() ?? 0;
    final p80 = (data['p80_mm'] as num?)?.toDouble() ?? 0;
    final calibMethod = data['calibration_method'] as String? ?? '-';
    final uncertainty = (data['uncertainty_percent'] as num?)?.toDouble();
    final occluded = (data['occluded_fraction'] as num?)?.toDouble();
    final recommendations = data['recommendations'] as List<dynamic>? ?? [];
    final maxVal = [p20, p50, p80, 1.0].reduce((a, b) => a > b ? a : b);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _CalibrationBanner(
            method: calibMethod,
            uncertainty: uncertainty,
          ),
          const SizedBox(height: 20),
          Text('Fragment Size Distribution',
              style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 16),
          _FragmentBar(label: 'P20', valueMm: p20, maxMm: maxVal, color: Colors.green),
          const SizedBox(height: 8),
          _FragmentBar(label: 'P50', valueMm: p50, maxMm: maxVal, color: Colors.orange),
          const SizedBox(height: 8),
          _FragmentBar(label: 'P80', valueMm: p80, maxMm: maxVal, color: Colors.red),
          const SizedBox(height: 20),
          if (occluded != null)
            Text(
              'Occluded fraction: ${(occluded * 100).toStringAsFixed(1)}%',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          const SizedBox(height: 20),
          if (recommendations.isNotEmpty) ...[
            Text('Recommendations',
                style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            ...recommendations.map((r) {
              final rec = r as Map<String, dynamic>;
              return _RecommendationTile(rec: rec);
            }),
            const SizedBox(height: 20),
          ],
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              icon: const Icon(Icons.description),
              label: const Text('View Reports'),
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => ReportsScreen(eventId: eventId),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CalibrationBanner extends StatelessWidget {
  final String method;
  final double? uncertainty;
  const _CalibrationBanner({required this.method, this.uncertainty});

  @override
  Widget build(BuildContext context) {
    final isWarning = method != 'stereo_disparity';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: isWarning
            ? Colors.orange.withValues(alpha: 0.15)
            : Colors.blue.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: isWarning ? Colors.orange : Colors.blue,
          width: 1,
        ),
      ),
      child: Row(
        children: [
          Icon(
            isWarning ? Icons.warning_amber_rounded : Icons.straighten,
            color: isWarning ? Colors.orange : Colors.blue,
            size: 20,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'Calibration: $method'
              '${uncertainty != null ? ' (±${uncertainty!.toStringAsFixed(1)}%)' : ''}',
              style: TextStyle(
                color: isWarning ? Colors.orange[900] : Colors.blue[900],
                fontSize: 13,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FragmentBar extends StatelessWidget {
  final String label;
  final double valueMm;
  final double maxMm;
  final Color color;
  const _FragmentBar({
    required this.label,
    required this.valueMm,
    required this.maxMm,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final fraction = maxMm > 0 ? (valueMm / maxMm).clamp(0.0, 1.0) : 0.0;
    return Row(
      children: [
        SizedBox(
          width: 36,
          child: Text(label,
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Stack(
            children: [
              Container(
                height: 28,
                decoration: BoxDecoration(
                  color: Colors.grey[200],
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              FractionallySizedBox(
                widthFactor: fraction,
                child: Container(
                  height: 28,
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.8),
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
              Positioned.fill(
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Padding(
                    padding: const EdgeInsets.only(left: 8),
                    child: Text(
                      '${valueMm.toStringAsFixed(0)} mm',
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 13,
                        color: Colors.black87,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _RecommendationTile extends StatelessWidget {
  final Map<String, dynamic> rec;
  const _RecommendationTile({required this.rec});

  @override
  Widget build(BuildContext context) {
    final type = rec['type'] as String? ?? 'ok';
    final message = rec['message'] as String? ?? '';
    final (icon, color) = switch (type) {
      'oversize' => (Icons.arrow_upward, Colors.red),
      'undersize' => (Icons.arrow_downward, Colors.orange),
      _ => (Icons.check_circle_outline, Colors.green),
    };
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: Icon(icon, color: color),
        title: Text(message, style: const TextStyle(fontSize: 14)),
      ),
    );
  }
}
