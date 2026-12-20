import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:sample/config/api.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ActivityScreen extends StatefulWidget {
  const ActivityScreen({super.key});

  @override
  State<ActivityScreen> createState() => _ActivityScreenState();
}

class _ActivityScreenState extends State<ActivityScreen>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  int selectedTab = 0; // 0 = All, 1 = You Owe, 2 = You Get

  bool isLoading = true;
  List<Map<String, dynamic>> activities = [];

  static const List<String> months = [
    "Jan", "Feb", "Mar", "Apr", "May", "Jun",
    "Jul", "Aug", "Sep", "Oct", "Nov", "Dec",
  ];

  @override
  void initState() {
    super.initState();
    fetchActivity();
  }

  Future<void> fetchActivity() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString("token") ?? "";

      final response = await http.get(
        Uri.parse("${ApiConfig.baseUrl}/activity"),
        headers: {
          "Content-Type": "application/json",
          "Authorization": "Bearer $token",
        },
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        activities = List<Map<String, dynamic>>.from(
          data["activities"] ?? [],
        );
      }
    } catch (e) {
      debugPrint(e.toString());
    }

    if (!mounted) return;

    setState(() {
      isLoading = false;
    });
  }

  List<Map<String, dynamic>> filterList(List<Map<String, dynamic>> data) {
    if (selectedTab == 0) return data;
    if (selectedTab == 1) return data.where((e) => e["type"] == "owe").toList();
    return data.where((e) => e["type"] == "get").toList();
  }

  String formatDate(DateTime date) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final day = DateTime(date.year, date.month, date.day);

    if (day == today) return "Today";
    return "${date.day} ${months[date.month - 1]}";
  }

  String formatAmount(dynamic value) {
    final amount = (value as num).toDouble();
    if (amount == amount.truncateToDouble()) {
      return "₹${amount.toStringAsFixed(0)}";
    }
    return "₹${amount.toStringAsFixed(2)}";
  }

  @override
  Widget build(BuildContext context) {
    super.build(context); // required by AutomaticKeepAliveClientMixin

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final weekStart = today.subtract(const Duration(days: 7));

    final filtered = filterList(activities);

    final List<Map<String, dynamic>> week = [];
    final List<Map<String, dynamic>> month = [];
    final List<Map<String, dynamic>> earlier = [];

    for (final item in filtered) {
      final date = DateTime.parse(item["created_at"] as String);

      if (date.isAfter(weekStart)) {
        week.add(item);
      } else if (date.year == now.year && date.month == now.month) {
        month.add(item);
      } else {
        earlier.add(item);
      }
    }

    final cardColor = Theme.of(context).cardColor;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      floatingActionButton: FloatingActionButton(
        backgroundColor: const Color(0xff044580),
        onPressed: () {},
        child: const Icon(Icons.add, color: Colors.white),
      ),

      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: const [
                  Text(
                    "Activity",
                    style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold),
                  ),
                  Icon(Icons.filter_list),
                ],
              ),

              const SizedBox(height: 20),

              Row(
                children: [
                  buildTab("All", 0, isDark),
                  buildTab("You Owe", 1, isDark),
                  buildTab("You Get Back", 2, isDark),
                ],
              ),

              const SizedBox(height: 20),

              Expanded(
                child: isLoading
                    ? const Center(child: CircularProgressIndicator())
                    : RefreshIndicator(
                  onRefresh: fetchActivity,
                  child: filtered.isEmpty
                      ? ListView(
                    children: const [
                      SizedBox(height: 80),
                      Center(
                        child: Text(
                          "No activity yet",
                          style: TextStyle(color: Colors.grey),
                        ),
                      ),
                    ],
                  )
                      : ListView(
                    children: [
                      if (week.isNotEmpty) ...[
                        sectionTitle("This Week"),
                        const SizedBox(height: 12),
                        ...week.map((e) => activityTile(e, cardColor)),
                        const SizedBox(height: 20),
                      ],
                      if (month.isNotEmpty) ...[
                        sectionTitle("This Month"),
                        const SizedBox(height: 12),
                        ...month.map((e) => activityTile(e, cardColor)),
                        const SizedBox(height: 20),
                      ],
                      if (earlier.isNotEmpty) ...[
                        sectionTitle("Earlier"),
                        const SizedBox(height: 12),
                        ...earlier.map((e) => activityTile(e, cardColor)),
                      ],
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget sectionTitle(String title) {
    return Text(
      title,
      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
    );
  }

  Widget buildTab(String title, int index, bool isDark) {
    final bool selected = selectedTab == index;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => selectedTab = index),
        child: Container(
          margin: const EdgeInsets.only(right: 8),
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: selected
                ? const Color(0xff044580)
                : (isDark ? const Color(0xff2A2A2A) : Colors.white),
            borderRadius: BorderRadius.circular(30),
          ),
          child: Center(
            child: Text(
              title,
              style: TextStyle(
                color: selected
                    ? Colors.white
                    : (isDark ? Colors.white70 : Colors.black87),
                fontWeight: FontWeight.w600,
                fontSize: 13,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget activityTile(Map<String, dynamic> item, Color cardColor) {
    final bool isOwe = item["type"] == "owe";
    final Color color = isOwe ? Colors.red : Colors.green;
    final date = DateTime.parse(item["created_at"] as String);

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 24,
            backgroundColor: color.withValues(alpha: .12),
            child: Icon(
              isOwe
                  ? Icons.arrow_downward_rounded
                  : Icons.arrow_upward_rounded,
              color: color,
            ),
          ),

          const SizedBox(width: 14),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item["title"] as String,
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                ),
                const SizedBox(height: 4),
                Text(
                  "Paid by ${item["paidBy"]}",
                  style: const TextStyle(color: Colors.grey, fontSize: 13),
                ),
              ],
            ),
          ),

          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                formatAmount(item["amount"]),
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 15,
                  color: color,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                formatDate(date),
                style: const TextStyle(color: Colors.grey, fontSize: 12),
              ),
            ],
          ),
        ],
      ),
    );
  }
}