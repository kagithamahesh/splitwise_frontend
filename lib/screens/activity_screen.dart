import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:sample/config/api.dart';
import 'package:shared_preferences/shared_preferences.dart';

typedef ActivityItem = Map<String, dynamic>;

class ActivityScreen extends StatefulWidget {
  const ActivityScreen({super.key});

  @override
  State<ActivityScreen> createState() => _ActivityScreenState();
}

class _ActivityScreenState extends State<ActivityScreen>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  int selectedTab = 0; // 0 = All, 1 = You Owe, 2 = You Get Back
  bool isLoading = true;
  List<ActivityItem> activities = [];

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
        activities = List<ActivityItem>.from(data["activities"] ?? []);
      }
    } catch (e) {
      debugPrint(e.toString());
    }

    if (!mounted) return;
    setState(() => isLoading = false);
  }

  List<ActivityItem> _getFilteredActivities() {
    if (selectedTab == 1) {
      return activities.where((e) => e["type"] == "owe").toList();
    }
    if (selectedTab == 2) {
      return activities.where((e) => e["type"] == "get").toList();
    }
    return activities;
  }

  String _formatDate(DateTime date) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final day = DateTime(date.year, date.month, date.day);

    if (day == today) return "Today";
    return "${date.day} ${months[date.month - 1]}";
  }

  String _formatAmount(dynamic value) {
    final amount = (value as num? ?? 0).toDouble();
    if (amount == amount.truncateToDouble()) {
      return "₹${amount.toStringAsFixed(0)}";
    }
    return "₹${amount.toStringAsFixed(2)}";
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final weekStart = today.subtract(const Duration(days: 7));

    final filtered = _getFilteredActivities();

    final weekItems = <ActivityItem>[];
    final monthItems = <ActivityItem>[];
    final earlierItems = <ActivityItem>[];

    for (final item in filtered) {
      final date = DateTime.parse(item["created_at"] as String).toLocal();
      if (date.isAfter(weekStart)) {
        weekItems.add(item);
      } else if (date.year == now.year && date.month == now.month) {
        monthItems.add(item);
      } else {
        earlierItems.add(item);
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
              const Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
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
                  _buildTab("All", 0, isDark),
                  _buildTab("You Owe", 1, isDark),
                  _buildTab("You Get Back", 2, isDark),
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
                    physics: const AlwaysScrollableScrollPhysics(),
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
                    physics: const AlwaysScrollableScrollPhysics(),
                    children: [
                      if (weekItems.isNotEmpty) ...[
                        _sectionTitle("This Week"),
                        const SizedBox(height: 12),
                        ...weekItems.map(
                              (e) => _activityTile(e, cardColor),
                        ),
                        const SizedBox(height: 20),
                      ],
                      if (monthItems.isNotEmpty) ...[
                        _sectionTitle("This Month"),
                        const SizedBox(height: 12),
                        ...monthItems.map(
                              (e) => _activityTile(e, cardColor),
                        ),
                        const SizedBox(height: 20),
                      ],
                      if (earlierItems.isNotEmpty) ...[
                        _sectionTitle("Earlier"),
                        const SizedBox(height: 12),
                        ...earlierItems.map(
                              (e) => _activityTile(e, cardColor),
                        ),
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

  Widget _sectionTitle(String title) {
    return Text(
      title,
      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
    );
  }

  Widget _buildTab(String title, int index, bool isDark) {
    final bool selected = selectedTab == index;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => selectedTab = index),
        child: Container(
          margin: EdgeInsets.only(right: index == 2 ? 0 : 8),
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

  Widget _activityTile(ActivityItem item, Color cardColor) {
    final bool isOwe = item["type"] == "owe";
    final Color color = isOwe ? Colors.red : Colors.green;
    final date = DateTime.parse(item["created_at"] as String).toLocal();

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
            backgroundColor: color.withValues(alpha: 0.12),
            child: Icon(
              isOwe ? Icons.arrow_downward_rounded : Icons.arrow_upward_rounded,
              color: color,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item["title"]?.toString() ?? "",
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  "Paid by ${item["paidBy"] ?? "Unknown"}",
                  style: const TextStyle(color: Colors.grey, fontSize: 13),
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                _formatAmount(item["amount"]),
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 15,
                  color: color,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                _formatDate(date),
                style: const TextStyle(color: Colors.grey, fontSize: 12),
              ),
            ],
          ),
        ],
      ),
    );
  }
}