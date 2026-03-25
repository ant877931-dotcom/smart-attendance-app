import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';
import 'package:smart_attendance/models/attendance_model.dart';

class AttendanceLineChart extends StatelessWidget {
  final List<AttendanceModel> data;

  const AttendanceLineChart({super.key, required this.data});

  @override
  Widget build(BuildContext context) {
    // Warna Tema Emerald
    const Color emeraldPrimary = Color(0xFF2D5A27);
    final Color emeraldSoft = emeraldPrimary.withOpacity(0.1);

    if (data.isEmpty) {
      return const Center(
        child: Text(
          "Data tren tidak tersedia.",
          style: TextStyle(color: Colors.grey, fontSize: 12),
        ),
      );
    }

    // 1. Grouping & Scoring Logic
    Map<String, double> dailyScore = {};
    for (var item in data) {
      final dateKey = DateFormat('dd/MM').format(item.checkInTime);
      double score = item.status == 'present'
          ? 1.0
          : (item.status == 'late' ? 0.5 : 0.0);

      // Ambil status terbaik jika ada multiple log di hari yang sama
      if (!dailyScore.containsKey(dateKey) || score > dailyScore[dateKey]!) {
        dailyScore[dateKey] = score;
      }
    }

    List<String> sortedDates = dailyScore.keys.toList()..sort();
    List<FlSpot> spots = List.generate(sortedDates.length, (i) {
      return FlSpot(i.toDouble(), dailyScore[sortedDates[i]]!);
    });

    return Container(
      padding: const EdgeInsets.fromLTRB(12, 24, 24, 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.02),
            blurRadius: 15,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.only(left: 8.0, bottom: 20),
            child: Text(
              "Tren Kualitas Kehadiran",
              style: TextStyle(
                fontWeight: FontWeight.w900,
                fontSize: 13,
                color: Colors.black54,
                letterSpacing: 0.5,
              ),
            ),
          ),
          AspectRatio(
            aspectRatio: 1.8,
            child: LineChart(
              LineChartData(
                gridData: FlGridData(
                  show: true,
                  drawVerticalLine: false,
                  getDrawingHorizontalLine: (value) => FlLine(
                    color: Colors.grey.withOpacity(0.05),
                    strokeWidth: 1,
                  ),
                ),
                titlesData: FlTitlesData(
                  topTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                  rightTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 30,
                      interval: 1,
                      getTitlesWidget: (value, meta) {
                        int index = value.toInt();
                        if (index >= 0 && index < sortedDates.length) {
                          return SideTitleWidget(
                            meta: meta,
                            space: 8,
                            child: Text(
                              sortedDates[index],
                              style: TextStyle(
                                color: Colors.grey[400],
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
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
                      interval: 0.5,
                      reservedSize: 45,
                      getTitlesWidget: (value, meta) {
                        String label = '';
                        if (value == 1.0) label = 'HADIR';
                        if (value == 0.5) label = 'TELAT';
                        if (value == 0.0) label = 'ABSEN';
                        return Text(
                          label,
                          style: TextStyle(
                            color: Colors.grey[400],
                            fontSize: 9,
                            fontWeight: FontWeight.w900,
                          ),
                        );
                      },
                    ),
                  ),
                ),
                borderData: FlBorderData(show: false),
                minX: 0,
                maxX: (sortedDates.length - 1).toDouble(),
                minY: 0,
                maxY: 1.1,
                lineBarsData: [
                  LineChartBarData(
                    spots: spots,
                    isCurved: true,
                    curveSmoothness: 0.4,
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
              ),
            ),
          ),
        ],
      ),
    );
  }
}
