import 'package:iscan/models/report.dart';

class ReportService {
  Future<List<Report>> getReports() async {
    // In a real app, you would fetch this data from a database or API
    return [
      Report(
        title: 'Daily Sales',
        description: 'A summary of all sales for today.',
        date: DateTime.now(),
      ),
      Report(
        title: 'Weekly Sales',
        description: 'A summary of all sales for this week.',
        date: DateTime.now(),
      ),
      Report(
        title: 'Monthly Sales',
        description: 'A summary of all sales for this month.',
        date: DateTime.now(),
      ),
    ];
  }
}
