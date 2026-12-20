import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:sample/config/api.dart';
import 'package:sample/screens/chat_screen.dart';
import 'package:sample/screens/group_details_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'activity_screen.dart';
import 'friends_screen.dart';
import 'profile_screen.dart';
import 'create_group_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int selectedIndex = 0;

  bool isLoading = true;
  Map<String, dynamic> homeData = {};
  String currencySymbol = "₹";

  @override
  void initState() {
    super.initState();
    fetchHomeData();
    _loadCurrencySymbol();
  }

  Future<void> _loadCurrencySymbol() async {
    final prefs = await SharedPreferences.getInstance();
    final currency = prefs.getString("currency") ?? "INR (₹)";
    final match = RegExp(r'\((.+)\)').firstMatch(currency);

    setState(() {
      currencySymbol = match != null ? match.group(1)! : "₹";
    });
  }

  Future<void> fetchHomeData() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      String? token = prefs.getString("token");

      final response = await http.get(
        Uri.parse("${ApiConfig.baseUrl}/home"),
        headers: {
          "Content-Type": "application/json",
          "Authorization": "Bearer $token",
        },
      );

      if (response.statusCode == 200) {
        homeData = jsonDecode(response.body);
      }
    } catch (e) {
      debugPrint(e.toString());
    }

    setState(() {
      isLoading = false;
    });
  }

  Future<void> goToCreateGroup() async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const CreateGroupScreen(),
      ),
    );

    if (result == true) {
      fetchHomeData();
    }
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      buildHomePage(),
      const ActivityScreen(),
      const ChatScreen(),
      const FriendsScreen(),
      ProfileScreen(
        onBack: () => setState(() => selectedIndex = 0),
      ),
    ];

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;

        final shouldExit = await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Text("Exit App"),
            content: const Text(
              "Are you sure you want to exit the app?",
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(false),
                child: const Text("Cancel"),
              ),
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(true),
                child: const Text(
                  "Exit",
                  style: TextStyle(
                    color: Colors.red,
                  ),
                ),
              ),
            ],
          ),
        );

        if (shouldExit == true) {
          SystemNavigator.pop();
        }
      },
      child: Scaffold(
        body: isLoading
            ? const Center(
          child: CircularProgressIndicator(),
        )
            : IndexedStack(
          index: selectedIndex,
          children: pages,
        ),
        bottomNavigationBar: BottomNavigationBar(
          currentIndex: selectedIndex,
          type: BottomNavigationBarType.fixed,
          onTap: (index) {
            if (index == 0 && selectedIndex != 0) {
              _loadCurrencySymbol();
            }

            setState(() {
              selectedIndex = index;
            });
          },
          items: const [
            BottomNavigationBarItem(
              icon: Icon(Icons.home_rounded),
              label: "Home",
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.receipt_long_rounded),
              label: "Activity",
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.smart_toy_outlined),
              label: "AI Chat",
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.group_rounded),
              label: "Friends",
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.person_rounded),
              label: "Profile",
            ),
          ],
        ),
      ),
    );
  }

  Widget buildHomePage() {
    final groups = homeData["groups"] ?? [];
    final friends = homeData["friends"] ?? [];
    final cardColor = Theme.of(context).cardColor;

    return SafeArea(
      child: RefreshIndicator(
        onRefresh: fetchHomeData,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 10),

              // GREETING
              Text(
                "Hi ${homeData["userName"] ?? "User"} 👋",
                style: const TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                ),
              ),

              const SizedBox(height: 8),

              const Text(
                "Manage your shared expenses easily",
                style: TextStyle(
                  color: Colors.grey,
                  fontSize: 16,
                ),
              ),

              const SizedBox(height: 25),

              // =========================================================
              // STEP 1 - TOTAL BALANCE CARD
              // =========================================================
              Builder(
                builder: (context) {
                  final totalBalance =
                  (homeData["totalBalance"] ?? 0).toDouble();

                  final absoluteBalance = totalBalance.abs();

                  final formattedBalance =
                      "$currencySymbol ${absoluteBalance.toStringAsFixed(0)}";

                  final balanceText = totalBalance > 0
                      ? "↑ You're owed $formattedBalance"
                      : totalBalance < 0
                      ? "↓ You owe $formattedBalance"
                      : "✓ You're all settled";

                  return Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          Color(0xff044580),
                          Color(0xff0A5CA8),
                        ],
                      ),
                      borderRadius: BorderRadius.circular(24),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // HEADER
                        Row(
                          mainAxisAlignment:
                          MainAxisAlignment.spaceBetween,
                          children: [
                            const Text(
                              "Total Balance",
                              style: TextStyle(
                                color: Colors.white70,
                                fontSize: 16,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            const Icon(
                              Icons.more_horiz,
                              color: Colors.white70,
                              size: 24,
                            ),
                          ],
                        ),

                        const SizedBox(height: 12),

                        // BALANCE
                        Text(
                          formattedBalance,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 36,
                            fontWeight: FontWeight.bold,
                          ),
                        ),

                        const SizedBox(height: 10),

                        // STATUS
                        Text(
                          balanceText,
                          style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 15,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),

              const SizedBox(height: 18),

              // =========================================================
              // STEP 2 - YOU OWE / YOU GET
              // =========================================================
              Row(
                children: [
                  Expanded(
                    child: balanceCard(
                      title: "You Owe",
                      amount:
                      "$currencySymbol ${homeData["youOwe"] ?? 0}",
                      color: Colors.red,
                      icon: Icons.arrow_downward_rounded,
                      cardColor: cardColor,
                      onTap: () => _showBalanceSheet(
                        title: "You Owe",
                        accentColor: Colors.red,
                        entries: (friends as List)
                            .where(
                              (f) => f["type"] == "you_owe",
                        )
                            .toList(),
                        emptyMessage:
                        "You don't owe anyone right now 🎉",
                      ),
                    ),
                  ),

                  const SizedBox(width: 15),

                  Expanded(
                    child: balanceCard(
                      title: "You Get",
                      amount:
                      "$currencySymbol ${homeData["youGet"] ?? 0}",
                      color: Colors.green,
                      icon: Icons.arrow_upward_rounded,
                      cardColor: cardColor,
                      onTap: () => _showBalanceSheet(
                        title: "You Get",
                        accentColor: Colors.green,
                        entries: (friends as List)
                            .where(
                              (f) => f["type"] == "owes_you",
                        )
                            .toList(),
                        emptyMessage:
                        "Nobody owes you anything right now.",
                      ),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 28),

              // =========================================================
              // GROUP HEADER
              // =========================================================
              Row(
                mainAxisAlignment:
                MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    "Groups",
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  TextButton(
                    onPressed: goToCreateGroup,
                    child: const Text("Create"),
                  ),
                ],
              ),

              const SizedBox(height: 12),

              // =========================================================
              // EMPTY GROUP STATE
              // =========================================================
              if (groups.isEmpty)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(25),
                  decoration: BoxDecoration(
                    color: cardColor,
                    borderRadius: BorderRadius.circular(22),
                  ),
                  child: Column(
                    children: [
                      Icon(
                        Icons.group_off_rounded,
                        size: 70,
                        color: Colors.grey.shade400,
                      ),

                      const SizedBox(height: 15),

                      const Text(
                        "No Groups Yet",
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                        ),
                      ),

                      const SizedBox(height: 8),

                      const Text(
                        "Create your first group and split expenses easily",
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Colors.grey,
                        ),
                      ),

                      const SizedBox(height: 18),

                      SizedBox(
                        width: double.infinity,
                        height: 50,
                        child: ElevatedButton(
                          onPressed: goToCreateGroup,
                          style: ElevatedButton.styleFrom(
                            backgroundColor:
                            const Color(0xff044580),
                            shape: RoundedRectangleBorder(
                              borderRadius:
                              BorderRadius.circular(16),
                            ),
                          ),
                          child: const Text(
                            "Create Group",
                            style: TextStyle(
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

              // =========================================================
              // STEP 3 - GROUP LIST
              // =========================================================
              if (groups.isNotEmpty)
                ...groups.map<Widget>((group) {
                  final double balance =
                  (group["balance"] ?? 0).toDouble();

                  return GestureDetector(
                    onTap: () async {
                      final result = await Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => GroupDetailsScreen(
                            groupId: group["id"],
                            groupName: group["name"],
                          ),
                        ),
                      );

                      if (result == true) {
                        await fetchHomeData();
                      }
                    },
                    child: groupTile(
                      icon: Icons.group_rounded,
                      title: group["name"] ?? "",
                      subtitle:
                      "${group["members"] ?? 0} members",
                      amount:
                      "$currencySymbol ${balance.abs().toStringAsFixed(0)}",
                      balance: balance,
                      color: balance > 0
                          ? Colors.green
                          : balance < 0
                          ? Colors.red
                          : Colors.grey,
                      cardColor: cardColor,
                    ),
                  );
                }).toList(),

              const SizedBox(height: 28),

              // const Text(
              //   "Friends",
              //   style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
              // ),

              // const SizedBox(height: 15),
              //
              // if (friends.isEmpty)
              //   Container(
              //     width: double.infinity,
              //     padding: const EdgeInsets.all(18),
              //     decoration: BoxDecoration(
              //       color: cardColor,
              //       borderRadius: BorderRadius.circular(20),
              //     ),
              //     child: const Text(
              //       "No friends added yet",
              //       style: TextStyle(color: Colors.grey),
              //     ),
              //   ),
              //
              // if (friends.isNotEmpty)
              //   ...friends.map<Widget>((friend) {
              //     return friendTile(
              //       friend["type"] == "owes_you"
              //           ? "${friend["name"]} owes you"
              //           : "You owe ${friend["name"]}",
              //       "$currencySymbol ${friend["amount"]}",
              //       friend["type"] == "owes_you" ? Colors.green : Colors.red,
              //     );
              //   }).toList(),

              const SizedBox(height: 90),
            ],
          ),
        ),
      ),
    );
  }

  // =========================================================
  // BALANCE BOTTOM SHEET
  // =========================================================
  void _showBalanceSheet({
    required String title,
    required Color accentColor,
    required List entries,
    required String emptyMessage,
  }) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(24),
        ),
      ),
      builder: (ctx) {
        final cardColor = Theme.of(ctx).cardColor;

        return DraggableScrollableSheet(
          expand: false,
          initialChildSize: entries.isEmpty ? 0.35 : 0.5,
          minChildSize: 0.3,
          maxChildSize: 0.85,
          builder: (_, scrollController) => Column(
            children: [
              const SizedBox(height: 12),

              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),

              const SizedBox(height: 16),

              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                ),
                child: Row(
                  children: [
                    Container(
                      width: 10,
                      height: 10,
                      decoration: BoxDecoration(
                        color: accentColor,
                        shape: BoxShape.circle,
                      ),
                    ),

                    const SizedBox(width: 8),

                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 12),

              const Divider(height: 1),

              Expanded(
                child: entries.isEmpty
                    ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(
                      emptyMessage,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Colors.grey,
                        fontSize: 15,
                      ),
                    ),
                  ),
                )
                    : ListView.separated(
                  controller: scrollController,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  itemCount: entries.length,
                  separatorBuilder:
                      (context, index) =>
                  const SizedBox(height: 8),
                  itemBuilder: (_, i) {
                    final entry = entries[i];

                    final isOwedByThem =
                        entry["type"] == "owes_you";

                    return Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 14,
                      ),
                      decoration: BoxDecoration(
                        color: cardColor,
                        borderRadius:
                        BorderRadius.circular(16),
                      ),
                      child: Row(
                        children: [
                          CircleAvatar(
                            backgroundColor:
                            const Color(0xffE3EEF9),
                            child: Text(
                              (entry["name"]
                              as String? ??
                                  "?")
                                  .substring(0, 1)
                                  .toUpperCase(),
                              style: const TextStyle(
                                color: Color(0xff044580),
                                fontWeight:
                                FontWeight.bold,
                              ),
                            ),
                          ),

                          const SizedBox(width: 14),

                          Expanded(
                            child: Column(
                              crossAxisAlignment:
                              CrossAxisAlignment.start,
                              children: [
                                Text(
                                  entry["name"] ?? "",
                                  style:
                                  const TextStyle(
                                    fontWeight:
                                    FontWeight.w600,
                                    fontSize: 15,
                                  ),
                                ),

                                Text(
                                  isOwedByThem
                                      ? "owes you"
                                      : "you owe",
                                  style:
                                  const TextStyle(
                                    color: Colors.grey,
                                    fontSize: 13,
                                  ),
                                ),
                              ],
                            ),
                          ),

                          Text(
                            formatAmount(entry["amount"]),
                            style: TextStyle(
                              color: accentColor,
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  // =========================================================
  // STEP 2 - BALANCE CARD
  // =========================================================
  Widget balanceCard({
    required String title,
    required String amount,
    required Color color,
    required IconData icon,
    required Color cardColor,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: cardColor,
          borderRadius: BorderRadius.circular(22),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // HEADER
            Row(
              children: [
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: color.withOpacity(0.10),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    icon,
                    color: color,
                    size: 18,
                  ),
                ),

                const SizedBox(width: 8),

                Expanded(
                  child: Text(
                    title,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),

                const Icon(
                  Icons.chevron_right_rounded,
                  size: 20,
                  color: Colors.grey,
                ),
              ],
            ),

            const SizedBox(height: 16),

            // AMOUNT
            Text(
              amount,
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 24,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // =========================================================
  // STEP 3 - GROUP TILE
  // =========================================================
  Widget groupTile({
    required IconData icon,
    required String title,
    required String subtitle,
    required String amount,
    required double balance,
    required Color color,
    required Color cardColor,
  }) {
    final String status = balance > 0
        ? "You get"
        : balance < 0
        ? "You owe"
        : "Settled";

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        children: [
          Row(
            children: [
              // GROUP ICON
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: const Color(0xffE3EEF9),
                  borderRadius: BorderRadius.circular(15),
                ),
                child: Icon(
                  icon,
                  color: const Color(0xff044580),
                  size: 25,
                ),
              ),

              const SizedBox(width: 14),

              // GROUP INFORMATION
              Expanded(
                child: Column(
                  crossAxisAlignment:
                  CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.bold,
                      ),
                    ),

                    const SizedBox(height: 4),

                    Text(
                      subtitle,
                      style: const TextStyle(
                        color: Colors.grey,
                        fontSize: 15,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(width: 10),

              // BALANCE
              Column(
                crossAxisAlignment:
                CrossAxisAlignment.end,
                children: [
                  Text(
                    amount,
                    style: TextStyle(
                      color: color,
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                    ),
                  ),

                  const SizedBox(height: 3),

                  Text(
                    status,
                    style: TextStyle(
                      color: color,
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ],
          ),

          const SizedBox(height: 16),

          Divider(
            height: 1,
            color: Colors.grey.withOpacity(0.12),
          ),

          const SizedBox(height: 12),

          // BOTTOM SECTION
          Row(
            children: [
              const Icon(
                Icons.account_balance_wallet_outlined,
                size: 18,
                color: Colors.grey,
              ),

              const SizedBox(width: 7),

              const Expanded(
                child: Text(
                  "Your balance",
                  style: TextStyle(
                    color: Colors.grey,
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),

              const Text(
                "Tap to view group",
                style: TextStyle(
                  color: Color(0xff044580),
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                ),
              ),

              const SizedBox(width: 3),

              const Icon(
                Icons.arrow_forward_rounded,
                size: 17,
                color: Color(0xff044580),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // =========================================================
  // FRIEND TILE
  // =========================================================
  Widget friendTile(
      String name,
      String status,
      String amount,
      Color color,
      ) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.symmetric(
        horizontal: 12,
        vertical: 6,
      ),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(16),
      ),
      child: ListTile(
        contentPadding: EdgeInsets.zero,

        // FRIEND ICON
        leading: const CircleAvatar(
          backgroundColor: Color(0xffE3EEF9),
          child: Icon(
            Icons.person,
            color: Color(0xff044580),
          ),
        ),

        // FRIEND NAME
        title: Text(
          name,
          style: const TextStyle(
            fontWeight: FontWeight.w600,
            fontSize: 22,
          ),
        ),

        // FRIEND STATUS
        subtitle: Text(
          status,
          style: const TextStyle(
            color: Colors.grey,
            fontSize: 17,
          ),
        ),

        // FRIEND AMOUNT
        trailing: Text(
          amount,
          style: TextStyle(
            color: color,
            fontWeight: FontWeight.bold,
            fontSize: 24,
          ),
        ),
      ),
    );
  }

  // =========================================================
  // FORMAT AMOUNT
  // =========================================================
  String formatAmount(dynamic value) {
    if (value == null) return '₹ 0';

    final amount = (value as num).toDouble();

    if (amount == amount.truncateToDouble()) {
      return '₹ ${amount.toStringAsFixed(0)}';
    }

    return '₹ ${amount.toStringAsFixed(2)}';
  }
}