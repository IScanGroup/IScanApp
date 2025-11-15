import 'package:IScan/models/sale.dart';

class Report {
  final int id;
  final String title;
  final String description;
  final DateTime date;
  final double totalSales;
  final List<Sale> sales;

  Report({
    required this.id,
    required this.title,
    required this.description,
    required this.date,
    required this.totalSales,
    this.sales = const [],
  });
}
