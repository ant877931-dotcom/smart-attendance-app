import 'package:flutter/material.dart';
import 'package:smart_attendance/core/services/attendance_service.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';
import 'package:smart_attendance/core/services/service_locator.dart';
import 'package:smart_attendance/ui/common/notification_bell.dart';
import 'package:smart_attendance/l10n/app_localizations.dart';
import 'package:smart_attendance/core/constants/app_colors.dart';

class SaMonitor extends StatefulWidget {
  const SaMonitor({super.key});

  @override
  State<SaMonitor> createState() => _SaMonitorState();
}

class _SaMonitorState extends State<SaMonitor> {
  final AttendanceService _attendanceService = AttendanceService();
  final _orgService = ServiceLocator.instance.organizationService;

  bool _isLoading = true;
  int _totalUsers = 0;
  int _totalGroups = 0;
  int _lateCheckinsToday = 0;
  int _missingCheckinsToday = 0;
  List<AttendanceTrend> _weeklyTrendData = [];

  @override
  void initState() {
    super.initState();
    _loadInitialData();
  }

  Future<void> _loadInitialData() async {
    if (!mounted) return;
    setState(() => _isLoading = true);
    try {
      final users = await _orgService.fetchAllRegisteredUsers();
      final groups = await _orgService.fetchGroups();
      final summary = await _attendanceService.fetchDashboardSummary();
      final trends = await _attendanceService.fetchWeeklyTrend();

      if (mounted) {
        setState(() {
          _totalUsers = users.length;
          _totalGroups = groups.length;
          _lateCheckinsToday = summary['late'] ?? 0;
          _missingCheckinsToday = summary['missing'] ?? 0;
          _weeklyTrendData = trends;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.creamBg,
      appBar: AppBar(
        title: Text(
          AppLocalizations.of(context)!.monitorTitle,
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
        ),
        backgroundColor: Colors.white,
        foregroundColor: AppColors.emeraldPrimary,
        elevation: 0,
        centerTitle: true,
        automaticallyImplyLeading: false,
        actions: [
          const NotificationBell(iconColor: Color(0xFF2D5A27)),
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            onPressed: _loadInitialData,
          ),
          const SizedBox(width: 8),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(color: Colors.grey.withOpacity(0.1), height: 1),
        ),
      ),
      body: _isLoading
          ? Center(
              child: CircularProgressIndicator(color: AppColors.emeraldPrimary),
            )
          : RefreshIndicator(
              onRefresh: _loadInitialData,
              color: AppColors.emeraldPrimary,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(24.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildSectionTitle(
                      AppLocalizations.of(context)!.dataMaster,
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        _buildStatCard(
                          AppLocalizations.of(context)!.totalUser,
                          '$_totalUsers',
                          Icons.person_search_rounded,
                          Colors.blue,
                        ),
                        const SizedBox(width: 16),
                        _buildStatCard(
                          AppLocalizations.of(context)!.totalUnit,
                          '$_totalGroups',
                          Icons.account_tree_rounded,
                          Colors.teal,
                        ),
                      ],
                    ),
                    const SizedBox(height: 32),
                    _buildSectionTitle(
                      AppLocalizations.of(context)!.attendanceHealth,
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        _buildStatCard(
                          AppLocalizations.of(context)!.late,
                          '$_lateCheckinsToday',
                          Icons.timer_rounded,
                          Colors.orange,
                        ),
                        const SizedBox(width: 16),
                        _buildStatCard(
                          AppLocalizations.of(context)!.noShow,
                          '$_missingCheckinsToday',
                          Icons.person_off_rounded,
                          Colors.redAccent,
                        ),
                      ],
                    ),
                    const SizedBox(height: 32),
                    _buildSectionTitle(
                      AppLocalizations.of(context)!.attendanceTrend,
                    ),
                    const SizedBox(height: 16),
                    _buildChartContainer(),
                    const SizedBox(height: 100),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Text(
      title,
      style: TextStyle(
        fontSize: 11,
        fontWeight: FontWeight.w900,
        color: Colors.grey[400],
        letterSpacing: 1.5,
      ),
    );
  }

  Widget _buildStatCard(
    String title,
    String value,
    IconData icon,
    Color color,
  ) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: Colors.grey.withOpacity(0.05)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.02),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: color.withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: color, size: 20),
            ),
            const SizedBox(height: 16),
            Text(
              value,
              style: const TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.w900,
                color: Colors.black87,
              ),
            ),
            Text(
              title.toUpperCase(),
              style: TextStyle(
                fontSize: 9,
                fontWeight: FontWeight.bold,
                color: Colors.grey[500],
                letterSpacing: 0.5,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildChartContainer() {
    return Container(
      height: 300,
      padding: const EdgeInsets.fromLTRB(12, 24, 24, 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.grey.withOpacity(0.1)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.02),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: WeeklyAttendanceChart(
        data: _weeklyTrendData,
        lineColor: AppColors.emeraldPrimary,
      ),
    );
  }
}

class WeeklyAttendanceChart extends StatelessWidget {
  final List<AttendanceTrend> data;
  final Color lineColor;

  const WeeklyAttendanceChart({
    required this.data,
    required this.lineColor,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    if (data.isEmpty)
      return Center(child: Text(AppLocalizations.of(context)!.noTrendData));

    final sortedData = List<AttendanceTrend>.from(data);
    sortedData.sort((a, b) => a.date.compareTo(b.date));

    List<FlSpot> spots = sortedData
        .asMap()
        .entries
        .map((e) => FlSpot(e.key.toDouble(), e.value.count.toDouble()))
        .toList();

    return LineChart(
      LineChartData(
        gridData: FlGridData(
          show: true,
          drawVerticalLine: false,
          getDrawingHorizontalLine: (val) =>
              FlLine(color: Colors.grey.withOpacity(0.05), strokeWidth: 1),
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
              getTitlesWidget: (val, meta) {
                int index = val.toInt();
                if (index < 0 || index >= sortedData.length)
                  return const SizedBox();
                return Padding(
                  padding: const EdgeInsets.only(top: 8.0),
                  child: Text(
                    DateFormat('E').format(sortedData[index].date),
                    style: TextStyle(
                      color: Colors.grey[400],
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                );
              },
            ),
          ),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 30,
              getTitlesWidget: (val, meta) => Text(
                val.toInt().toString(),
                style: TextStyle(
                  color: Colors.grey[400],
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
        ),
        borderData: FlBorderData(show: false),
        lineBarsData: [
          LineChartBarData(
            spots: spots,
            isCurved: true,
            curveSmoothness: 0.35,
            color: lineColor,
            barWidth: 4,
            isStrokeCapRound: true,
            dotData: FlDotData(
              show: true,
              getDotPainter: (spot, percent, bar, index) => FlDotCirclePainter(
                radius: 4,
                color: Colors.white,
                strokeWidth: 3,
                strokeColor: lineColor,
              ),
            ),
            belowBarData: BarAreaData(
              show: true,
              gradient: LinearGradient(
                colors: [
                  lineColor.withOpacity(0.2),
                  lineColor.withOpacity(0.0),
                ],
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
