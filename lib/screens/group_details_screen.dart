import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:sample/config/api.dart';
import 'package:sample/screens/add_expense_screen.dart';
import 'package:sample/screens/add_member_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'expense_details_screen.dart';
import 'invite_people_screen.dart';

class GroupDetailsScreen extends StatefulWidget {

  final int groupId;
  final String groupName;

  const GroupDetailsScreen({
    super.key,
    required this.groupId,
    required this.groupName,
  });

  @override
  State<GroupDetailsScreen> createState() =>
      _GroupDetailsScreenState();
}

class _GroupDetailsScreenState
    extends State<GroupDetailsScreen> {
  bool isUpdated = false;
  Map<String, dynamic>? groupData;

  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    fetchGroupDetails();
  }

  Future<void> fetchGroupDetails() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      String? token = prefs.getString("token");
      final response = await http.get(
        Uri.parse(
          "${ApiConfig.baseUrl}/groups/${widget.groupId}",
        ),
        headers: {
          "Content-Type": "application/json",
          "Authorization": "Bearer $token",
        },
      );

      if (!mounted) return;

      if (response.statusCode == 200) {

        setState(() {

          groupData =
              jsonDecode(response.body);

          isLoading = false;
        });

      } else {
        setState(() {
          isLoading = false;
        });
      }
    } catch (e) {
      debugPrint(e.toString());
      if (!mounted) return;
      setState(() {
        isLoading = false;
      });
    }
  }

  Future<void> _shareInvite() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString("token") ?? "";

      final response = await http.get(
        Uri.parse("${ApiConfig.baseUrl}/groups/${widget.groupId}/invite"),
        headers: {
          "Content-Type": "application/json",
          "Authorization": "Bearer $token",
        },
      );

      if (!mounted) return;

      if (response.statusCode == 200) {
        final body = jsonDecode(response.body);
        final inviteUrl = body["data"]["inviteUrl"] as String;
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => InvitePeopleScreen(inviteLink: inviteUrl),
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Failed to generate invite link.")),
        );
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Something went wrong.")),
      );
    }
  }

  Future<void> _deleteGroup() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text("Delete Group"),
        content: const Text("This will delete the group and all its expenses."),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text("Cancel"),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text("Delete", style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString("token") ?? "";

      final response = await http.delete(
        Uri.parse("${ApiConfig.baseUrl}/groups/${widget.groupId}"),
        headers: {"Authorization": "Bearer $token"},
      );

      if (!mounted) return;

      if (response.statusCode == 200) {
        Navigator.pop(context, true);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(jsonDecode(response.body)["error"])),
        );
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Something went wrong.")),
      );
    }
  }

  String fmt(dynamic v) {
    if (v == null) return '₹ 0';
    final n = (v as num).toDouble();
    return n == n.truncateToDouble()
        ? '₹ ${n.toStringAsFixed(0)}'
        : '₹ ${n.toStringAsFixed(2)}';
  }

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) Navigator.pop(context, isUpdated);
      },
      child: Scaffold(

        bottomNavigationBar: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),

            child: Row(
              children: [

                Expanded(
                  child: OutlinedButton.icon(

                    style: OutlinedButton.styleFrom(
                      foregroundColor: const Color(0xff044580),
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      side: const BorderSide(
                        color: Color(0xff044580),
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius:
                        BorderRadius.circular(14),
                      ),
                    ),

                    onPressed: () async {

                      final result = await Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => AddExpenseScreen(
                            groupId: widget.groupId,
                            members: groupData?['members'] ?? [],
                          ),
                        ),
                      );

                      if (result == true) {
                        isUpdated = true;
                        fetchGroupDetails();
                      }
                    },
                    icon:
                    const Icon(Icons.receipt_long),

                    label:
                    const Text("Add Expense"),
                  ),
                ),

                const SizedBox(width: 12),

                Expanded(
                  child: ElevatedButton.icon(

                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xff044580),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius:
                        BorderRadius.circular(14),
                      ),
                    ),

                    onPressed: () async {
                      await Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => AddMemberScreen(
                            groupId: widget.groupId,
                            members: groupData?['members'] ?? [],
                          ),
                        ),
                      );
                      isUpdated = true;
                      fetchGroupDetails();
                    },

                    icon:
                    const Icon(Icons.group_add),

                    label:
                    const Text("Add Member"),
                  ),
                ),
              ],
            ),
          ),
        ),

        appBar: AppBar(
          elevation: 0,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back),
            onPressed: () => Navigator.pop(context, isUpdated),
          ),
          title: Text(
            groupData?['name'] ?? "",
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
          centerTitle: true,
          actions: [
            IconButton(
              tooltip: "Invite via link",
              icon: const Icon(Icons.share_outlined),
              onPressed: _shareInvite,
            ),
            if (groupData?['isCreator'] == true)
              IconButton(
                tooltip: "Delete group",
                icon: const Icon(Icons.delete_outline, color: Colors.red),
                onPressed: _deleteGroup,
              ),
          ],
        ),

        body: SingleChildScrollView(

          padding:
          const EdgeInsets.symmetric(
            horizontal: 18,
          ),

          child: Column(

            crossAxisAlignment:
            CrossAxisAlignment.start,

            children: [

              const SizedBox(height: 10),

              /// HEADER
              Row(
                children: [

                  const CircleAvatar(
                    radius: 40,
                    backgroundColor: Color(0xffE3EEF9),
                    child: Icon(
                      Icons.group,
                      size: 40,
                      color: Color(0xff044580),
                    ),
                  ),

                  const SizedBox(width: 16),

                  Column(

                    crossAxisAlignment:
                    CrossAxisAlignment.start,

                    children: [

                      Text(
                        groupData?['name'] ?? "",
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight:
                          FontWeight.bold,
                        ),
                      ),

                      const SizedBox(height: 8),

                      Text(
                        "${groupData?['members']?.length ?? 0} Members",
                        style: const TextStyle(
                          color: Colors.grey,
                        ),
                      ),
                    ],
                  )
                ],
              ),

              const SizedBox(height: 24),

              /// SUMMARY CARDS
              Row(
                children: [

                  Expanded(
                    child: SummaryCard(
                      title: "Total\nExpense",
                      amount:
                      fmt(groupData?['totalExpense']),
                      amountColor:
                      const Color(0xff044580),
                    ),
                  ),

                  const SizedBox(width: 12),

                  Expanded(
                    child: SummaryCard(
                      title: "You\nOwe",
                      amount:
                      fmt(groupData?['youOwe']),
                      amountColor:
                      Colors.red,
                    ),
                  ),

                  const SizedBox(width: 12),

                  Expanded(
                    child: SummaryCard(
                      title: "You\nGet",
                      amount:
                      fmt(groupData?['youGet']),
                      amountColor:
                      Colors.green,
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 30),

              /// MEMBERS HEADER
              Text(
                "Members (${groupData?['members']?.length ?? 0})",
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),

              const SizedBox(height: 18),

              /// MEMBERS LIST
              ListView.builder(

                shrinkWrap: true,

                physics:
                const NeverScrollableScrollPhysics(),

                itemCount:
                groupData?['members']?.length ?? 0,

                itemBuilder: (context, index) {

                  final member =
                  groupData!['members'][index];

                  return MemberTile(
                    name: member['name'] ?? "",
                    email: member['email'] ?? "",
                  );
                },
              ),

              const SizedBox(height: 30),

              /// EXPENSES HEADER
              const Text(
                "Recent Expenses",
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),

              const SizedBox(height: 18),

              /// EXPENSES LIST
              ListView.builder(

                shrinkWrap: true,

                physics:
                const NeverScrollableScrollPhysics(),

                itemCount:
                groupData?['expenses']?.length ?? 0,

                itemBuilder: (context, index) {

                  final expense =
                  groupData!['expenses'][index];

                  return InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: () async {

                      final result = await Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => ExpenseDetailsScreen(
                            expenseId: expense["id"],
                            groupId: widget.groupId,
                          ),
                        ),
                      );

                      if (result == true) {
                        isUpdated = true;
                        fetchGroupDetails();
                      }
                    },
                    child: ExpenseTile(
                      title:
                      expense['title'] ?? "",
                      paidBy:
                      expense['paidBy'] ?? "",
                      amount:
                      fmt(expense['amount']),
                      date:
                      expense['date'] ?? "",
                    ),
                  );
                },
              ),

              const SizedBox(height: 100),
            ],
          ),
        ),
      ),
    );
  }
}

class SummaryCard extends StatelessWidget {

  final String title;
  final String amount;
  final Color amountColor;

  const SummaryCard({
    super.key,
    required this.title,
    required this.amount,
    required this.amountColor,
  });

  @override
  Widget build(BuildContext context) {

    return Container(

      padding: const EdgeInsets.symmetric(
        vertical: 18,
        horizontal: 8,
      ),

      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(18),
      ),

      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [

          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Colors.grey,
            ),
          ),

          const SizedBox(height: 10),

          Text(
            amount,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: amountColor,
              fontWeight: FontWeight.bold,
              fontSize: 18,
            ),
          )
        ],
      ),
    );
  }
}

class MemberTile extends StatelessWidget {

  final String name;
  final String email;

  const MemberTile({
    super.key,
    required this.name,
    required this.email,
  });

  @override
  Widget build(BuildContext context) {

    return ListTile(

      contentPadding: EdgeInsets.zero,

      leading: const CircleAvatar(
        backgroundColor: Color(0xffE3EEF9),
        child: Icon(Icons.person, color: Color(0xff044580)),
      ),

      title: Text(
        name,
        style: const TextStyle(
          fontWeight: FontWeight.w600,
        ),
      ),

      subtitle: Text(email),
    );
  }
}

class ExpenseTile extends StatelessWidget {

  final String title;
  final String paidBy;
  final String amount;
  final String date;

  const ExpenseTile({
    super.key,
    required this.title,
    required this.paidBy,
    required this.amount,
    required this.date,
  });

  @override
  Widget build(BuildContext context) {

    return Container(
      margin: const EdgeInsets.only(bottom: 12),

      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(16),
      ),

      child: ListTile(

        contentPadding: const EdgeInsets.symmetric(
          horizontal: 20,
          vertical: 10,
        ),

        leading: CircleAvatar(
          backgroundColor: Colors.green.shade100,
          child: const Icon(
            Icons.receipt,
            color: Colors.black,
          ),
        ),

        title: Text(
          title,
          style: const TextStyle(
            fontWeight: FontWeight.w600,
          ),
        ),

        subtitle: Text(paidBy),

        trailing: Column(

          mainAxisAlignment: MainAxisAlignment.center,

          crossAxisAlignment: CrossAxisAlignment.end,

          children: [

            Text(
              amount,
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 16,
              ),
            ),

            const SizedBox(height: 4),

            Text(
              date,
              style: const TextStyle(
                color: Colors.grey,
                fontSize: 12,
              ),
            ),
          ],
        ),
      ),
    );
  }
}