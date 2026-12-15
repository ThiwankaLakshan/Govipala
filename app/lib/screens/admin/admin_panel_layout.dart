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

  Tab _buildAdminTab(IconData icon, String label) {
    return Tab(
      height: 50,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 18),
          const SizedBox(width: 8),
          Flexible(
            child: Text(label, overflow: TextOverflow.ellipsis),
          ),
        ],
      ),
    );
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
          preferredSize: const Size.fromHeight(50),
          child: Container(
            width: double.infinity,
            height: 50,
            decoration: const BoxDecoration(
              color: Color(0xFF1E4D38),
              border: Border(
                bottom: BorderSide(color: Colors.black26, width: 1),
              ),
            ),
            child: TabBar(
              controller: _tabController,
              isScrollable: isCompact,
              tabAlignment: isCompact ? TabAlignment.start : TabAlignment.fill,
              dividerColor: Colors.transparent,
              indicatorSize: TabBarIndicatorSize.tab,
              indicator: BoxDecoration(
                color: Colors.white.withOpacity(0.12),
                border: const Border(
                  bottom: BorderSide(color: GoviColors.accent, width: 3.5),
                ),
              ),
              labelColor: Colors.white,
              unselectedLabelColor: Colors.white70,
              labelStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
              unselectedLabelStyle: const TextStyle(fontWeight: FontWeight.w500, fontSize: 13),
              labelPadding: EdgeInsets.symmetric(horizontal: isCompact ? 16 : 8),
              tabs: [
                _buildAdminTab(Icons.dashboard_rounded, 'පුවරුව (Dashboard)'),
                _buildAdminTab(Icons.people_alt_rounded, 'පරිශීලකයින් (Users)'),
                _buildAdminTab(Icons.precision_manufacturing_rounded, 'යන්ත්‍ර (Machines)'),
                _buildAdminTab(Icons.history_edu_rounded, 'විගණනය (Audit Log)'),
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
