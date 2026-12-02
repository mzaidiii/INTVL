import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../shared/widgets/app_card.dart';
import '../../domain/entities/activity_progress_summary.dart';

enum ChartMetricType {
  distance('Distance', 'km'),
  areaClaimed('Land Claimed', 'm²');

  final String label;
  final String unit;
  const ChartMetricType(this.label, this.unit);
}

class ProgressVisualizationCard extends StatefulWidget {
  final ActivityProgressSummary progressSummary;

  const ProgressVisualizationCard({
    super.key,
    required this.progressSummary,
  });

  @override
  State<ProgressVisualizationCard> createState() => _ProgressVisualizationCardState();
}

class _ProgressVisualizationCardState extends State<ProgressVisualizationCard> {
  ChartMetricType _selectedMetric = ChartMetricType.distance;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final points = widget.progressSummary.recentTrendPoints;

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header & Metric Toggle
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'ACTIVITY TRENDS',
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.8,
                      color: isDark ? AppColors.mutedTextDark : AppColors.secondaryText,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Recent Performance',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),

              // Metric Switcher Pill
              Container(
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(
                  color: isDark ? const Color(0xFF1E293B) : const Color(0xFFF1F5F9),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: isDark ? AppColors.darkCardBorder : AppColors.lightCardBorder,
                    width: 0.8,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: ChartMetricType.values.map((metric) {
                    final isSelected = metric == _selectedMetric;
                    return InkWell(
                      onTap: () {
                        setState(() {
                          _selectedMetric = metric;
                        });
                      },
                      borderRadius: BorderRadius.circular(8),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: isSelected ? AppColors.primaryGreen : Colors.transparent,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          metric.label,
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                            color: isSelected
                                ? Colors.white
                                : (isDark ? AppColors.mutedTextDark : AppColors.secondaryText),
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Chart or Empty State
          if (points.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 24.0),
              child: Center(
                child: Column(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.primaryGreen.withValues(alpha: 0.1),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.insights_rounded,
                        size: 28,
                        color: AppColors.primaryGreen,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'No Progress Trends Yet',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Complete walks or runs to unlock your historical performance chart.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 11.5,
                        color: isDark ? AppColors.mutedTextDark : AppColors.secondaryText,
                      ),
                    ),
                  ],
                ),
              ),
            )
          else ...[
            SizedBox(
              height: 140,
              width: double.infinity,
              child: CustomPaint(
                painter: _ProgressChartPainter(
                  points: points,
                  metricType: _selectedMetric,
                  isDark: isDark,
                  primaryColor: AppColors.primaryGreen,
                  secondaryColor: const Color(0xFF38BDF8),
                  textColor: isDark ? AppColors.mutedTextDark : AppColors.secondaryText,
                  gridColor: isDark
                      ? AppColors.darkCardBorder.withValues(alpha: 0.5)
                      : AppColors.lightCardBorder.withValues(alpha: 0.7),
                ),
              ),
            ),
            const SizedBox(height: 14),

            // Performance Trend Footnote
            Divider(
              height: 1,
              color: isDark ? AppColors.darkCardBorder : AppColors.lightCardBorder,
            ),
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _buildStatFootnote(
                  label: 'SESSIONS SHOWN',
                  value: '${points.length} Recent',
                  isDark: isDark,
                ),
                _buildStatFootnote(
                  label: _selectedMetric == ChartMetricType.distance ? 'AVG DISTANCE' : 'AVG CLAIM',
                  value: _computeAverage(points, _selectedMetric),
                  isDark: isDark,
                ),
                _buildStatFootnote(
                  label: _selectedMetric == ChartMetricType.distance ? 'MAX DISTANCE' : 'MAX CLAIM',
                  value: _computeMax(points, _selectedMetric),
                  isDark: isDark,
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  String _computeAverage(List<ProgressDataPoint> points, ChartMetricType metric) {
    if (points.isEmpty) return '0';
    if (metric == ChartMetricType.distance) {
      final totalDistKm = points.fold<double>(0, (sum, p) => sum + p.distanceKm);
      final avg = totalDistKm / points.length;
      return '${avg.toStringAsFixed(1)} km';
    } else {
      final totalArea = points.fold<double>(0, (sum, p) => sum + p.areaClaimedM2);
      final avg = totalArea / points.length;
      if (avg >= 10000) {
        return '${(avg / 10000).toStringAsFixed(1)} ha';
      }
      return '${avg.toStringAsFixed(0)} m²';
    }
  }

  String _computeMax(List<ProgressDataPoint> points, ChartMetricType metric) {
    if (points.isEmpty) return '0';
    if (metric == ChartMetricType.distance) {
      final max = points.map((p) => p.distanceKm).reduce(math.max);
      return '${max.toStringAsFixed(1)} km';
    } else {
      final max = points.map((p) => p.areaClaimedM2).reduce(math.max);
      if (max >= 10000) {
        return '${(max / 10000).toStringAsFixed(1)} ha';
      }
      return '${max.toStringAsFixed(0)} m²';
    }
  }

  Widget _buildStatFootnote({
    required String label,
    required String value,
    required bool isDark,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 9,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.5,
            color: isDark ? AppColors.mutedTextDark : AppColors.secondaryText,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w800,
          ),
        ),
      ],
    );
  }
}

class _ProgressChartPainter extends CustomPainter {
  final List<ProgressDataPoint> points;
  final ChartMetricType metricType;
  final bool isDark;
  final Color primaryColor;
  final Color secondaryColor;
  final Color textColor;
  final Color gridColor;

  _ProgressChartPainter({
    required this.points,
    required this.metricType,
    required this.isDark,
    required this.primaryColor,
    required this.secondaryColor,
    required this.textColor,
    required this.gridColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (points.isEmpty) return;

    final bottomPadding = 24.0;
    final topPadding = 18.0;
    final chartHeight = size.height - bottomPadding - topPadding;
    final chartWidth = size.width;

    // Find max value for scaling
    double maxVal = 0.0;
    for (final p in points) {
      final val = metricType == ChartMetricType.distance ? p.distanceKm : p.areaClaimedM2;
      if (val > maxVal) maxVal = val;
    }
    if (maxVal <= 0) maxVal = 1.0;

    // Grid baseline and top guideline
    final gridPaint = Paint()
      ..color = gridColor
      ..strokeWidth = 1.0
      ..style = PaintingStyle.stroke;

    final baselineY = topPadding + chartHeight;
    canvas.drawLine(Offset(0, baselineY), Offset(chartWidth, baselineY), gridPaint);
    canvas.drawLine(Offset(0, topPadding), Offset(chartWidth, topPadding), gridPaint);

    final n = points.length;
    final slotWidth = chartWidth / n;
    final barWidth = math.min(slotWidth * 0.55, 26.0);

    final textPainter = TextPainter(textDirection: TextDirection.ltr);

    for (int i = 0; i < n; i++) {
      final p = points[i];
      final val = metricType == ChartMetricType.distance ? p.distanceKm : p.areaClaimedM2;
      final ratio = (val / maxVal).clamp(0.0, 1.0);
      final barH = math.max(ratio * chartHeight, 4.0);

      final centerX = slotWidth * i + (slotWidth / 2);
      final left = centerX - (barWidth / 2);
      final top = baselineY - barH;

      final barColor = p.isValidatedCapture ? primaryColor : secondaryColor;

      // Draw Bar with rounded top
      final barPaint = Paint()
        ..color = barColor
        ..style = PaintingStyle.fill;

      final rrect = RRect.fromRectAndCorners(
        Rect.fromLTWH(left, top, barWidth, barH),
        topLeft: const Radius.circular(5),
        topRight: const Radius.circular(5),
      );
      canvas.drawRRect(rrect, barPaint);

      // Value label on top of bar
      final valStr = metricType == ChartMetricType.distance
          ? '${val.toStringAsFixed(1)}k'
          : (val >= 10000 ? '${(val / 10000).toStringAsFixed(1)}h' : '${val.toStringAsFixed(0)}m');

      textPainter.text = TextSpan(
        text: valStr,
        style: TextStyle(
          fontSize: 8.5,
          fontWeight: FontWeight.w700,
          color: textColor,
        ),
      );
      textPainter.layout();
      textPainter.paint(
        canvas,
        Offset(centerX - (textPainter.width / 2), top - textPainter.height - 2),
      );

      // Date label below baseline
      textPainter.text = TextSpan(
        text: p.shortDate,
        style: TextStyle(
          fontSize: 9,
          fontWeight: FontWeight.w600,
          color: textColor,
        ),
      );
      textPainter.layout();
      textPainter.paint(
        canvas,
        Offset(centerX - (textPainter.width / 2), baselineY + 6),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _ProgressChartPainter oldDelegate) {
    return oldDelegate.points != points ||
        oldDelegate.metricType != metricType ||
        oldDelegate.isDark != isDark;
  }
}
