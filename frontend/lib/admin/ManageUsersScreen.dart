import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

// ── توحيد الهوية البصرية ──
class FC {
  static const bgDark = Color(0xFF0F172A);
  static const bgAlt = Color(0xFFF3F6FB);
  static const border = Color(0xFFE5E7EB);
  static const txtPri = Color(0xFF111827);
  static const txtMuted = Color(0xFF6B7280);
  static const green = Color(0xFF22C55E);
  static const greenDark = Color(0xFF16A34A);
  static const greenLight = Color(0xFFDCFCE7);
}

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
        Uri.parse('http://192.168.88.10:5000/api/admin/getAllUsers'),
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
    bool confirm =
        await showDialog(
          context: context,
          builder: (context) => AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
            title: const Text(
              "Confirm Delete",
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            content: const Text(
              "Are you sure you want to delete this user? This action cannot be undone.",
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text(
                  "Cancel",
                  style: TextStyle(color: FC.txtMuted),
                ),
              ),
              TextButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text(
                  "Delete",
                  style: TextStyle(
                    color: Colors.red,
                    fontWeight: FontWeight.bold,
                  ),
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
          Uri.parse('http://192.168.88.10:5000/api/admin/deleteUser/$userId'),
          headers: {'Authorization': 'Bearer ${token?.trim()}'},
        );

        if (response.statusCode == 200) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text("User deleted successfully"),
              backgroundColor: Colors.black87,
            ),
          );
          fetchUsers();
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
        backgroundColor: Colors.transparent, // لجعل الحواف دائرية بشكل صحيح
        insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
        child: Container(
          width: 500, // تحديد عرض ثابت لضمان التناسق
          padding: const EdgeInsets.all(32),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(28),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.1),
                blurRadius: 30,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // ── Header Section ──
              CircleAvatar(
                radius: 45,
                backgroundColor: FC.greenLight,
                child: Text(
                  user['name'][0].toUpperCase(),
                  style: const TextStyle(
                    color: FC.greenDark,
                    fontSize: 32,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Text(
                user['name'],
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                  color: FC.txtPri,
                  letterSpacing: -0.5,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                user['email'],
                style: const TextStyle(
                  color: FC.txtMuted,
                  fontSize: 15,
                  fontWeight: FontWeight.w500,
                ),
              ),

              const SizedBox(height: 32),
              const Divider(color: FC.border, thickness: 1),
              const SizedBox(height: 24),

              // ── Stats Row ──
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _infoTile("Height", "${user['height'] ?? '--'}", "cm"),
                  _infoTile("Weight", "${user['weight'] ?? '--'}", "kg"),
                  _infoTile(
                    "Goal",
                    user['goal']?.toString().replaceAll('_', ' ') ?? "Not set",
                    "",
                  ),
                ],
              ),

              const SizedBox(height: 40),

              // ── Action Button ──
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () => Navigator.pop(context),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: FC.bgDark,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(vertical: 18),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  child: const Text(
                    "Close Details",
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ميثود مساعدة لتنسيق البيانات بشكل جميل
  Widget _infoTile(String label, String value, String unit) {
    return Column(
      children: [
        Text(
          label.toUpperCase(),
          style: const TextStyle(
            fontSize: 11,
            color: FC.txtMuted,
            fontWeight: FontWeight.w700,
            letterSpacing: 1,
          ),
        ),
        const SizedBox(height: 8),
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              value,
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w800,
                color: FC.txtPri,
              ),
            ),
            if (unit.isNotEmpty) ...[
              const SizedBox(width: 2),
              Padding(
                padding: const EdgeInsets.only(bottom: 3),
                child: Text(
                  unit,
                  style: const TextStyle(
                    fontSize: 12,
                    color: FC.txtMuted,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ],
        ),
      ],
    );
  }

  int getCrossAxisCount() {
    double width = MediaQuery.of(context).size.width;
    if (width > 1200) return 4;
    if (width > 850) return 3;
    return 2;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: FC.bgAlt,
      appBar: AppBar(
        elevation: 0,
        backgroundColor: Colors.white,
        centerTitle: false,
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back_ios_new_rounded,
            color: FC.txtPri,
            size: 20,
          ),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          "Manage Users",
          style: TextStyle(
            color: FC.txtPri,
            fontWeight: FontWeight.w800,
            fontSize: 20,
          ),
        ),
        shape: const Border(bottom: BorderSide(color: FC.border, width: 1)),
      ),
      body: Column(
        children: [
          // ── SEARCH BAR ──
          Padding(
            padding: const EdgeInsets.all(24),
            child: Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: FC.border),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.03),
                    blurRadius: 15,
                    offset: const Offset(0, 5),
                  ),
                ],
              ),
              child: TextField(
                controller: searchController,
                onChanged: filterSearch,
                decoration: const InputDecoration(
                  hintText: "Search by name or email...",
                  hintStyle: TextStyle(color: FC.txtMuted, fontSize: 14),
                  prefixIcon: Icon(
                    Icons.search_rounded,
                    color: FC.green,
                    size: 22,
                  ),
                  border: InputBorder.none,
                  contentPadding: EdgeInsets.symmetric(vertical: 15),
                ),
              ),
            ),
          ),

          // ── USERS GRID ──
          Expanded(
            child: isLoading
                ? const Center(
                    child: CircularProgressIndicator(color: FC.green),
                  )
                : GridView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: getCrossAxisCount(),
                      crossAxisSpacing: 20,
                      mainAxisSpacing: 20,
                      childAspectRatio: 1.2,
                    ),
                    itemCount: filteredUsers.length,
                    itemBuilder: (context, index) {
                      final user = filteredUsers[index];
                      return _buildUserCard(user);
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildUserCard(Map user) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: FC.border),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.02),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                backgroundColor: FC.greenLight,
                child: Text(
                  user['name'][0].toUpperCase(),
                  style: const TextStyle(
                    color: FC.greenDark,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  user['name'],
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 16,
                    color: FC.txtPri,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            user['email'],
            style: const TextStyle(color: FC.txtMuted, fontSize: 13),
            maxLines: 1,
          ),
          const SizedBox(height: 12),
          // Role Badge
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: FC.bgAlt,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              user['role_name'] ?? 'User',
              style: const TextStyle(
                color: FC.txtPri,
                fontSize: 11,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const Spacer(),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              _iconBtn(
                Icons.info_outline_rounded,
                Colors.blue,
                () => showUserDetails(user),
              ),
              const SizedBox(width: 8),
              _iconBtn(
                Icons.delete_outline_rounded,
                Colors.redAccent,
                () => deleteUser(user['user_id']),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _iconBtn(IconData icon, Color color, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: color.withOpacity(0.08),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Icon(icon, color: color, size: 20),
      ),
    );
  }
}
