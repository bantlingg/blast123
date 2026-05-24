import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/auth/auth_provider.dart';
import '../../core/theme/app_theme.dart';

final fragmentMetricsProvider =
    FutureProvider.autoDispose.family<Map<String, dynamic>?, String>(
  (ref, eventId) async {
    final dio = ref.watch(dioProvider);
    final resp = await dio.get('/blast-events/$eventId/fragment-metrics');
    if (resp.data == null) return null;
    // API returns a list of metrics ordered by created_at DESC — take the latest
    final list = resp.data as List<dynamic>?;
    if (list == null || list.isEmpty) return null;
    final latest = Map<String, dynamic>.from(list.first as Map);
    // recommendations is stored as JSONB → comes over the wire as a JSON string;
    // parse it so the widget can iterate it as a List.
    final recsRaw = latest['recommendations'];
    if (recsRaw is String) {
      try {
        latest['recommendations'] = jsonDecode(recsRaw);
      } catch (_) {
        latest['recommendations'] = <dynamic>[];
      }
    }
    return latest;
  },
);

class MetricsScreen extends ConsumerWidget {
  final String eventId;
  const MetricsScreen({super.key, required this.eventId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final metrics = ref.watch(fragmentMetricsProvider(eventId));

    return Scaffold(
      appBar: AppBar(
        title: const Text('Fragment Metrics'),
        actions: [
          IconButton(
            icon: const Icon(Icons.picture_as_pdf_outlined),
            tooltip: 'Reports',
            onPressed: () => context.go('/blast-events/$eventId/reports'),
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: metrics.when(
        data: (data) => data == null
            ? EmptyState(
                icon: Icons.bar_chart_outlined,
                title: 'No metrics yet',
                subtitle: 'Run segmentation to compute\nfragment size distribution',
              )
            : _MetricsBody(eventId: eventId, data: data),
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => ErrorState(
          error: e,
          onRetry: () => ref.invalidate(fragmentMetricsProvider(eventId)),
        ),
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
    final calibMethod  = data['calibration_method'] as String? ?? '-';
    final uncertainty  = (data['uncertainty_percent'] as num?)?.toDouble();
    final occluded     = (data['occluded_fraction'] as num?)?.toDouble();
    final recommendations = data['recommendations'] as List<dynamic>? ?? [];
    final maxVal = [p20, p50, p80, 1.0].reduce((a, b) => a > b ? a : b);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Calibration banner ─────────────────────────────────────────
          _CalibrationBanner(method: calibMethod, uncertainty: uncertainty),
          const SizedBox(height: 20),

          // ── P20 / P50 / P80 stat cards ─────────────────────────────────
          const SectionHeader(title: 'Size distribution'),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                Expanded(child: StatCard(
                  label: 'P20',
                  value: p20.toStringAsFixed(0),
                  unit: 'mm',
                  color: AppColors.success,
                )),
                const SizedBox(width: 10),
                Expanded(child: StatCard(
                  label: 'P50',
                  value: p50.toStringAsFixed(0),
                  unit: 'mm',
                  color: AppColors.warning,
                )),
                const SizedBox(width: 10),
                Expanded(child: StatCard(
                  label: 'P80',
                  value: p80.toStringAsFixed(0),
                  unit: 'mm',
                  color: AppColors.error,
                )),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // ── Fragment bars ──────────────────────────────────────────────
          const SectionHeader(title: 'Distribution chart'),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Column(
              children: [
                _FragmentBar(
                    label: 'P20', valueMm: p20, maxMm: maxVal,
                    color: AppColors.success),
                const SizedBox(height: 10),
                _FragmentBar(
                    label: 'P50', valueMm: p50, maxMm: maxVal,
                    color: AppColors.warning),
                const SizedBox(height: 10),
                _FragmentBar(
                    label: 'P80', valueMm: p80, maxMm: maxVal,
                    color: AppColors.error),
              ],
            ),
          ),

          // ── Occluded fraction ──────────────────────────────────────────
          if (occluded != null) ...[
            const SizedBox(height: 20),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  const Icon(Icons.visibility_off_outlined,
                      size: 15, color: AppColors.textSecondary),
                  const SizedBox(width: 6),
                  Text(
                    'Occluded fraction: ${(occluded * 100).toStringAsFixed(1)}%',
                    style: const TextStyle(
                        fontSize: 12, color: AppColors.textSecondary),
                  ),
                ],
              ),
            ),
          ],

          // ── Recommendations ────────────────────────────────────────────
          if (recommendations.isNotEmpty) ...[
            const SectionHeader(title: 'Recommendations'),
            ...recommendations.map((r) {
              final rec = r as Map<String, dynamic>;
              return Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                child: _RecommendationTile(rec: rec),
              );
            }),
          ],

          const SizedBox(height: 24),

          // ── CTA ────────────────────────────────────────────────────────
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: SizedBox(
              width: double.infinity,
              height: 44,
              child: ElevatedButton.icon(
                icon: const Icon(Icons.picture_as_pdf_outlined, size: 18),
                label: const Text('View Reports'),
                onPressed: () =>
                    context.go('/blast-events/$eventId/reports'),
              ),
            ),
          ),
          const SizedBox(height: 16),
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
    final isWarn = method != 'stereo_disparity';
    final (color, bg) = isWarn
        ? (AppColors.warning, const Color(0xFF2A1E00))
        : (AppColors.secondary, AppColors.secondaryDim);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withValues(alpha: 0.4)),
      ),
      child: Row(
        children: [
          Icon(
            isWarn ? Icons.warning_amber_outlined : Icons.straighten_outlined,
            color: color,
            size: 18,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'Calibration: $method'
              '${uncertainty != null ? ' (±${uncertainty!.toStringAsFixed(1)}%)' : ''}',
              style: TextStyle(color: color, fontSize: 13,
                  fontWeight: FontWeight.w500),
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
    final fraction =
        maxMm > 0 ? (valueMm / maxMm).clamp(0.0, 1.0) : 0.0;

    return Row(
      children: [
        SizedBox(
          width: 32,
          child: Text(label,
              style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 12,
                  color: AppColors.textSecondary)),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Stack(
            children: [
              // Track
              Container(
                height: 32,
                decoration: BoxDecoration(
                  color: AppColors.surfaceAlt,
                  borderRadius: BorderRadius.circular(6),
                ),
              ),
              // Fill
              FractionallySizedBox(
                widthFactor: fraction,
                child: Container(
                  height: 32,
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.25),
                    borderRadius: BorderRadius.circular(6),
                    border: Border(
                      right: BorderSide(color: color, width: 2),
                    ),
                  ),
                ),
              ),
              // Label
              Positioned.fill(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      '${valueMm.toStringAsFixed(0)} mm',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
                        color: color,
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
    final type    = rec['type'] as String? ?? 'ok';
    final message = rec['message'] as String? ?? '';
    final (icon, color, bg) = switch (type) {
      'oversize'  => (Icons.arrow_upward_outlined, AppColors.error,
          const Color(0xFF2A0A0A)),
      'undersize' => (Icons.arrow_downward_outlined, AppColors.warning,
          const Color(0xFF2A1E00)),
      _           => (Icons.check_circle_outline, AppColors.success,
          const Color(0xFF0A2A12)),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          Icon(icon, size: 16, color: color),
          const SizedBox(width: 10),
          Expanded(
            child: Text(message,
                style: TextStyle(fontSize: 13, color: color)),
          ),
        ],
      ),
    );
  }
}
