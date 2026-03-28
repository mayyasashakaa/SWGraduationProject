import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

class ManageUsersScreen extends StatefulWidget {
  const ManageUsersScreen({super.key});

  @override
  State<ManageUsersScreen> createState() => _ManageUsersScreenState();
}

class _ManageUsersScreenState extends State<ManageUsersScreen> {
  List allUsers = [];
  List filteredUsers = [];
  bool isLoading = true;
  TextEditingController searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    fetchUsers();
  }

  Future<void> fetchUsers() async {
    try {
      SharedPreferences prefs = await SharedPreferences.getInstance();
      String? token = prefs.getString('token');
      final response = await http.get(
        Uri.parse('http://localhost:5000/api/admin/getAllUsers'),
        headers: {'Authorization': 'Bearer ${token?.trim()}'},
      );

      if (response.statusCode == 200) {
        setState(() {
          allUsers = jsonDecode(response.body);
          filteredUsers = allUsers;
          isLoading = false;
        });
      }
    } catch (e) {
      setState(() => isLoading = false);
    }
  }

  void filterSearch(String query) {
    setState(() {
      filteredUsers = allUsers
          .where(
            (u) =>
                u['name'].toLowerCase().contains(query.toLowerCase()) ||
                u['email'].toLowerCase().contains(query.toLowerCase()),
          )
          .toList();
    });
  }

  Future<void> deleteUser(int userId) async {
    // إظهار تأكيد قبل الحذف
    bool confirm =
        await showDialog(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text("Confirm Delete"),
            content: const Text("Are you sure you want to delete this user?"),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text("Cancel"),
              ),
              TextButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text(
                  "Delete",
                  style: TextStyle(color: Colors.red),
                ),
              ),
            ],
          ),
        ) ??
        false;

    if (confirm) {
      try {
        SharedPreferences prefs = await SharedPreferences.getInstance();
        String? token = prefs.getString('token');

        final response = await http.delete(
          Uri.parse('http://localhost:5000/api/admin/deleteUser/$userId'),
          headers: {'Authorization': 'Bearer ${token?.trim()}'},
        );

        if (response.statusCode == 200) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(const SnackBar(content: Text("User deleted!")));
          fetchUsers(); // تحديث القائمة فوراً
        }
      } catch (e) {
        print("Error deleting: $e");
      }
    }
  }

  void showUserDetails(Map user) {
    showDialog(
      context: context,
      builder: (context) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        backgroundColor: Colors.white,
        child: Container(
          constraints: const BoxConstraints(
            maxWidth: 500,
          ), // للحفاظ على العرض في الويب
          padding: const EdgeInsets.fromLTRB(
            20,
            30,
            20,
            20,
          ), // زيادة البادينج العلوي
          child: Column(
            mainAxisSize: MainAxisSize.min, // ليأخذ حجم المحتوى فقط
            children: [
              const CircleAvatar(
                radius: 35,
                backgroundColor: Color(0xFF0F172A),
                child: Icon(Icons.person, color: Colors.white, size: 40),
              ),
              const SizedBox(height: 15),
              Text(
                user['name'] ?? "User",
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Text(
                user['email'] ?? "",
                style: TextStyle(color: Colors.grey[600], fontSize: 14),
              ),
              const SizedBox(height: 10),
              const Divider(),
              const SizedBox(height: 20),

              // بيانات الطول والوزن
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  _buildInfoItem(
                    Icons.height,
                    "Height",
                    "${user['height'] ?? '--'} cm",
                  ),
                  _buildInfoItem(
                    Icons.monitor_weight,
                    "Weight",
                    "${user['weight'] ?? '--'} kg",
                  ),
                ],
              ),
              const SizedBox(height: 25),

              // الهدف (Goal)
              _buildInfoItem(
                Icons.track_changes,
                "Goal",
                user['goal'] ?? "Not set",
              ),

              const SizedBox(height: 35), // مسافة كافية قبل الزر
              // زر الإغلاق المحسن
              SizedBox(
                width: double.infinity,
                height: 50, // طول ثابت للزر
                child: ElevatedButton(
                  onPressed: () => Navigator.pop(context),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF0F172A),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    elevation: 0,
                  ),
                  child: const Text(
                    "Close",
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // Widget مساعد لعرض تفاصيل المعلومات
  Widget _buildInfoItem(
    IconData icon,
    String label,
    String value, {
    bool isFullWidth = false,
  }) {
    return Column(
      children: [
        Icon(icon, color: Colors.blueAccent, size: 24),
        const SizedBox(height: 5),
        Text(label, style: const TextStyle(fontSize: 12, color: Colors.grey)),
        Text(
          value,
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: const Text(
          "Manage Users",
          style: TextStyle(color: Colors.white),
        ),
        backgroundColor: const Color(0xFF0F172A),
        elevation: 0,
      ),
      body: Column(
        children: [
          // حقل البحث المنسق
          Padding(
            padding: const EdgeInsets.all(16),
            child: TextField(
              controller: searchController,
              onChanged: filterSearch,
              decoration: InputDecoration(
                hintText: "Search by name or email...",
                prefixIcon: const Icon(Icons.search),
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(15),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ),
          Expanded(
            child: isLoading
                ? const Center(child: CircularProgressIndicator())
                : ListView.builder(
                    itemCount: filteredUsers.length,
                    itemBuilder: (context, index) {
                      final user = filteredUsers[index];
                      return Card(
                        margin: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 6,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(15),
                        ),
                        child: ListTile(
                          leading: CircleAvatar(
                            backgroundColor: const Color(0xFF0F172A),
                            child: Text(user['name'][0]),
                          ),
                          title: Text(
                            user['name'],
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                          subtitle: Text(user['role_name']),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                icon: const Icon(
                                  Icons.info_outline,
                                  color: Colors.blue,
                                ),
                                onPressed: () => showUserDetails(
                                  user,
                                ), // مناداة دالة المعلومات
                              ),
                              IconButton(
                                icon: const Icon(
                                  Icons.delete_outline,
                                  color: Colors.red,
                                ),
                                onPressed: () => deleteUser(
                                  user['user_id'],
                                ), // مناداة دالة الحذف
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
