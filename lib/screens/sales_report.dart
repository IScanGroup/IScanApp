import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:IScan/providers/report_provider.dart';
import 'package:IScan/models/report.dart';
import 'package:IScan/models/product.dart';

class TopProductsAnalysis extends StatelessWidget {
  final List<MapEntry<Product, int>> topProducts;
  final ReportType type;

  const TopProductsAnalysis({
    Key? key,
    required this.topProducts,
    required this.type,
  }) : super(key: key);

  String _periodLabel(ReportType type) {
    switch (type) {
      case ReportType.Daily:
        return "Today";
      case ReportType.Weekly:
        return "This Week";
      case ReportType.Monthly:
        return "This Month";
    }
  }

  @override
  Widget build(BuildContext context) {
    if (topProducts.isEmpty) {
      return Card(
        margin: const EdgeInsets.only(bottom: 12),
        child: Padding(
          padding: const EdgeInsets.all(12.0),
          child: Text('No top products for ${_periodLabel(type)}.'),
        ),
      );
    }
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(12.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Top 3 Products (${_periodLabel(type)})',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            ...topProducts.map(
              (entry) => ListTile(
                leading: entry.key.icon != null
                    ? Icon(entry.key.icon)
                    : const Icon(Icons.shopping_cart),
                title: Text(entry.key.name),
                subtitle: Text('Sold: ${entry.value}'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class SalesReportScreen extends StatelessWidget {
  const SalesReportScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 4,
      child: Scaffold(
        body: ChangeNotifierProvider(
          create: (context) => ReportProvider(),
          child: NestedScrollView(
            headerSliverBuilder: (context, innerBoxIsScrolled) {
              return [
                SliverAppBar(
                  title: const Text(
                    'Sales Report',
                    style: TextStyle(color: Colors.white),
                  ),
                  iconTheme: IconThemeData(color: Colors.white),
                  pinned: true,
                  floating: true,
                  backgroundColor: const Color(0xFF188654),
                  titleTextStyle: TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                  foregroundColor: Colors.white,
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
                          Tab(text: 'Top Products'),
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
                TopProductsTab(),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class SalesChart extends StatefulWidget {
  final ReportType type;
  const SalesChart({super.key, required this.type});

  @override
  State<SalesChart> createState() => _SalesChartState();
}

class _SalesChartState extends State<SalesChart> {
  int? _touchedIndex;

  List<MapEntry<Product, int>> _getTopProducts(List<Report> reports) {
    final now = DateTime.now();
    Report? currentReport;

    if (widget.type == ReportType.Daily) {
      final todayReports = reports.where(
        (r) =>
            r.date.year == now.year &&
            r.date.month == now.month &&
            r.date.day == now.day,
      );
      currentReport = todayReports.isNotEmpty
          ? todayReports.first
          : (reports.isNotEmpty ? reports.first : null);
    } else if (widget.type == ReportType.Weekly) {
      final weekStart = now.subtract(Duration(days: now.weekday - 1));
      final weekReports = reports.where(
        (r) =>
            r.date.year == weekStart.year &&
            r.date.month == weekStart.month &&
            r.date.day == weekStart.day,
      );
      currentReport = weekReports.isNotEmpty
          ? weekReports.first
          : (reports.isNotEmpty ? reports.first : null);
    } else if (widget.type == ReportType.Monthly) {
      final monthStart = DateTime(now.year, now.month, 1);
      final monthReports = reports.where(
        (r) =>
            r.date.year == monthStart.year &&
            r.date.month == monthStart.month &&
            r.date.day == monthStart.day,
      );
      currentReport = monthReports.isNotEmpty
          ? monthReports.first
          : (reports.isNotEmpty ? reports.first : null);
    }

    final Map<Product, int> productCounts = {};
    if (currentReport != null) {
      for (final sale in currentReport.sales) {
        for (final item in sale.items) {
          productCounts[item.product] =
              (productCounts[item.product] ?? 0) + item.quantity;
        }
      }
    }
    final sorted = productCounts.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    return sorted.take(3).toList();
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<ReportProvider>(
      builder: (context, provider, child) {
        if (provider.isLoading) {
          return const Center(child: CircularProgressIndicator());
        }

        final reports = List<Report>.from(provider.reportsFor(widget.type));
        final allReports = [
          ...provider.reportsFor(ReportType.Daily),
          ...provider.reportsFor(ReportType.Weekly),
          ...provider.reportsFor(ReportType.Monthly),
        ];
        final topProducts = _getTopProducts(reports);
        final now = DateTime.now();
        // Today's revenue
        final todayRevenue = allReports
            .where(
              (r) =>
                  r.date.year == now.year &&
                  r.date.month == now.month &&
                  r.date.day == now.day,
            )
            .fold(0.0, (sum, r) => sum + r.totalSales);
        // This week's revenue
        final weekStart = now.subtract(Duration(days: now.weekday - 1));
        final weekEnd = weekStart.add(const Duration(days: 6));
        final weekRevenue = allReports
            .where(
              (r) =>
                  r.date.isAfter(
                    weekStart.subtract(const Duration(microseconds: 1)),
                  ) &&
                  r.date.isBefore(weekEnd.add(const Duration(days: 1))),
            )
            .fold(0.0, (sum, r) => sum + r.totalSales);
        // This month's revenue
        final monthStart = DateTime(now.year, now.month, 1);
        final nextMonth = DateTime(now.year, now.month + 1, 1);
        final monthRevenue = allReports
            .where(
              (r) =>
                  r.date.isAfter(
                    monthStart.subtract(const Duration(microseconds: 1)),
                  ) &&
                  r.date.isBefore(nextMonth),
            )
            .fold(0.0, (sum, r) => sum + r.totalSales);
        // All time revenue
        final allTimeRevenue = allReports.fold(
          0.0,
          (sum, r) => sum + r.totalSales,
        );
        return Padding(
          padding: const EdgeInsets.all(12.0),
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TopProductsAnalysis(
                  topProducts: topProducts,
                  type: widget.type,
                ),
                Card(
                  color: Colors.teal[50],
                  margin: const EdgeInsets.only(bottom: 12),
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (widget.type == ReportType.Daily) ...[
                          Text(
                            'Today: ₱${todayRevenue.toStringAsFixed(2)}',
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          SizedBox(height: 4),
                          Text(
                            'All Time: ₱${allTimeRevenue.toStringAsFixed(2)}',
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                        if (widget.type == ReportType.Weekly) ...[
                          Text(
                            'This Week: ₱${weekRevenue.toStringAsFixed(2)}',
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          SizedBox(height: 4),
                          Text(
                            'All Time: ₱${allTimeRevenue.toStringAsFixed(2)}',
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                        if (widget.type == ReportType.Monthly) ...[
                          Text(
                            'This Month: ₱${monthRevenue.toStringAsFixed(2)}',
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          SizedBox(height: 4),
                          Text(
                            'All Time: ₱${allTimeRevenue.toStringAsFixed(2)}',
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
                Card(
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
                              'No ${widget.type.toString().split('.').last} data to display',
                            ),
                          )
                        : SizedBox(
                            height: 300,
                            child: _buildLineChart(reports, widget.type),
                          ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  String _getMonthName(int month) {
    const monthNames = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    return monthNames[month - 1];
  }

  Widget _buildLineChart(List<Report> reports, ReportType type) {
    reports.sort((a, b) => a.date.compareTo(b.date));
    final int n = reports.length;
    final spots = <FlSpot>[];
    double maxY = 0;
    for (int i = 0; i < n; i++) {
      final y = reports[i].totalSales;
      if (y > maxY) maxY = y;
      spots.add(FlSpot(i.toDouble(), y));
    }
    final minX = 0.0;
    final maxX = (n - 1).toDouble().clamp(0.0, double.infinity);
    final minY = 0.0;
    final upperY = (maxY * 1.2).clamp(1.0, double.infinity);

    return LineChart(
      LineChartData(
        lineTouchData: LineTouchData(
          touchTooltipData: LineTouchTooltipData(
            getTooltipColor: (touchedSpot) => Colors.white,
            getTooltipItems: (touchedSpots) {
              return touchedSpots.map((touchedSpot) {
                final index = touchedSpot.spotIndex;
                if (index < 0 || index >= reports.length) {
                  return null;
                }
                final report = reports[index];
                final date = report.date;
                final monthName = _getMonthName(date.month);
                String dateLabel;
                switch (type) {
                  case ReportType.Daily:
                    dateLabel = '$monthName ${date.day}, ${date.year}';
                    break;
                  case ReportType.Weekly:
                    dateLabel = '$monthName ${date.day}, ${date.year}';
                    break;
                  case ReportType.Monthly:
                    dateLabel = '$monthName ${date.year}';
                    break;
                }
                return LineTooltipItem(
                  '$dateLabel\n${report.totalSales}',
                  const TextStyle(
                    color: Colors.black,
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                  ),
                  textAlign: TextAlign.center,
                );
              }).toList();
            },
          ),
          handleBuiltInTouches: true,
          touchCallback:
              (FlTouchEvent event, LineTouchResponse? touchResponse) {
                if (event is FlTapUpEvent || event is FlPanEndEvent) {
                  setState(() {
                    _touchedIndex = null;
                  });
                } else if (touchResponse != null &&
                    touchResponse.lineBarSpots != null) {
                  setState(() {
                    _touchedIndex = touchResponse.lineBarSpots!.first.spotIndex;
                  });
                }
              },
        ),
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
                if (reports.isNotEmpty) {
                  if (intIndex == 0 ||
                      intIndex == (maxX / 2).round() ||
                      intIndex == maxX.round()) {
                    if (intIndex >= 0 && intIndex < reports.length) {
                      final date = reports[intIndex].date;
                      final label = _labelForType(date, type);
                      return SideTitleWidget(
                        meta: meta,
                        child: Text(
                          label,
                          style: const TextStyle(fontSize: 11),
                        ),
                      );
                    }
                  }
                  return const SizedBox.shrink();
                }
                return const SizedBox.shrink();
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
            dotData: FlDotData(
              show: true,
              getDotPainter: (spot, percent, barData, index) {
                return FlDotCirclePainter(
                  radius: 4,
                  color: _touchedIndex == index
                      ? Colors.white
                      : const Color(0xFF188654),
                  strokeWidth: 2,
                  strokeColor: _touchedIndex == index
                      ? const Color(0xFF188654)
                      : Colors.white,
                );
              },
            ),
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

class TopProductsTab extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Consumer<ReportProvider>(
      builder: (context, provider, child) {
        return FutureBuilder<List<MapEntry<Product, int>>>(
          future: provider.getTopProductsAllTime(),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }
            final topProducts = snapshot.data ?? [];
            if (topProducts.isEmpty) {
              return Center(child: Text('No sales data available.'));
            }
            return Padding(
              padding: const EdgeInsets.all(16.0),
              child: Card(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const SizedBox(height: 16),
                    Text(
                      'Top 3 Products (All Time)',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 16),
                    ...topProducts.map(
                      (entry) => ListTile(
                        leading: entry.key.icon != null
                            ? Icon(entry.key.icon)
                            : const Icon(Icons.shopping_cart),
                        title: Text(entry.key.name),
                        subtitle: Text('Sold: ${entry.value}'),
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }
}
