import 'package:flutter/material.dart';
import '../../theme/colors.dart';
import 'admin_dashboard_screen.dart';
import 'admin_users_screen.dart';
import 'admin_machines_screen.dart';
import 'admin_audit_log_screen.dart';

class AdminPanelLayout extends StatefulWidget {
  final VoidCallback? onSwitchToMobileApp;
  final VoidCallback? onLogout;

  const AdminPanelLayout({
    super.key,
    this.onSwitchToMobileApp,
    this.onLogout,
  });

  @override
  State<AdminPanelLayout> createState() => _AdminPanelLayoutState();
}

class _AdminPanelLayoutState extends State<AdminPanelLayout>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  late final List<Widget> _screens;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
    _tabController.addListener(() {
      if (mounted) setState(() {});
    });

    _screens = [
      AdminDashboardScreen(onNavigate: (index) => _onTabSelected(index)),
      const AdminUsersScreen(),
      const AdminMachinesScreen(),
      const AdminAuditLogScreen(),
    ];
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  void _onTabSelected(int index) {
    if (index >= 0 && index < _screens.length) {
      _tabController.animateTo(index);
    }
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final isCompact = screenWidth < 700;

    return Scaffold(
      backgroundColor: GoviColors.background,
      appBar: AppBar(
        automaticallyImplyLeading: false,
        backgroundColor: GoviColors.primaryDark,
        foregroundColor: Colors.white,
        elevation: 2,
        titleSpacing: 16,
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.15),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Text('🌾', style: TextStyle(fontSize: 18)),
            ),
            const SizedBox(width: 10),
            Flexible(
              child: Text(
                isCompact ? 'පරිපාලක (Admin)' : 'ගොවිපල පරිපාලක පුවරුව (Govipala Admin)',
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 17,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            if (!isCompact) ...[
              const SizedBox(width: 10),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: GoviColors.accent,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Text(
                  'පදවිය නියමුව (Padaviya Pilot)',
                  style: TextStyle(
                    color: GoviColors.textPrimary,
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ],
        ),
        actions: [
          if (widget.onSwitchToMobileApp != null)
            isCompact
                ? IconButton(
                    tooltip: 'මොබයිල් දැක්ම (Mobile App)',
                    icon: const Icon(Icons.phone_android, color: Colors.white),
                    onPressed: widget.onSwitchToMobileApp,
                  )
                : TextButton.icon(
                    style: TextButton.styleFrom(
                      foregroundColor: Colors.white,
                      backgroundColor: Colors.white.withOpacity(0.15),
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    ),
                    icon: const Icon(Icons.phone_android, size: 16),
                    label: const Text(
                      'මොබයිල් දැක්ම (Mobile App)',
                      style: TextStyle(fontSize: 12),
                    ),
                    onPressed: widget.onSwitchToMobileApp,
                  ),
          // Reserved space for the floating Logout/Online pill on the top right
          SizedBox(width: isCompact ? 196 : 220),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(48),
          child: Container(
            width: double.infinity,
            decoration: const BoxDecoration(
              color: Color(0xFF1E4D38),
              border: Border(
                bottom: BorderSide(color: Colors.black26, width: 1),
              ),
            ),
            child: TabBar(
              controller: _tabController,
              isScrollable: isCompact,
              tabAlignment: isCompact ? TabAlignment.start : TabAlignment.center,
              indicatorColor: GoviColors.accent,
              indicatorWeight: 3.5,
              indicatorSize: TabBarIndicatorSize.tab,
              labelColor: Colors.white,
              unselectedLabelColor: Colors.white70,
              labelStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
              unselectedLabelStyle: const TextStyle(fontWeight: FontWeight.normal, fontSize: 13),
              tabs: const [
                Tab(
                  icon: Icon(Icons.dashboard_rounded, size: 18),
                  text: 'පුවරුව (Dashboard)',
                  iconMargin: EdgeInsets.only(bottom: 2),
                ),
                Tab(
                  icon: Icon(Icons.people_alt_rounded, size: 18),
                  text: 'පරිශීලකයින් (Users)',
                  iconMargin: EdgeInsets.only(bottom: 2),
                ),
                Tab(
                  icon: Icon(Icons.precision_manufacturing_rounded, size: 18),
                  text: 'යන්ත්‍ර (Machines)',
                  iconMargin: EdgeInsets.only(bottom: 2),
                ),
                Tab(
                  icon: Icon(Icons.history_edu_rounded, size: 18),
                  text: 'විගණනය (Audit Log)',
                  iconMargin: EdgeInsets.only(bottom: 2),
                ),
              ],
            ),
          ),
        ),
      ),
      body: IndexedStack(
        index: _tabController.index,
        children: _screens,
      ),
    );
  }
}
