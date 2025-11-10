import 'dart:math';

import 'package:flutter/material.dart';
import 'package:iscan/models/product.dart';
import 'package:iscan/models/report.dart';
import 'package:iscan/models/sale.dart';
import 'package:iscan/models/sale_item.dart';

class ReportService {
  Future<List<Report>> getReports() async {
    final products = [
      Product(id: 1, name: 'Apple', barcode: '123', price: 1.0, icon: Icons.shopping_basket),
      Product(id: 2, name: 'Banana', barcode: '456', price: 0.5, icon: Icons.shopping_basket),
      Product(id: 3, name: 'Orange', barcode: '789', price: 0.75, icon: Icons.shopping_basket),
      Product(id: 4, name: 'Milk', barcode: '111', price: 2.5, icon: Icons.local_drink),
      Product(id: 5, name: 'Bread', barcode: '222', price: 3.0, icon: Icons.bakery_dining),
    ];

    final List<Report> dailyReports = [];
    final List<Report> weeklyReports = [];
    final List<Report> monthlyReports = [];
    final Random random = Random();
    final now = DateTime.now();

    // Generate daily reports for the last 28 days
    for (int i = 0; i < 28; i++) {
      final date = now.subtract(Duration(days: i));
      final salesForDay = <Sale>[];
      final salesCount = random.nextInt(3) + 1; // 1 to 3 sales transactions for the day

      for (int j = 0; j < salesCount; j++) {
        final saleTime = date.copyWith(hour: random.nextInt(12) + 9, minute: random.nextInt(60));
        final itemsInSale = random.nextInt(4) + 1; // 1 to 5 items per sale
        final saleItems = <SaleItem>[];

        for (int k = 0; k < itemsInSale; k++) {
          final product = products[random.nextInt(products.length)];
          final quantity = random.nextInt(3) + 1;
          final unitPrice = product.price;
          final subtotal = quantity * unitPrice;

          saleItems.add(SaleItem(
            id: (i * 100) + (j * 10) + k,
            saleId: 1000 + (i * 10) + j,
            product: product,
            quantity: quantity,
            unitPrice: unitPrice,
            subtotal: subtotal,
          ));
        }
        salesForDay.add(Sale(id: 1000 + (i * 10) + j, items: saleItems, createdAt: saleTime.toIso8601String()));
      }

      if (salesForDay.isNotEmpty) {
        final dailyTotal = salesForDay.expand((s) => s.items).fold(0.0, (sum, item) => sum + item.subtotal);
        dailyReports.add(Report(
          id: i,
          title: 'Daily Sales',
          description: 'Sales for ${date.toIso8601String().substring(0, 10)}',
          date: date,
          totalSales: dailyTotal,
          sales: salesForDay,
        ));
      }
    }

    // Generate weekly reports for each Sunday in the last 28 days
    DateTime startOfWeek = now.subtract(Duration(days: now.weekday % 7));
    for (int i = 0; i < 4; i++) {
      DateTime sunday = startOfWeek.subtract(Duration(days: i * 7));
      DateTime endOfWeek = sunday.add(const Duration(days: 6, hours: 23, minutes: 59));

      final weekDailyReports = dailyReports
          .where((r) => r.date.isAfter(sunday.subtract(const Duration(microseconds: 1))) && r.date.isBefore(endOfWeek))
          .toList();
      
      if (weekDailyReports.isNotEmpty) {
        final weeklyTotal = weekDailyReports.fold(0.0, (sum, report) => sum + report.totalSales);
        final allSales = weekDailyReports.expand((r) => r.sales).toList();
        weeklyReports.add(Report(
          id: 100 + i,
          title: 'Weekly Sales',
          description: 'Sales for week of ${sunday.month}/${sunday.day}',
          date: sunday,
          totalSales: weeklyTotal,
          sales: allSales,
        ));
      }
    }

    // Generate monthly report
    final monthDailyReports = dailyReports.where((r) => r.date.month == now.month && r.date.year == now.year).toList();
    if (monthDailyReports.isNotEmpty) {
      final monthlyTotal = monthDailyReports.fold(0.0, (sum, report) => sum + report.totalSales);
      final allSales = monthDailyReports.expand((r) => r.sales).toList();
      monthlyReports.add(Report(
        id: 200,
        title: 'Monthly Sales',
        description: 'Sales for month ${now.month}',
        date: DateTime(now.year, now.month, 1),
        totalSales: monthlyTotal,
        sales: allSales,
      ));
    }

    return [...dailyReports, ...weeklyReports, ...monthlyReports];
  }
}
