import 'package:fl_chart/fl_chart.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';
import '../types/ai_module.dart';
import '../types/analysis_models.dart';

/// Five-segment ICDR grade bar (Grades 0–4) matching the clinical report card.
class GradeIndicatorBar extends StatelessWidget {
  const GradeIndicatorBar({
    super.key,
    required this.grade,
  });

  final int grade;

  @override
  Widget build(BuildContext context) {
    final clamped = grade.clamp(0, 4);
    const segmentColors = [
      Color(0xFF10B981),
      Color(0xFF3B82F6),
      Color(0xFFF59E0B),
      Color(0xFFF97316),
      Color(0xFFEF4444),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            for (var i = 0; i < 5; i++) ...[
              Expanded(
                child: Container(
                  height: 7,
                  decoration: BoxDecoration(
                    color: i <= clamped
                        ? segmentColors[i]
                        : const Color(0xFFE2E8F0),
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
              if (i < 4) const SizedBox(width: 6),
            ],
            const SizedBox(width: 10),
            Text(
              'Grade $clamped of 4',
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: Color(0xFF1E293B),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// Horizontal bar chart showing historical screening distribution by module.
class HistoryModuleChart extends StatelessWidget {
  const HistoryModuleChart({
    super.key,
    required this.records,
  });

  final List<AnalysisResult> records;

  @override
  Widget build(BuildContext context) {
    if (records.isEmpty) return const SizedBox.shrink();

    final counts = {
      AiModule.diabeticRetinopathy: 0,
      AiModule.hypertension: 0,
      AiModule.anaemia: 0,
    };
    for (final r in records) {
      counts[r.module] = (counts[r.module] ?? 0) + 1;
    }

    final maxCount = counts.values.fold<int>(1, (a, b) => a > b ? a : b);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'SCREENINGS BY MODULE',
              style: Theme.of(context).textTheme.labelSmall,
            ),
            const SizedBox(height: 14),
            SizedBox(
              height: 140,
              child: BarChart(
                BarChartData(
                  maxY: (maxCount + 1).toDouble(),
                  gridData: FlGridData(
                    show: true,
                    drawVerticalLine: false,
                    getDrawingHorizontalLine: (value) => const FlLine(
                      color: AppTheme.navyBorder,
                      strokeWidth: 1,
                    ),
                  ),
                  borderData: FlBorderData(show: false),
                  titlesData: FlTitlesData(
                    topTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                    rightTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                    leftTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 28,
                        interval: 1,
                        getTitlesWidget: (value, meta) => Text(
                          value.toInt().toString(),
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ),
                    ),
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        getTitlesWidget: (value, meta) {
                          final idx = value.toInt();
                          if (idx < 0 || idx >= AiModule.values.length) {
                            return const SizedBox.shrink();
                          }
                          return Padding(
                            padding: const EdgeInsets.only(top: 6),
                            child: Text(
                              AiModule.values[idx].shortTitle,
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                  barGroups: [
                    for (var i = 0; i < AiModule.values.length; i++)
                      BarChartGroupData(
                        x: i,
                        barRods: [
                          BarChartRodData(
                            toY: (counts[AiModule.values[i]] ?? 0).toDouble(),
                            color: AiModule.values[i].accentColor,
                            width: 26,
                            borderRadius: const BorderRadius.vertical(
                              top: Radius.circular(6),
                            ),
                          ),
                        ],
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
