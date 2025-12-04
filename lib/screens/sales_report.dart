import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:IScan/providers/report_provider.dart';
import 'package:IScan/models/report.dart';

class SalesReportScreen extends StatelessWidget {
  const SalesReportScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (context) => ReportProvider(),
      child: DefaultTabController(
        length: 3,
        child: Scaffold(
          body: NestedScrollView(
            headerSliverBuilder: (context, innerBoxIsScrolled) {
              return [
                SliverAppBar(
                  title: const Text('Sales Report'),
                  pinned: true,
                  floating: true,
                  backgroundColor: const Color(0xFF188654),

                  bottom: PreferredSize(
                    preferredSize: const Size.fromHeight(48),
                    child: Container(
                      color: const Color(0xFF188654),
                      child: const TabBar(
                        indicatorColor: Colors.white,
                        labelColor: Colors.white,
                        unselectedLabelColor: Colors.white70,
                        tabs: [
                          Tab(text: 'Daily'),
                          Tab(text: 'Weekly'),
                          Tab(text: 'Monthly'),
                        ],
                      ),
                    ),
                  ),
                ),
              ];
            },

            body: TabBarView(
              children: [
                SalesChart(type: ReportType.Daily),
                SalesChart(type: ReportType.Weekly),
                SalesChart(type: ReportType.Monthly),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class SalesChart extends StatelessWidget {
  final ReportType type;

  const SalesChart({super.key, required this.type});

  @override
  Widget build(BuildContext context) {
    return Consumer<ReportProvider>(
      builder: (context, provider, child) {
        if (provider.isLoading) {
          return const Center(child: CircularProgressIndicator());
        }

        final reports = List<Report>.from(provider.reportsFor(type));

        return Padding(
          padding: const EdgeInsets.all(12.0),
          child: Card(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            elevation: 2,
            child: Container(
              padding: const EdgeInsets.all(12),
              width: double.infinity,
              child: reports.isEmpty
                  ? Center(
                      child: Text(
                        'No ${type.toString().split('.').last} data to display',
                      ),
                    )
                  : _buildLineChart(reports, type),
            ),
          ),
        );
      },
    );
  }

  Widget _buildLineChart(List<Report> reports, ReportType type) {
    // Ensure ascending order by date
    reports.sort((a, b) => a.date.compareTo(b.date));

    final int n = reports.length;
    // Create spots: x is index, y is totalSales
    final spots = <FlSpot>[];
    double maxY = 0;
    for (int i = 0; i < n; i++) {
      final y = reports[i].totalSales;
      if (y > maxY) maxY = y;
      spots.add(FlSpot(i.toDouble(), y));
    }

    // Ensure min/max ranges
    final minX = 0.0;
    final maxX = (n - 1).toDouble().clamp(0.0, double.infinity);
    final minY = 0.0;
    final upperY = (maxY * 1.2).clamp(1.0, double.infinity);

    return LineChart(
      LineChartData(
        minX: minX,
        maxX: maxX,
        minY: minY,
        maxY: upperY,
        gridData: FlGridData(
          show: true,
          drawVerticalLine: false,
          horizontalInterval: upperY / 4,
        ),
        titlesData: FlTitlesData(
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 40,
              interval: upperY / 4,
            ),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              interval: 1,
              reservedSize: 36,
              getTitlesWidget: (value, meta) {
                final intIndex = value.round();
                if (intIndex < 0 || intIndex >= reports.length) {
                  return const SizedBox.shrink();
                }
                final date = reports[intIndex].date;
                final label = _labelForType(date, type);
                return SideTitleWidget(
                  meta: meta,
                  child: Text(label, style: const TextStyle(fontSize: 11)),
                );
              },
            ),
          ),
          rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
          topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
        ),
        lineBarsData: [
          LineChartBarData(
            spots: spots,
            isCurved: true,
            barWidth: 3,
            color: const Color(0xFF188654),
            dotData: FlDotData(show: true),
            belowBarData: BarAreaData(
              show: true,
              color: const Color(0xFF188654).withOpacity(0.15),
            ),
          ),
        ],
        borderData: FlBorderData(show: false),
      ),
    );
  }

  String _labelForType(DateTime date, ReportType type) {
    switch (type) {
      case ReportType.Daily:
        return '${date.month}/${date.day}';
      case ReportType.Weekly:
        return '${date.month}/${date.day}';
      case ReportType.Monthly:
        return '${date.month}/${date.year.toString().substring(2)}';
    }
  }
}
