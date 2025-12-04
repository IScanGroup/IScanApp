import 'package:flutter/material.dart';
import 'package:IScan/models/report.dart';
import 'package:IScan/models/product.dart';
import 'package:IScan/services/report_service.dart';

enum ReportType { Daily, Weekly, Monthly }

class ReportProvider with ChangeNotifier {
  final ReportService _reportService = ReportService();
  List<Report> _allReports = [];
  final Map<ReportType, List<Report>> _reports = {
    ReportType.Daily: [],
    ReportType.Weekly: [],
    ReportType.Monthly: [],
  };

  final Map<ReportType, List<bool>> _expandedState = {
    ReportType.Daily: [],
    ReportType.Weekly: [],
    ReportType.Monthly: [],
  };

  bool _isLoading = false;

  ReportProvider() {
    fetchReports();
  }

  List<Report> reportsFor(ReportType type) => _reports[type]!;
  List<bool> expansionStateFor(ReportType type) => _expandedState[type]!;
  bool get isLoading => _isLoading;

  Future<void> fetchReports() async {
    _isLoading = true;
    notifyListeners();

    _allReports = await _reportService.getReports();
    _reports[ReportType.Daily] = _allReports
        .where((r) => r.title.contains('Daily'))
        .toList();
    _reports[ReportType.Weekly] = _allReports
        .where((r) => r.title.contains('Weekly'))
        .toList();
    _reports[ReportType.Monthly] = _allReports
        .where((r) => r.title.contains('Monthly'))
        .toList();

    _expandedState[ReportType.Daily] = List<bool>.filled(
      _reports[ReportType.Daily]!.length,
      false,
    );
    _expandedState[ReportType.Weekly] = List<bool>.filled(
      _reports[ReportType.Weekly]!.length,
      false,
    );
    _expandedState[ReportType.Monthly] = List<bool>.filled(
      _reports[ReportType.Monthly]!.length,
      false,
    );

    _isLoading = false;
    notifyListeners();
  }

  void toggleExpansion(ReportType type, int index) {
    _expandedState[type]![index] = !_expandedState[type]![index];
    notifyListeners();
  }

  List<Report> getDailyReportsForWeek(Report weeklyReport) {
    DateTime weekStart = weeklyReport.date;
    DateTime weekEnd = weekStart.add(
      const Duration(days: 6, hours: 23, minutes: 59),
    );
    return _allReports
        .where(
          (r) =>
              r.title.contains('Daily') &&
              r.date.isAfter(
                weekStart.subtract(const Duration(microseconds: 1)),
              ) &&
              r.date.isBefore(weekEnd),
        )
        .toList();
  }

  List<Report> getWeeklyReportsForMonth(Report monthlyReport) {
    DateTime monthStart = DateTime(
      monthlyReport.date.year,
      monthlyReport.date.month,
      1,
    );
    DateTime monthEnd = DateTime(
      monthlyReport.date.year,
      monthlyReport.date.month + 1,
      0,
      23,
      59,
      59,
    );
    return _allReports
        .where(
          (r) =>
              r.title.contains('Weekly') &&
              r.date.isAfter(
                monthStart.subtract(const Duration(microseconds: 1)),
              ) &&
              r.date.isBefore(monthEnd),
        )
        .toList();
  }

  // Top 3 products all time (async getter)
  Future<List<MapEntry<Product, int>>> getTopProductsAllTime() async {
    return await _reportService.getTopProductsAllTime();
  }
}
