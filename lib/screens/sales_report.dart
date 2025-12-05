import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:IScan/providers/report_provider.dart';
import 'package:IScan/models/report.dart';
import 'package:IScan/models/product.dart';

class TopProductsAnalysis extends StatelessWidget {
  final List<MapEntry<Product, int>> topProducts;
  final ReportType type;
  final DateTime? selectedDate;

  const TopProductsAnalysis({
    Key? key,
    required this.topProducts,
    required this.type,
    this.selectedDate,
  }) : super(key: key);

  String _periodLabel(ReportType type) {
    if (selectedDate == null) {
      // When "All" is selected, show "All Time" for top products
      return "All Time";
    } else {
      switch (type) {
        case ReportType.Daily:
          return "${_getMonthName(selectedDate!.month)} ${selectedDate!.day}, ${selectedDate!.year}";
        case ReportType.Weekly:
          final weekStart = selectedDate!.subtract(
            Duration(days: selectedDate!.weekday - 1),
          );
          final weekEnd = weekStart.add(const Duration(days: 6));
          return "${_getMonthName(weekStart.month)} ${weekStart.day} - ${_getMonthName(weekEnd.month)} ${weekEnd.day}, ${weekStart.year}";
        case ReportType.Monthly:
          return "${_getMonthName(selectedDate!.month)} ${selectedDate!.year}";
      }
    }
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
              'Top 3 Products (${_periodLabel(type)})',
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
  DateTime? _selectedDate;

  List<DateTime> _getAvailableDates(List<Report> reports) {
    final dates = reports.map((r) => r.date).toSet().toList();
    dates.sort();
    return dates;
  }

  String _getPluralForm(ReportType type) {
    switch (type) {
      case ReportType.Daily:
        return "dailies";
      case ReportType.Weekly:
        return "weeklies";
      case ReportType.Monthly:
        return "monthlies";
    }
  }

  List<Report> _getFilteredReports(List<Report> reports) {
    if (_selectedDate == null) {
      return reports;
    }

    switch (widget.type) {
      case ReportType.Daily:
        return reports
            .where(
              (r) =>
                  r.date.year == _selectedDate!.year &&
                  r.date.month == _selectedDate!.month &&
                  r.date.day == _selectedDate!.day,
            )
            .toList();
      case ReportType.Weekly:
        final weekStart = _selectedDate!.subtract(
          Duration(days: _selectedDate!.weekday - 1),
        );
        final weekEnd = weekStart.add(const Duration(days: 6));
        return reports
            .where(
              (r) =>
                  r.date.isAfter(
                    weekStart.subtract(const Duration(microseconds: 1)),
                  ) &&
                  r.date.isBefore(weekEnd.add(const Duration(days: 1))),
            )
            .toList();
      case ReportType.Monthly:
        return reports
            .where(
              (r) =>
                  r.date.year == _selectedDate!.year &&
                  r.date.month == _selectedDate!.month,
            )
            .toList();
    }
  }

  Widget _buildDateSelector(List<Report> reports) {
    final availableDates = _getAvailableDates(reports);
    if (availableDates.isEmpty) return const SizedBox.shrink();

    String getDateDisplayText(DateTime date) {
      switch (widget.type) {
        case ReportType.Daily:
          return '${_getMonthName(date.month)} ${date.day}, ${date.year}';
        case ReportType.Weekly:
          final weekStart = date.subtract(Duration(days: date.weekday - 1));
          final weekEnd = weekStart.add(const Duration(days: 6));
          return '${_getMonthName(weekStart.month)} ${weekStart.day} - ${_getMonthName(weekEnd.month)} ${weekEnd.day}, ${weekStart.year}';
        case ReportType.Monthly:
          return '${_getMonthName(date.month)} ${date.year}';
      }
    }

    // Group dates based on report type
    List<DateTime> groupedDates = [];
    if (widget.type == ReportType.Daily) {
      groupedDates = availableDates;
    } else if (widget.type == ReportType.Weekly) {
      final Set<String> weekKeys = {};
      for (final date in availableDates) {
        final weekStart = date.subtract(Duration(days: date.weekday - 1));
        final weekKey = '${weekStart.year}-${weekStart.month}-${weekStart.day}';
        if (!weekKeys.contains(weekKey)) {
          weekKeys.add(weekKey);
          groupedDates.add(weekStart);
        }
      }
      groupedDates.sort();
    } else if (widget.type == ReportType.Monthly) {
      final Set<String> monthKeys = {};
      for (final date in availableDates) {
        final monthKey = '${date.year}-${date.month}';
        if (!monthKeys.contains(monthKey)) {
          monthKeys.add(monthKey);
          groupedDates.add(DateTime(date.year, date.month, 1));
        }
      }
      groupedDates.sort();
    }

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(12.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Select ${widget.type.toString().split('.').last}',
              style: Theme.of(context).textTheme.titleSmall,
            ),
            const SizedBox(height: 8),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 12.0),
              decoration: BoxDecoration(
                border: Border.all(color: Colors.grey),
                borderRadius: BorderRadius.circular(4.0),
              ),
              child: DropdownButtonHideUnderline(
                child: DropdownButton<DateTime>(
                  value: _selectedDate,
                  hint: Text('All ${_getPluralForm(widget.type)}'),
                  isExpanded: true,
                  items: [
                    DropdownMenuItem<DateTime>(
                      value: null,
                      child: Text('All ${_getPluralForm(widget.type)}'),
                    ),
                    ...groupedDates.map(
                      (date) => DropdownMenuItem<DateTime>(
                        value: date,
                        child: Text(getDateDisplayText(date)),
                      ),
                    ),
                  ],
                  onChanged: (DateTime? newValue) {
                    setState(() {
                      _selectedDate = newValue;
                    });
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<MapEntry<Product, int>> _getTopProducts(
    List<Report> reports,
    List<Report> allReports,
  ) {
    // If no specific date is selected, show all-time top products
    final reportsToAnalyze = _selectedDate == null
        ? allReports
        : _getFilteredReports(reports);

    final Map<Product, int> productCounts = {};
    for (final report in reportsToAnalyze) {
      for (final sale in report.sales) {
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
        final filteredReports = _getFilteredReports(reports);
        final allReports = [
          ...provider.reportsFor(ReportType.Daily),
          ...provider.reportsFor(ReportType.Weekly),
          ...provider.reportsFor(ReportType.Monthly),
        ];
        final topProducts = _getTopProducts(reports, allReports);
        final now = DateTime.now();
        // Calculate revenue for selected date/period or current period if no selection
        double currentPeriodRevenue;
        double allTimeRevenue = allReports.fold(
          0.0,
          (sum, r) => sum + r.totalSales,
        );

        if (_selectedDate == null) {
          // Use current period logic when no date selected
          switch (widget.type) {
            case ReportType.Daily:
              currentPeriodRevenue = allReports
                  .where(
                    (r) =>
                        r.date.year == now.year &&
                        r.date.month == now.month &&
                        r.date.day == now.day,
                  )
                  .fold(0.0, (sum, r) => sum + r.totalSales);
              break;
            case ReportType.Weekly:
              final weekStart = now.subtract(Duration(days: now.weekday - 1));
              final weekEnd = weekStart.add(const Duration(days: 6));
              currentPeriodRevenue = allReports
                  .where(
                    (r) =>
                        r.date.isAfter(
                          weekStart.subtract(const Duration(microseconds: 1)),
                        ) &&
                        r.date.isBefore(weekEnd.add(const Duration(days: 1))),
                  )
                  .fold(0.0, (sum, r) => sum + r.totalSales);
              break;
            case ReportType.Monthly:
              final monthStart = DateTime(now.year, now.month, 1);
              final nextMonth = DateTime(now.year, now.month + 1, 1);
              currentPeriodRevenue = allReports
                  .where(
                    (r) =>
                        r.date.isAfter(
                          monthStart.subtract(const Duration(microseconds: 1)),
                        ) &&
                        r.date.isBefore(nextMonth),
                  )
                  .fold(0.0, (sum, r) => sum + r.totalSales);
              break;
          }
        } else {
          // Use filtered reports for selected date
          currentPeriodRevenue = filteredReports.fold(
            0.0,
            (sum, r) => sum + r.totalSales,
          );
        }
        return Padding(
          padding: const EdgeInsets.all(12.0),
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildDateSelector(reports),
                TopProductsAnalysis(
                  topProducts: topProducts,
                  type: widget.type,
                  selectedDate: _selectedDate,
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
                            '${_selectedDate == null ? "Today" : "Selected Day"}: ₱${currentPeriodRevenue.toStringAsFixed(2)}',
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
                            '${_selectedDate == null ? "This Week" : "Selected Week"}: ₱${currentPeriodRevenue.toStringAsFixed(2)}',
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
                            '${_selectedDate == null ? "This Month" : "Selected Month"}: ₱${currentPeriodRevenue.toStringAsFixed(2)}',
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
