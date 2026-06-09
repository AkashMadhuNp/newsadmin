import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:new_apps_admin/screens/login_screen.dart';
import 'package:new_apps_admin/services/firebase_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

// Premium Theme Color Palette
const Color _backgroundColor = Color(0xFF0F172A); // Slate 900
const Color _cardColor = Color(0xFF1E293B); // Slate 800
const Color _primaryAccent = Color(0xFF38BDF8); // Cyan 400
const Color _secondaryAccent = Color(0xFF6366F1); // Indigo 500
const Color _textColor = Color(0xFFF8FAFC); // Slate 50
const Color _textMutedColor = Color(0xFF94A3B8); // Slate 400

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  final FirebaseService _firebaseService = FirebaseService();
  final TextEditingController _searchController = TextEditingController();
  
  String _searchQuery = '';

  // Local Fallback State
  bool _useLocalData = false;
  List<Map<String, dynamic>> _currentLocalUsers = [];
  bool _connectionTimeout = false;
  Stream<QuerySnapshot>? _usersStream;
  Timer? _timeoutTimer;

  // Default Sample Users matching the screenshot
  final List<Map<String, dynamic>> _sampleUsers = [
    {
      'uid': 'Y8HRQ8PdQ7OphKMG5snfml72H2',
      'email': 'van326873@gmail.com',
      'provider': 'password',
      'createdAt': DateTime(2026, 5, 22, 10, 30),
      'lastSignedIn': DateTime(2026, 5, 22, 10, 30),
      'name': 'Van',
      'phone': '9876543210',
    },
    {
      'uid': '1WigPXJhwMQesXHEr28nV4w1G3',
      'email': 'risalhere07@gmail.com',
      'provider': 'password',
      'createdAt': DateTime(2026, 5, 21, 14, 15),
      'lastSignedIn': DateTime(2026, 5, 21, 14, 15),
      'name': 'Risal',
      'phone': '8765432109',
    },
    {
      'uid': 'lJx2B7MLWqWiTaYMMUDtEl3H2',
      'email': 'yasinseemab01@gmail.com',
      'provider': 'password',
      'createdAt': DateTime(2026, 5, 21, 09, 45),
      'lastSignedIn': DateTime(2026, 6, 9, 16, 20),
      'name': 'Yasin Seemab',
      'phone': '7654321098',
    },
    {
      'uid': 'K1UjOitJQpPHo8lo56Znc54pXvD3',
      'email': '002akashakz@gmail.com',
      'provider': 'password',
      'createdAt': DateTime(2026, 6, 9, 18, 31, 4),
      'lastSignedIn': DateTime(2026, 6, 9, 18, 31, 4),
      'name': 'Akash',
      'phone': '7025522432',
    },
  ];

  @override
  void initState() {
    super.initState();
    
    // Initialize Firestore Stream
    try {
      _usersStream = _firebaseService.getUsersStream();
    } catch (e) {
      _useLocalData = true;
      _currentLocalUsers = List.from(_sampleUsers);
    }

    // Set a 4-second timeout to check if Firebase is hanging/waiting
    _timeoutTimer = Timer(const Duration(seconds: 4), () {
      if (mounted && !_useLocalData) {
        setState(() {
          _connectionTimeout = true;
        });
      }
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    _timeoutTimer?.cancel();
    super.dispose();
  }

  // Helper to format date exactly like the Firebase console screenshot: "May 22, 2026"
  String _formatDateTime(dynamic timestamp) {
    if (timestamp == null) return 'N/A';
    DateTime dt;
    if (timestamp is Timestamp) {
      dt = timestamp.toDate();
    } else if (timestamp is DateTime) {
      dt = timestamp;
    } else {
      return 'N/A';
    }

    final months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
    ];
    final month = months[dt.month - 1];
    return '$month ${dt.day}, ${dt.year}';
  }

  void _handleLogout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('isLoggedIn', false);

    if (mounted) {
      Navigator.of(context).pushReplacement(
        PageRouteBuilder(
          pageBuilder: (context, animation, secondaryAnimation) => const LoginScreen(),
          transitionsBuilder: (context, animation, secondaryAnimation, child) {
            return FadeTransition(opacity: animation, child: child);
          },
          transitionDuration: const Duration(milliseconds: 500),
        ),
      );
    }
  }



  // Delete a user
  Future<void> _deleteUser(String uid, String email) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: _cardColor,
        title: const Text('Delete User', style: TextStyle(color: _textColor)),
        content: Text(
          'Are you sure you want to delete user $email? ${_useLocalData ? "This removes them from local state." : "This removes them from Firestore."}',
          style: const TextStyle(color: _textMutedColor),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel', style: TextStyle(color: _textMutedColor)),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent),
            child: const Text('Delete', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      if (!mounted) return;
      if (_useLocalData) {
        setState(() {
          _currentLocalUsers.removeWhere((user) => user['uid'] == uid);
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('User $email deleted locally.'),
            backgroundColor: Colors.redAccent,
          ),
        );
        return;
      }

      try {
        await _firebaseService.deleteUser(uid);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('User $email deleted from Firestore.'),
              backgroundColor: Colors.redAccent,
            ),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Failed to delete user: $e'),
              backgroundColor: Colors.redAccent,
            ),
          );
        }
      }
    }
  }

  // Count users signed in within last 24h
  int _countActiveToday(List<Map<String, dynamic>> users) {
    int activeCount = 0;
    final now = DateTime.now();
    final oneDayAgo = now.subtract(const Duration(days: 1));

    for (var user in users) {
      final lastSignedVal = user['lastSignedIn'];
      if (lastSignedVal != null) {
        DateTime lastSigned;
        if (lastSignedVal is Timestamp) {
          lastSigned = lastSignedVal.toDate();
        } else if (lastSignedVal is DateTime) {
          lastSigned = lastSignedVal;
        } else {
          continue;
        }
        if (lastSigned.isAfter(oneDayAgo)) {
          activeCount++;
        }
      }
    }
    return activeCount;
  }

  @override
  Widget build(BuildContext context) {
    if (_useLocalData) {
      // Build dashboard using Local State Data
      return _buildDashboardLayout(
        users: _currentLocalUsers,
        isOfflineMode: true,
        isLoading: false,
        errorMessage: null,
      );
    }

    // Otherwise, build dashboard using Firestore Stream
    return StreamBuilder<QuerySnapshot>(
      stream: _usersStream,
      builder: (context, snapshot) {
        bool isLoading = snapshot.connectionState == ConnectionState.waiting;
        String? errorMessage;
        List<Map<String, dynamic>> users = [];

        if (snapshot.hasError) {
          isLoading = false;
          errorMessage = snapshot.error.toString();
        } else if (snapshot.hasData) {
          final docs = snapshot.data!.docs;
          users = docs.map((doc) {
            final data = doc.data() as Map<String, dynamic>? ?? {};
            return {
              'uid': data['uid'] ?? doc.id,
              'email': data['email'] ?? 'N/A',
              'provider': data['provider'] ?? 'password',
              'createdAt': data['createdAt'],
              'lastSignedIn': data['lastSignedIn'],
              'name': data['name'] ?? '',
              'phone': data['phone'] ?? 'N/A',
            };
          }).toList();
        }

        return _buildDashboardLayout(
          users: users,
          isOfflineMode: false,
          isLoading: isLoading,
          errorMessage: errorMessage,
        );
      },
    );
  }

  // Modular Layout Renderer
  Widget _buildDashboardLayout({
    required List<Map<String, dynamic>> users,
    required bool isOfflineMode,
    required bool isLoading,
    required String? errorMessage,
  }) {
    // Search Filtering
    final filteredUsers = users.where((user) {
      final email = (user['email'] ?? '').toString().toLowerCase();
      final uid = (user['uid'] ?? '').toString().toLowerCase();
      final name = (user['name'] ?? '').toString().toLowerCase();
      final phone = (user['phone'] ?? '').toString().toLowerCase();
      final query = _searchQuery.toLowerCase();
      return email.contains(query) || uid.contains(query) || name.contains(query) || phone.contains(query);
    }).toList();

    final totalUsers = users.length;
    final activeToday = _countActiveToday(users);
    final passwordCount = users.where((u) => u['provider'] == 'password').length;

    return Scaffold(
      backgroundColor: _backgroundColor,
      body: Row(
        children: [
        // Sidebar (Desktop navigation)
        if (MediaQuery.of(context).size.width >= 900)
          Container(
            width: 260,
            color: const Color(0xFF0B0F19),
            child: Column(
              children: [
                Container(
                  padding: const EdgeInsets.all(24),
                  alignment: Alignment.centerLeft,
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [_primaryAccent, _secondaryAccent],
                          ),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Icon(
                          Icons.admin_panel_settings,
                          color: Colors.white,
                          size: 24,
                        ),
                      ),
                      const SizedBox(width: 12),
                      const Text(
                        'NewsAdmin',
                        style: TextStyle(
                          color: _textColor,
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ],
                  ),
                ),
                const Divider(color: Colors.white10),
                const SizedBox(height: 16),
                _buildSidebarItem(
                  icon: Icons.dashboard_rounded,
                  label: 'Dashboard',
                  selected: true,
                  activeColor: _primaryAccent,
                ),
                _buildSidebarItem(
                  icon: Icons.people_alt_rounded,
                  label: 'Users List',
                  selected: false,
                  activeColor: _primaryAccent,
                ),
                const Spacer(),
                const Divider(color: Colors.white10),
                Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: TextButton.icon(
                    onPressed: _handleLogout,
                    icon: const Icon(Icons.logout_rounded, color: Colors.redAccent),
                    label: const Text(
                      'Logout',
                      style: TextStyle(color: Colors.redAccent, fontWeight: FontWeight.bold),
                    ),
                    style: TextButton.styleFrom(
                      alignment: Alignment.centerLeft,
                      minimumSize: const Size.fromHeight(50),
                    ),
                  ),
                ),
              ],
            ),
          ),

        // Main Dashboard Area
        Expanded(
          child: Column(
            children: [
              // Header Bar
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                decoration: const BoxDecoration(
                  color: _backgroundColor,
                  border: Border(
                    bottom: BorderSide(color: Colors.white10, width: 1),
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        if (MediaQuery.of(context).size.width < 900) ...[
                          IconButton(
                            icon: const Icon(Icons.menu, color: _textColor),
                            onPressed: () {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(content: Text('Menu clicked')),
                              );
                            },
                          ),
                          const SizedBox(width: 8),
                        ],
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Authentication Users',
                              style: TextStyle(
                                color: _textColor,
                                fontSize: 22,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            if (isOfflineMode)
                              const Padding(
                                padding: EdgeInsets.only(top: 2.0),
                                child: Row(
                                  children: [
                                    Icon(Icons.offline_bolt_rounded, color: Colors.orangeAccent, size: 14),
                                    SizedBox(width: 4),
                                    Text(
                                      'DEMO MODE (Local Offline Data)',
                                      style: TextStyle(
                                        color: Colors.orangeAccent,
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                          ],
                        ),
                      ],
                    ),
                    Row(
                      children: [
                        if (MediaQuery.of(context).size.width < 900)
                          IconButton(
                            icon: const Icon(Icons.logout, color: Colors.redAccent),
                            onPressed: _handleLogout,
                          ),
                      ],
                    ),
                  ],
                ),
              ),

              // Timeout / Error Warning Banner
              if (!isOfflineMode) ...[
                if (errorMessage != null)
                  Container(
                    width: double.infinity,
                    color: Colors.redAccent.withOpacity(0.15),
                    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                    child: Row(
                      children: [
                        const Icon(Icons.error_outline_rounded, color: Colors.redAccent),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            'Firebase Error: $errorMessage',
                            style: const TextStyle(color: Colors.redAccent, fontSize: 13, fontWeight: FontWeight.w500),
                          ),
                        ),
                        TextButton.icon(
                          onPressed: () {
                            setState(() {
                              _useLocalData = true;
                              _currentLocalUsers = List.from(_sampleUsers);
                            });
                          },
                          icon: const Icon(Icons.swap_horiz, size: 16, color: Colors.white),
                          label: const Text('Switch to Local Demo Mode', style: TextStyle(color: Colors.white)),
                          style: TextButton.styleFrom(backgroundColor: _secondaryAccent.withOpacity(0.8)),
                        ),
                      ],
                    ),
                  )
                else if (_connectionTimeout && isLoading)
                  Container(
                    width: double.infinity,
                    color: Colors.orangeAccent.withOpacity(0.12),
                    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                    child: Row(
                      children: [
                        const Icon(Icons.hourglass_empty_rounded, color: Colors.orangeAccent, size: 20),
                        const SizedBox(width: 12),
                        const Expanded(
                          child: Text(
                            'Connecting to Firestore takes longer than usual. Do you want to view local sample users?',
                            style: TextStyle(color: Colors.orangeAccent, fontSize: 13, fontWeight: FontWeight.w500),
                          ),
                        ),
                        TextButton.icon(
                          onPressed: () {
                            setState(() {
                              _useLocalData = true;
                              _currentLocalUsers = List.from(_sampleUsers);
                            });
                          },
                          icon: const Icon(Icons.bolt_rounded, size: 16, color: Colors.white),
                          label: const Text('Use Local Demo Mode', style: TextStyle(color: Colors.white)),
                          style: TextButton.styleFrom(backgroundColor: const Color(0xFFD97706)),
                        ),
                      ],
                    ),
                  ),
              ],

              // Dashboard Body Scrollable
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(24.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Metrics Grid
                      _buildMetricsRow(
                        totalUsers: totalUsers,
                        activeToday: activeToday,
                        emailCount: passwordCount,
                      ),
                      const SizedBox(height: 24),

                      // Main Table/List container
                      Container(
                        decoration: BoxDecoration(
                          color: _cardColor,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: Colors.white10),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.15),
                              blurRadius: 10,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Toolbar (Search + Reset/Seed actions)
                            Padding(
                              padding: const EdgeInsets.all(20.0),
                              child: Row(
                                children: [
                                  // Search field
                                  Expanded(
                                    child: Container(
                                      constraints: const BoxConstraints(maxWidth: 400),
                                      child: TextField(
                                        controller: _searchController,
                                        style: const TextStyle(color: _textColor),
                                        onChanged: (val) {
                                          setState(() {
                                            _searchQuery = val;
                                          });
                                        },
                                        decoration: InputDecoration(
                                          hintText: 'Search by email, name or UID...',
                                          hintStyle: const TextStyle(color: _textMutedColor),
                                          prefixIcon: const Icon(Icons.search, color: _textMutedColor),
                                          suffixIcon: _searchQuery.isNotEmpty
                                              ? IconButton(
                                                  icon: const Icon(Icons.clear, color: _textMutedColor),
                                                  onPressed: () {
                                                    _searchController.clear();
                                                    setState(() {
                                                      _searchQuery = '';
                                                    });
                                                  },
                                                )
                                              : null,
                                          filled: true,
                                          fillColor: _backgroundColor.withOpacity(0.5),
                                          contentPadding: const EdgeInsets.symmetric(
                                            vertical: 12,
                                            horizontal: 16,
                                          ),
                                          border: OutlineInputBorder(
                                            borderRadius: BorderRadius.circular(10),
                                            borderSide: BorderSide.none,
                                          ),
                                          enabledBorder: OutlineInputBorder(
                                            borderRadius: BorderRadius.circular(10),
                                            borderSide: const BorderSide(color: Colors.white10),
                                          ),
                                          focusedBorder: OutlineInputBorder(
                                            borderRadius: BorderRadius.circular(10),
                                            borderSide: const BorderSide(color: _primaryAccent, width: 1.5),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),

                                ],
                              ),
                            ),

                            // Users Table/List State
                            if (isLoading)
                              const Padding(
                                padding: EdgeInsets.symmetric(vertical: 60.0),
                                child: Center(
                                  child: CircularProgressIndicator(
                                    valueColor: AlwaysStoppedAnimation<Color>(_primaryAccent),
                                  ),
                                ),
                              )
                            else if (filteredUsers.isEmpty)
                              Padding(
                                padding: const EdgeInsets.symmetric(vertical: 60.0, horizontal: 20),
                                child: Center(
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Icon(
                                        Icons.people_outline_rounded,
                                        size: 60,
                                        color: _textMutedColor.withOpacity(0.5),
                                      ),
                                      const SizedBox(height: 16),
                                      Text(
                                        _searchQuery.isEmpty 
                                            ? 'No Users Found' 
                                            : 'No search matches for "$_searchQuery"',
                                        style: const TextStyle(
                                          color: _textColor,
                                          fontSize: 18,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                      const SizedBox(height: 8),
                                      Text(
                                        _searchQuery.isEmpty
                                            ? 'Please verify Firestore connection or database status.'
                                            : 'Try adjusting your search filters or terms.',
                                        textAlign: TextAlign.center,
                                        style: const TextStyle(
                                          color: _textMutedColor,
                                          fontSize: 14,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              )
                            else
                              // Layout Table (Web/Desktop) or ListView (Mobile)
                              MediaQuery.of(context).size.width >= 750
                                  ? _buildUsersTable(filteredUsers)
                                  : _buildUsersList(filteredUsers),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

  // Sidebar link builder
  Widget _buildSidebarItem({
    required IconData icon,
    required String label,
    required bool selected,
    required Color activeColor,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 4.0),
      child: Material(
        color: selected ? activeColor.withOpacity(0.1) : Colors.transparent,
        borderRadius: BorderRadius.circular(10),
        child: InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: () {},
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
            child: Row(
              children: [
                Icon(
                  icon,
                  color: selected ? activeColor : const Color(0xFF64748B),
                  size: 20,
                ),
                const SizedBox(width: 16),
                Text(
                  label,
                  style: TextStyle(
                    color: selected ? Colors.white : const Color(0xFF94A3B8),
                    fontWeight: selected ? FontWeight.bold : FontWeight.normal,
                    fontSize: 14,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // Metrics Grid Row
  Widget _buildMetricsRow({
    required int totalUsers,
    required int activeToday,
    required int emailCount,
  }) {
    final double width = MediaQuery.of(context).size.width;
    final int crossAxisCount = width < 600 ? 1 : (width < 900 ? 2 : 3);

    final List<Widget> cards = [
      _buildMetricCard(
        title: 'Total Users',
        value: totalUsers.toString(),
        icon: Icons.people_rounded,
        gradientColors: const [_primaryAccent, _secondaryAccent],
      ),
      _buildMetricCard(
        title: 'Active Today',
        value: activeToday.toString(),
        icon: Icons.bolt_rounded,
        gradientColors: const [Color(0xFF10B981), Color(0xFF059669)], // Green
      ),
      _buildMetricCard(
        title: 'Password Providers',
        value: emailCount.toString(),
        icon: Icons.mail_outline_rounded,
        gradientColors: const [Color(0xFFF59E0B), Color(0xFFD97706)], // Amber
      ),
    ];

    if (crossAxisCount == 1) {
      return Column(
        children: cards.map((c) => Padding(
          padding: const EdgeInsets.only(bottom: 16.0),
          child: c,
        )).toList(),
      );
    } else {
      return LayoutBuilder(
        builder: (context, constraints) {
          final double cardWidth = (constraints.maxWidth - (16 * (crossAxisCount - 1))) / crossAxisCount;
          return Wrap(
            spacing: 16,
            runSpacing: 16,
            children: cards.map((c) => SizedBox(
              width: cardWidth,
              child: c,
            )).toList(),
          );
        },
      );
    }
  }

  // Single Metric Card
  Widget _buildMetricCard({
    required String title,
    required String value,
    required IconData icon,
    required List<Color> gradientColors,
  }) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: _cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white10),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  color: _textMutedColor,
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                value,
                style: const TextStyle(
                  color: _textColor,
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: gradientColors,
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: Colors.white, size: 24),
          ),
        ],
      ),
    );
  }

  // Table display (for Desktop & Web screens)
  Widget _buildUsersTable(List<Map<String, dynamic>> users) {
    return SizedBox(
      width: double.infinity,
      child: DataTable(
        headingRowColor: WidgetStateProperty.all(const Color(0xFF0F172A).withOpacity(0.5)),
        dataRowMaxHeight: 65,
        columnSpacing: 24,
        columns: const [
          DataColumn(
            label: Text(
              'Identifier (Email)',
              style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
            ),
          ),
          DataColumn(
            label: Text(
              'Phone',
              style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
            ),
          ),
          DataColumn(
            label: Text(
              'Providers',
              style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
            ),
          ),
          DataColumn(
            label: Text(
              'Created',
              style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
            ),
          ),
          DataColumn(
            label: Text(
              'Signed In',
              style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
            ),
          ),
          DataColumn(
            label: Text(
              'User UID',
              style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
            ),
          ),
          DataColumn(
            label: Text(
              'Actions',
              style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
            ),
          ),
        ],
        rows: users.map((user) {
          final email = user['email'] ?? 'N/A';
          final phone = user['phone'] ?? 'N/A';
          final provider = user['provider'] ?? 'password';
          final createdAt = user['createdAt'];
          final lastSignedIn = user['lastSignedIn'];
          final uid = user['uid'] ?? 'N/A';

          return DataRow(
            cells: [
              DataCell(
                Text(
                  email,
                  style: const TextStyle(color: _textColor, fontWeight: FontWeight.w500),
                ),
              ),
              DataCell(
                Text(
                  phone,
                  style: const TextStyle(color: _textColor),
                ),
              ),
              DataCell(
                Icon(
                  provider == 'password' ? Icons.mail_rounded : Icons.info_outline,
                  color: _textMutedColor,
                  size: 20,
                ),
              ),
              DataCell(
                Text(
                  _formatDateTime(createdAt),
                  style: const TextStyle(color: _textMutedColor),
                ),
              ),
              DataCell(
                Text(
                  _formatDateTime(lastSignedIn),
                  style: const TextStyle(color: _textMutedColor),
                ),
              ),
              DataCell(
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      uid.length > 15 ? '${uid.substring(0, 15)}...' : uid,
                      style: const TextStyle(color: _textMutedColor, fontFamily: 'monospace', fontSize: 13),
                    ),
                    const SizedBox(width: 4),
                    IconButton(
                      icon: const Icon(Icons.copy_rounded, size: 16),
                      color: _primaryAccent,
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(),
                      tooltip: 'Copy UID',
                      onPressed: () {
                        Clipboard.setData(ClipboardData(text: uid));
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('UID copied to clipboard'),
                            duration: Duration(seconds: 1),
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ),
              DataCell(
                IconButton(
                  icon: const Icon(Icons.delete_outline_rounded, color: Colors.redAccent, size: 20),
                  onPressed: () => _deleteUser(uid, email),
                  tooltip: 'Delete User',
                ),
              ),
            ],
          );
        }).toList(),
      ),
    );
  }

  // ListView display (for Mobile/Compact screens)
  Widget _buildUsersList(List<Map<String, dynamic>> users) {
    return ListView.separated(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: users.length,
      separatorBuilder: (context, index) => const Divider(color: Colors.white10),
      itemBuilder: (context, index) {
        final user = users[index];
        final email = user['email'] ?? 'N/A';
        final phone = user['phone'] ?? 'N/A';
        final provider = user['provider'] ?? 'password';
        final createdAt = user['createdAt'];
        final lastSignedIn = user['lastSignedIn'];
        final uid = user['uid'] ?? 'N/A';

        return Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      email,
                      style: const TextStyle(
                        color: _textColor,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  Icon(
                    provider == 'password' ? Icons.mail_rounded : Icons.info_outline,
                    color: _textMutedColor,
                    size: 20,
                  ),
                ],
              ),
              if (phone != 'N/A' && phone.isNotEmpty) ...[
                const SizedBox(height: 6),
                Text(
                  'Phone: $phone',
                  style: const TextStyle(
                    color: _textMutedColor,
                    fontSize: 13,
                  ),
                ),
              ],
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Created',
                        style: TextStyle(color: _textMutedColor, fontSize: 12),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        _formatDateTime(createdAt),
                        style: const TextStyle(color: _textColor, fontSize: 13),
                      ),
                    ],
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Signed In',
                        style: TextStyle(color: _textMutedColor, fontSize: 12),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        _formatDateTime(lastSignedIn),
                        style: const TextStyle(color: _textColor, fontSize: 13),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'User UID',
                          style: TextStyle(color: _textMutedColor, fontSize: 12),
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                uid,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: _textMutedColor,
                                  fontFamily: 'monospace',
                                  fontSize: 12,
                                ),
                              ),
                            ),
                            IconButton(
                              icon: const Icon(Icons.copy, size: 16),
                              color: _primaryAccent,
                              padding: EdgeInsets.zero,
                              constraints: const BoxConstraints(),
                              onPressed: () {
                                Clipboard.setData(ClipboardData(text: uid));
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text('UID copied to clipboard'),
                                    duration: Duration(seconds: 1),
                                  ),
                                );
                              },
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.delete_outline_rounded, color: Colors.redAccent),
                    onPressed: () => _deleteUser(uid, email),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}
