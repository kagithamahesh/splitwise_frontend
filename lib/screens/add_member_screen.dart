import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../config/api.dart';
import 'invite_people_screen.dart';

class AddMemberScreen extends StatefulWidget {
  final int groupId;
  final List members;

  const AddMemberScreen({
    super.key,
    required this.groupId,
    required this.members,
  });

  @override
  State<AddMemberScreen> createState() => _AddMemberScreenState();
}

class _AddMemberScreenState
    extends State<AddMemberScreen> {

  final TextEditingController searchController = TextEditingController();

  List<dynamic> allUsers = [];
  List<dynamic> filteredUsers = [];
  List<int> groupMemberIds = [];

  bool isLoading = true;

  // ── Invite link state ──────────────────────────────────────────
  String? _inviteUrl;
  bool _inviteLoading = true;

  @override
  void initState() {
    super.initState();
    groupMemberIds = widget.members
        .map<int>((e) => (e["id"] ?? e["user_id"]) as int)
        .toList();

    fetchUsers();
    _fetchInviteLink();
    searchController.addListener(filterUsers);
  }

  Future<void> _fetchInviteLink() async {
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

      if (response.statusCode == 200 && mounted) {
        final body = jsonDecode(response.body);
        setState(() {
          _inviteUrl = body["data"]["inviteUrl"] as String;
          _inviteLoading = false;
        });
      } else {
        if (mounted) setState(() => _inviteLoading = false);
      }
    } catch (e) {
      if (mounted) setState(() => _inviteLoading = false);
      debugPrint("Invite link fetch error: $e");
    }
  }

  void _openInviteScreen() {
    if (_inviteUrl == null) return;
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => InvitePeopleScreen(inviteLink: _inviteUrl!),
      ),
    );
  }

  /// FETCH USERS API
  Future<void> fetchUsers() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      String? token = prefs.getString("token");

      final response = await http.get(
        Uri.parse("${ApiConfig.baseUrl}/users/search?q="),
        headers: {
          "Authorization": "Bearer $token",
        },
      );

      debugPrint("USERS STATUS: ${response.statusCode}");
      debugPrint("USERS: ${response.body}");

      if (!mounted) return;

      if (response.statusCode == 200) {
        final List found = jsonDecode(response.body)["users"] ?? [];
        final Map<int, dynamic> usersById = {};

        // Include current members so they always get a Remove button
        for (final user in [...widget.members, ...found]) {
          final int id = user["id"] ?? user["user_id"];
          usersById[id] = {
            "id": id,
            "name": user["name"] ?? "",
            "email": user["email"] ?? "",
          };
        }

        allUsers = usersById.values.toList();
        isLoading = false;
        filterUsers();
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

  void filterUsers() {
    final query = searchController.text.trim().toLowerCase();

    setState(() {
      filteredUsers = allUsers.where((user) {
        final name = user["name"].toString().toLowerCase();
        final email = user["email"].toString().toLowerCase();

        return name.contains(query) || email.contains(query);
      }).toList();
    });
  }

  /// ADD MEMBER API
  Future<void> addMember(int userId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      String? token = prefs.getString("token");

      final response = await http.post(
        Uri.parse(
          "${ApiConfig.baseUrl}/groups/${widget.groupId}/members",
        ),
        headers: {
          "Content-Type": "application/json",
          "Authorization": "Bearer $token",
        },
        body: jsonEncode({
          "user_id": userId,
        }),
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        if (!mounted) return;
        setState(() {
          groupMemberIds.add(userId);
        });
        showMessage("Member added successfully");
      } else {
        debugPrint("ADD FAILED: ${response.statusCode} ${response.body}");
        showMessage("Failed to add member");
      }
    } catch (e) {
      showMessage("Something went wrong");
      debugPrint(e.toString());
    }
  }

  /// REMOVE MEMBER API
  Future<void> removeMember(int userId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      String? token = prefs.getString("token");

      final response = await http.delete(
        Uri.parse(
          "${ApiConfig.baseUrl}/groups/${widget.groupId}/members/$userId",
        ),
        headers: {
          "Authorization": "Bearer $token",
        },
      );

      if (response.statusCode == 200 || response.statusCode == 204) {
        if (!mounted) return;
        setState(() {
          groupMemberIds.remove(userId);
        });
        showMessage("Member removed successfully");
      } else {
        debugPrint("REMOVE FAILED: ${response.statusCode} ${response.body}");
        showMessage("Failed to remove member");
      }
    } catch (e) {
      showMessage("Something went wrong");
      debugPrint(e.toString());
    }
  }

  void showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  @override
  void dispose() {
    searchController.removeListener(filterUsers);
    searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return const Scaffold(
        body: Center(
          child: CircularProgressIndicator(),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        elevation: 0,
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () {
            Navigator.pop(context);
          },
        ),
        title: const Text(
          "Add Member",
          style: TextStyle(
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [

            /// ── INVITE LINK SECTION ──────────────────────────────
            const Text(
              "Invite via Link",
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 12),

            if (_inviteLoading)
              const Center(child: CircularProgressIndicator())
            else if (_inviteUrl == null)
              const Text(
                "Could not generate invite link.",
                style: TextStyle(color: Colors.grey),
              )
            else ...[
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: OutlinedButton.icon(
                    onPressed: _openInviteScreen,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: const Color(0xff044580),
                      side: const BorderSide(color: Color(0xff044580)),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    icon: const Icon(Icons.share_outlined),
                    label: const Text("Invite via Link"),
                  ),
                ),
              ],

            const SizedBox(height: 30),

            const Divider(),

            const SizedBox(height: 20),

            /// SEARCH
            TextField(
              controller: searchController,
              decoration: InputDecoration(
                hintText: "Search by name or email",
                prefixIcon: const Icon(Icons.search),
                filled: true,
                fillColor: Theme.of(context).cardColor,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide.none,
                ),
              ),
            ),

            const SizedBox(height: 30),

            /// TITLE
            const Text(
              "Suggested Users",
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),

            const SizedBox(height: 20),

            /// USERS LIST
            filteredUsers.isEmpty
                ? const Padding(
              padding: EdgeInsets.symmetric(vertical: 40),
              child: Center(
                child: Text(
                  "No users available",
                  style: TextStyle(fontSize: 16, color: Colors.grey),
                ),
              ),
            )
                : ListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: filteredUsers.length,
              itemBuilder: (context, index) {
                return buildUserRow(filteredUsers[index]);
              },
            ),

          ],
        ),
      ),
    );
  }

  /// ONE USER ROW WITH ADD / REMOVE BUTTON
  Widget buildUserRow(dynamic user) {
    final bool isMember = groupMemberIds.contains(user["id"]);
    final Color color = isMember ? Colors.red : const Color(0xff044580);
    final String name = user["name"];

    return Padding(
      padding: const EdgeInsets.only(bottom: 18),
      child: Row(
        children: [
          CircleAvatar(
            radius: 26,
            backgroundColor: const Color(0xffE3EEF9),
            child: Text(
              name.isEmpty ? "?" : name[0].toUpperCase(),
              style: const TextStyle(
                color: Color(0xff044580),
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  user["email"],
                  style: const TextStyle(color: Colors.grey),
                ),
              ],
            ),
          ),
          OutlinedButton.icon(
            onPressed: () {
              isMember ? removeMember(user["id"]) : addMember(user["id"]);
            },
            style: OutlinedButton.styleFrom(
              foregroundColor: color,
              side: BorderSide(color: color),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            icon: Icon(isMember ? Icons.remove : Icons.add, size: 18),
            label: Text(isMember ? "Remove" : "Add"),
          ),
        ],
      ),
    );
  }
}