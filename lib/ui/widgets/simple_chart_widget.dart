import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

class SimpleChartWidget extends StatelessWidget {
  final List<dynamic> data; // Format: [{'label': 'Senin', 'value': 10}, ...]

  const SimpleChartWidget({super.key, required this.data});

  @override
  Widget build(BuildContext context) {
    // Warna Tema Emerald
    const Color emeraldPrimary = Color(0xFF2D5A27);

    if (data.isEmpty) {
      return const Center(
        child: Text("Data belum tersedia untuk divisualisasikan."),
      );
    }

    // 1. Konversi Data ke FlSpot
    double maxY = 0;
    List<FlSpot> spots = [];

    for (int i = 0; i < data.length; i++) {
      final val = data[i]['value'];
      double yVal = (val is num) ? val.toDouble() : 0.0;
      if (yVal > maxY) maxY = yVal;
      spots.add(FlSpot(i.toDouble(), yVal));
    }

    // Berikan ruang di atas grafik agar tidak mentok
    maxY = maxY == 0 ? 5 : maxY * 1.3;

    return Container(
      padding: const EdgeInsets.fromLTRB(12, 24, 24, 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24), // Soft Curvy Radius
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.02),
            blurRadius: 15,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: AspectRatio(
        aspectRatio: 1.6,
        child: LineChart(
          LineChartData(
            gridData: FlGridData(
              show: true,
              drawVerticalLine: false,
              horizontalInterval: (maxY / 4).clamp(1, 1000).toDouble(),
              getDrawingHorizontalLine: (value) =>
                  FlLine(color: Colors.grey.withOpacity(0.05), strokeWidth: 1),
            ),
            titlesData: FlTitlesData(
              show: true,
              rightTitles: const AxisTitles(
                sideTitles: SideTitles(showTitles: false),
              ),
              topTitles: const AxisTitles(
                sideTitles: SideTitles(showTitles: false),
              ),
              bottomTitles: AxisTitles(
                sideTitles: SideTitles(
                  showTitles: true,
                  interval: 1,
                  getTitlesWidget: (value, meta) {
                    int index = value.toInt();
                    if (index >= 0 && index < data.length) {
                      String label = data[index]['label'].toString();
                      if (label.length > 4) label = label.substring(0, 3);
                      return SideTitleWidget(
                        meta: meta,
                        space: 10,
                        child: Text(
                          label.toUpperCase(),
                          style: TextStyle(
                            color: Colors.grey[400],
                            fontSize: 9,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      );
                    }
                    return const SizedBox();
                  },
                ),
              ),
              leftTitles: AxisTitles(
                sideTitles: SideTitles(
                  showTitles: true,
                  reservedSize: 35,
                  getTitlesWidget: (value, meta) {
                    return Text(
                      value.toInt().toString(),
                      style: TextStyle(
                        color: Colors.grey[400],
                        fontSize: 9,
                        fontWeight: FontWeight.bold,
                      ),
                    );
                  },
                ),
              ),
            ),
            borderData: FlBorderData(show: false),
            minX: 0,
            maxX: (data.length - 1).toDouble(),
            minY: 0,
            maxY: maxY,
            lineBarsData: [
              LineChartBarData(
                spots: spots,
                isCurved: true,
                curveSmoothness: 0.35,
                color: emeraldPrimary,
                barWidth: 4,
                isStrokeCapRound: true,
                dotData: FlDotData(
                  show: true,
                  getDotPainter: (spot, percent, bar, index) =>
                      FlDotCirclePainter(
                        radius: 4,
                        color: Colors.white,
                        strokeWidth: 3,
                        strokeColor: emeraldPrimary,
                      ),
                ),
                belowBarData: BarAreaData(
                  show: true,
                  gradient: LinearGradient(
                    colors: [
                      emeraldPrimary.withOpacity(0.2),
                      emeraldPrimary.withOpacity(0.0),
                    ],
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                  ),
                ),
              ),
            ],
            // Tambahkan interaksi saat disentuh
            lineTouchData: LineTouchData(
              touchTooltipData: LineTouchTooltipData(
                getTooltipColor: (touchedSpot) => emeraldPrimary,
                getTooltipItems: (touchedSpots) {
                  return touchedSpots.map((spot) {
                    return LineTooltipItem(
                      '${spot.y.toInt()}',
                      const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    );
                  }).toList();
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}
