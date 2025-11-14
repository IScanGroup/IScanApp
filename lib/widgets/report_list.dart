import 'package:flutter/material.dart';
import 'package:iscan/models/report.dart';
import 'package:iscan/providers/report_provider.dart';
import 'package:provider/provider.dart';

class ReportList extends StatelessWidget {
  final ReportType type;

  const ReportList({super.key, required this.type});

  @override
  Widget build(BuildContext context) {
    return Consumer<ReportProvider>(
      builder: (context, provider, child) {
        if (provider.isLoading) {
          return const Center(child: CircularProgressIndicator());
        }

        final reports = provider.reportsFor(type);
        final expandedList = provider.expansionStateFor(type);

        if (reports.isEmpty) {
          return Center(
            child: Text('No ${type.toString().split('.').last} reports found.'),
          );
        }

        return ListView.builder(
          padding: const EdgeInsets.all(12),
          itemCount: reports.length,
          itemBuilder: (context, index) {
            final report = reports[index];

            return Card(
              margin: const EdgeInsets.symmetric(vertical: 8),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              elevation: 4,
              shadowColor: Colors.black26,
              child: ExpansionPanelList(
                elevation: 0,
                expandedHeaderPadding: EdgeInsets.zero,
                dividerColor: Colors.transparent,
                animationDuration: const Duration(milliseconds: 200),
                expansionCallback: (panelIndex, isExpanded) {
                  provider.toggleExpansion(type, index);
                },
                children: [
                  ExpansionPanel(
                    backgroundColor: Colors.white,
                    isExpanded: expandedList[index],
                    canTapOnHeader: true,
                    headerBuilder: (_, __) => _buildHeader(report),
                    body: _buildReportBody(
                        context, report, provider, expandedList[index]),
                  )
                ],
              ),
            );
          },
        );
      },
    );
  }

  // -----------------------------------------------------------
  //            HEADER (CLEAN + FIXED)
  // -----------------------------------------------------------

  Widget _buildHeader(Report report) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 16),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  report.title == 'Daily Sales'
                      ? "${report.title} – ${report.date.month}/${report.date.day}"
                      : report.title,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 18,
                  ),
                ),
              ),
              Text(
                "₱${report.totalSales.toStringAsFixed(2)}",
                style:
                    const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            "${report.date.year}-${report.date.month.toString().padLeft(2, '0')}-${report.date.day.toString().padLeft(2, '0')}",
            style: const TextStyle(fontSize: 14, color: Colors.black54),
          ),
        ],
      ),
    );
  }

  // -----------------------------------------------------------
  //            BODY BUILDER
  // -----------------------------------------------------------

  Widget _buildReportBody(BuildContext context, Report report,
      ReportProvider provider, bool isExpanded) {
    if (report.title.contains('Weekly')) {
      final dailyList = provider.getDailyReportsForWeek(report);
      return _buildWeekly(report, dailyList, isExpanded);
    }

    if (report.title.contains('Monthly')) {
      final weeklyList = provider.getWeeklyReportsForMonth(report);
      return _buildMonthly(report, weeklyList, provider, isExpanded);
    }

    return _buildDaily(report, isExpanded);
  }

  Widget _buildDaily(Report report, bool isExpanded) {
    return Column(
      children: [
        _buildItems(report, isExpanded),
        _buildTotal("Total Sales", report.totalSales),
      ],
    );
  }

  // -----------------------------------------------------------
  //            WEEKLY SECTION
  // -----------------------------------------------------------

  Widget _buildWeekly(
      Report weeklyReport, List<Report> dailyReports, bool isExpanded) {
    return Column(
      children: [
        ...dailyReports.map(
          (daily) => Card(
            margin: const EdgeInsets.symmetric(vertical: 6, horizontal: 12),
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            elevation: 2,
            child: Padding(
              padding: const EdgeInsets.all(12.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    "DAILY SALES – ${daily.date.month}/${daily.date.day}",
                    style: const TextStyle(
                        fontWeight: FontWeight.bold, fontSize: 15),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        "${daily.date.year}-${daily.date.month.toString().padLeft(2, '0')}-${daily.date.day.toString().padLeft(2, '0')}",
                        style: const TextStyle(fontSize: 13),
                      ),
                      Text(
                        "₱${daily.totalSales.toStringAsFixed(2)}",
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  _buildItems(daily, isExpanded),
                ],
              ),
            ),
          ),
        ),
        _buildTotal("Total Weekly Sales", weeklyReport.totalSales),
      ],
    );
  }

  // -----------------------------------------------------------
  //            MONTHLY SECTION
  // -----------------------------------------------------------

  Widget _buildMonthly(Report monthly, List<Report> weeklyList,
      ReportProvider provider, bool isExpanded) {
    return Column(
      children: [
        ...weeklyList.map((week) {
          final dailyInWeek = provider.getDailyReportsForWeek(week);

          return Card(
            margin: const EdgeInsets.symmetric(vertical: 6, horizontal: 12),
            elevation: 2,
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12)),
            child: Padding(
              padding: const EdgeInsets.all(12.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    "WEEKLY SALES – ${week.date.month}/${week.date.day}",
                    style: const TextStyle(
                        fontWeight: FontWeight.bold, fontSize: 15),
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        "${week.date.year}-${week.date.month.toString().padLeft(2, '0')}-${week.date.day.toString().padLeft(2, '0')}",
                      ),
                      Text(
                        "₱${week.totalSales.toStringAsFixed(2)}",
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  // DAILY INSIDE WEEK
                  ...dailyInWeek.map((daily) {
                    return Container(
                      margin: const EdgeInsets.symmetric(vertical: 4),
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: Colors.grey[50],
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            "DAILY SALES – ${daily.date.month}/${daily.date.day}",
                            style: const TextStyle(
                                fontWeight: FontWeight.w600),
                          ),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                "${daily.date.year}-${daily.date.month.toString().padLeft(2, '0')}-${daily.date.day.toString().padLeft(2, '0')}",
                                style: const TextStyle(fontSize: 13),
                              ),
                              Text(
                                "₱${daily.totalSales.toStringAsFixed(2)}",
                                style:
                                    const TextStyle(fontWeight: FontWeight.bold),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          _buildItems(daily, isExpanded),
                        ],
                      ),
                    );
                  }),
                ],
              ),
            ),
          );
        }),
        _buildTotal("Total Monthly Sales", monthly.totalSales),
      ],
    );
  }

  // -----------------------------------------------------------
  //            ITEMS LIST (only when expanded)
  // -----------------------------------------------------------

  Widget _buildItems(Report report, bool isExpanded) {
    if (!isExpanded) return const SizedBox.shrink();

    return Column(
      children: report.sales.expand((sale) => sale.items).map((item) {
        return Container(
          margin: const EdgeInsets.symmetric(vertical: 6, horizontal: 8),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.grey[50],
            borderRadius: BorderRadius.circular(12),
            boxShadow: const [
              BoxShadow(
                  color: Colors.black12, blurRadius: 4, offset: Offset(0, 2))
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                "${item.product.name} (×${item.quantity})",
                style: const TextStyle(
                    fontSize: 16, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text("Price: ₱${item.unitPrice.toStringAsFixed(2)}"),
                  Text(
                    "Subtotal: ₱${item.subtotal.toStringAsFixed(2)}",
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                ],
              ),
            ],
          ),
        );
      }).toList(),
    );
  }

  // -----------------------------------------------------------
  //            TOTAL
  // -----------------------------------------------------------

  Widget _buildTotal(String label, double total) {
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          Text(
            "$label: ",
            style: const TextStyle(
                fontWeight: FontWeight.bold, fontSize: 16),
          ),
          Text(
            "₱${total.toStringAsFixed(2)}",
            style: const TextStyle(
                fontWeight: FontWeight.bold, fontSize: 16),
          ),
        ],
      ),
    );
  }
}
