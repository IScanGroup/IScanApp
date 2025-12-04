import 'package:IScan/models/report.dart';
import 'package:IScan/models/sale.dart';
import 'package:IScan/models/product.dart';
import 'package:IScan/services/sale_service.dart';

class ReportService {
  final SaleService _saleService = SaleService();
  final SaleItemService _saleItemService = SaleItemService();

  Future<List<Report>> getReports() async {
    // Fetch all sales from the database
    final List<Sale> allSales = await _saleService.getAll();

    // For each sale, fetch its items
    for (final sale in allSales) {
      final items = await _saleItemService.getBySaleId(sale.id!);
      sale.items.clear();
      sale.items.addAll(items);
    }

    // Group sales by day
    Map<DateTime, List<Sale>> dailyGroups = {};
    for (final sale in allSales) {
      if (sale.createdAt == null) continue;
      final date = DateTime.parse(sale.createdAt!).toLocal();
      final day = DateTime(date.year, date.month, date.day);
      dailyGroups.putIfAbsent(day, () => []).add(sale);
    }

    List<Report> dailyReports = [];
    dailyGroups.forEach((day, sales) {
      final dailyTotal = sales
          .expand((s) => s.items)
          .fold(0.0, (sum, item) => sum + item.subtotal);
      dailyReports.add(
        Report(
          id: day.millisecondsSinceEpoch,
          title: 'Daily Sales',
          description:
              'Sales for ${day.year}-${day.month.toString().padLeft(2, '0')}-${day.day.toString().padLeft(2, '0')}',
          date: day,
          totalSales: dailyTotal,
          sales: sales,
        ),
      );
    });

    // Group daily reports by week
    Map<String, List<Report>> weeklyGroups = {};
    for (final report in dailyReports) {
      final weekStart = report.date.subtract(
        Duration(days: report.date.weekday - 1),
      );
      final key =
          '${weekStart.year}-${weekStart.month.toString().padLeft(2, '0')}-${weekStart.day.toString().padLeft(2, '0')}';
      weeklyGroups.putIfAbsent(key, () => []).add(report);
    }

    List<Report> weeklyReports = [];
    weeklyGroups.forEach((weekKey, reports) {
      final weekStart = reports.first.date.subtract(
        Duration(days: reports.first.date.weekday - 1),
      );
      final weeklyTotal = reports.fold(0.0, (sum, r) => sum + r.totalSales);
      final allSales = reports.expand((r) => r.sales).toList();
      weeklyReports.add(
        Report(
          id: weekStart.millisecondsSinceEpoch,
          title: 'Weekly Sales',
          description:
              'Sales for week of ${weekStart.year}-${weekStart.month.toString().padLeft(2, '0')}-${weekStart.day.toString().padLeft(2, '0')}',
          date: weekStart,
          totalSales: weeklyTotal,
          sales: allSales,
        ),
      );
    });

    // Group weekly reports by month
    Map<String, List<Report>> monthlyGroups = {};
    for (final report in weeklyReports) {
      final monthStart = DateTime(report.date.year, report.date.month, 1);
      final key =
          '${monthStart.year}-${monthStart.month.toString().padLeft(2, '0')}';
      monthlyGroups.putIfAbsent(key, () => []).add(report);
    }

    List<Report> monthlyReports = [];
    monthlyGroups.forEach((monthKey, reports) {
      final monthStart = DateTime(
        reports.first.date.year,
        reports.first.date.month,
        1,
      );
      final monthlyTotal = reports.fold(0.0, (sum, r) => sum + r.totalSales);
      final allSales = reports.expand((r) => r.sales).toList();
      monthlyReports.add(
        Report(
          id: monthStart.millisecondsSinceEpoch,
          title: 'Monthly Sales',
          description:
              'Sales for month ${monthStart.year}-${monthStart.month.toString().padLeft(2, '0')}',
          date: monthStart,
          totalSales: monthlyTotal,
          sales: allSales,
        ),
      );
    });

    // Sort reports by date descending
    dailyReports.sort((a, b) => b.date.compareTo(a.date));
    weeklyReports.sort((a, b) => b.date.compareTo(a.date));
    monthlyReports.sort((a, b) => b.date.compareTo(a.date));

    return [...dailyReports, ...weeklyReports, ...monthlyReports];
  }

  /// Returns the top 3 products by quantity sold (all time)
  Future<List<MapEntry<Product, int>>> getTopProductsAllTime() async {
    final List<Sale> allSales = await _saleService.getAll();
    final Map<int, Product> productMap = {};
    final Map<Product, int> productCounts = {};
    for (final sale in allSales) {
      final items = await _saleItemService.getBySaleId(sale.id!);
      for (final item in items) {
        // Use product id as key for uniqueness
        final product = item.product;
        productMap[product.id!] = product;
        productCounts[product] = (productCounts[product] ?? 0) + item.quantity;
      }
    }
    final sorted = productCounts.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    return sorted.take(3).toList();
  }
}
