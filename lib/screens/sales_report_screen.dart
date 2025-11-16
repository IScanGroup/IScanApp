import 'package:flutter/material.dart';
import 'package:IScan/providers/report_provider.dart';
import 'package:IScan/screens/sales_report.dart';
import 'package:provider/provider.dart';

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
                  title: const Text('Transaction History'),
                  pinned: true,
                  floating: true,
                  backgroundColor: const Color(0xFF188654),

                  bottom: PreferredSize(
                    preferredSize: const Size.fromHeight(48),
                    child: Container(
                      color: const Color(0xFF188654), // ensures no white strip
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
                // New composite screen for each tab: chart + list
                SalesReport(type: ReportType.Daily),
                SalesReport(type: ReportType.Weekly),
                SalesReport(type: ReportType.Monthly),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// (sales_report.dart is imported at top)
