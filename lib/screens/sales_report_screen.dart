import 'package:flutter/material.dart';
import 'package:IScan/providers/report_provider.dart';
import 'package:IScan/widgets/report_list.dart';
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

            body: const TabBarView(
              children: [
                ReportList(type: ReportType.Daily),
                ReportList(type: ReportType.Weekly),
                ReportList(type: ReportType.Monthly),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
