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
          return Center(child: Text('No ${type.toString().split('.').last} reports found.'));
        }

        return ListView.builder(
          itemCount: reports.length,
          itemBuilder: (context, index) {
            final report = reports[index];
            return ExpansionPanelList(
              expansionCallback: (panelIndex, isExpanded) {
                provider.toggleExpansion(type, index);
              },
              children: [
                ExpansionPanel(
                  headerBuilder: (BuildContext context, bool isExpanded) {
                    return ListTile(
                      title: Text(report.title == 'Daily Sales'
                          ? '${report.title} - ${report.date.month}/${report.date.day}'
                          : report.title),
                      subtitle: Text(
                          '${report.date.year}-${report.date.month.toString().padLeft(2, '0')}-${report.date.day.toString().padLeft(2, '0')}'),
                      trailing: Text('₱${report.totalSales.toStringAsFixed(2)}',
                          style: Theme.of(context)
                              .textTheme
                              .titleMedium
                              ?.copyWith(fontWeight: FontWeight.bold)),
                    );
                  },
                   body: _buildReportBody(context, report, provider, expandedList[index]),
                   isExpanded: expandedList[index],
                ),
              ],
            );
          },
        );
      },
    );
  }

  Widget _buildReportBody(BuildContext context, Report report, ReportProvider provider, bool isExpanded) {
    if (report.title.contains('Weekly')) {
      final dailyReportsForWeek = provider.getDailyReportsForWeek(report);
      return _buildWeeklyReportBody(dailyReportsForWeek, report, isExpanded);
    } else if (report.title.contains('Monthly')) {
      final weeklyReportsForMonth = provider.getWeeklyReportsForMonth(report);
      return _buildMonthlyReportBody(weeklyReportsForMonth, report, isExpanded);
    } else {
      return _buildDailyReportBody(report, isExpanded);
    }
  }

  Widget _buildWeeklyReportBody(List<Report> dailyReports, Report weeklyReport, bool isExpanded) {
    return Column(
      children: [
        ...dailyReports.map((dailyReport) {
          return Card(
            elevation: 2,
            margin: const EdgeInsets.symmetric(vertical: 4, horizontal: 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ListTile(
                  title: Text(
                      'Daily Sales - ${dailyReport.date.month}/${dailyReport.date.day}'),
                  dense: true,
                  trailing: Text(
                      '₱${dailyReport.totalSales.toStringAsFixed(2)}', style: const TextStyle(fontWeight: FontWeight.bold)),
                ),
                _buildSalesDataTable(dailyReport, isExpanded),
              ],
            ),
          );
        }),
        _buildTotalSalesRow('Total Weekly Sales', weeklyReport.totalSales),
      ],
    );
  }

  Widget _buildMonthlyReportBody(List<Report> weeklyReports, Report monthlyReport, bool isExpanded) {
    return Column(
      children: [
        ...weeklyReports.map((weeklyReport) {
          DateTime weekStart = weeklyReport.date;
          DateTime weekEnd = weekStart.add(const Duration(days: 6));
          return Card(
            elevation: 1,
            margin: const EdgeInsets.symmetric(vertical: 4, horizontal: 8),
            child: Column(
              children: [
                ListTile(
                  title: Text(
                      'Week of ${weekStart.month.toString().padLeft(2, '0')}/${weekStart.day.toString().padLeft(2, '0')} - ${weekEnd.month.toString().padLeft(2, '0')}/${weekEnd.day.toString().padLeft(2, '0')}'),
                  trailing: Text(
                      '₱${weeklyReport.totalSales.toStringAsFixed(2)}', style: const TextStyle(fontWeight: FontWeight.w500)),
                ),
                _buildSalesDataTable(weeklyReport, isExpanded),
              ],
            ),
          );
        }),
        _buildTotalSalesRow('Total Monthly Sales', monthlyReport.totalSales),
      ],
    );
  }

  Widget _buildDailyReportBody(Report report, bool isExpanded) {
    return Column(
      children: [
        _buildSalesDataTable(report, isExpanded),
        _buildTotalSalesRow('Total Sales', report.totalSales),
      ],
    );
  }

  Widget _buildSalesDataTable(Report report, bool isExpanded) {
    if (!isExpanded) return const SizedBox.shrink();
    return Column(
      children: report.sales.map((sale) {
        return DataTable(
          columns: const [
            DataColumn(label: Text('Item')),
            DataColumn(label: Text('Qty')),
            DataColumn(label: Text('Price')),
            DataColumn(label: Text('Subtotal')),
          ],
          rows: sale.items.map((item) {
            return DataRow(
              cells: [
                DataCell(Row(
                  children: [
                    Icon(item.product.icon ?? Icons.shopping_cart, size: 16),
                    const SizedBox(width: 8),
                    Expanded(child: Text(item.product.name, overflow: TextOverflow.ellipsis)),
                  ],
                )),
                DataCell(Text(item.quantity.toString())),
                DataCell(Text('₱${item.unitPrice.toStringAsFixed(2)}')),
                DataCell(Text('₱${item.subtotal.toStringAsFixed(2)}')),
              ],
            );
          }).toList(),
        );
      }).toList(),
    );
  }

  Widget _buildTotalSalesRow(String label, double total) {
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          Text('$label: ',
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
          Text('₱${total.toStringAsFixed(2)}',
              style:
                  const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
        ],
      ),
    );
  }
}
