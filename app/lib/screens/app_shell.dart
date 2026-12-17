import 'package:flutter/material.dart';
import '../services/offline_cache_service.dart';
import '../services/auth_service.dart';
import '../widgets/offline_banner.dart';
import 'farmer/home_screen.dart';
import 'owner/home_screen.dart';
import 'admin/admin_panel_layout.dart';
import 'auth/login_screen.dart';

enum AppViewMode { auth, farmer, owner, admin }

class AppShell extends StatefulWidget {
  final AppViewMode? initialMode;

  const AppShell({super.key, this.initialMode});

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  late AppViewMode _currentMode;
  final AuthService _authService = AuthService();

  @override
  void initState() {
    super.initState();
    // Default to login page on first entrance as requested
    _currentMode = widget.initialMode ?? AppViewMode.auth;
    _authService.init();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        // Active view screen with top offline banner
        Positioned.fill(
          child: Column(
            children: [
              ValueListenableBuilder<ConnectionStateStatus>(
                valueListenable: OfflineCacheService.connectionStatus,
                builder: (context, status, _) {
                  return OfflineBanner(
                    isOffline: status == ConnectionStateStatus.offline,
                    isSyncing: status == ConnectionStateStatus.syncing,
                  );
                },
              ),
              Expanded(child: _buildCurrentView()),
            ],
          ),
        ),

        // Compact floating Logout button on authenticated screens only
        if (_currentMode != AppViewMode.auth)
          Positioned(
            top: 10,
            right: 12,
            child: SafeArea(
              child: Material(
                color: Colors.transparent,
                child: Tooltip(
                  message: 'පද්ධතියෙන් ඉවත්වන්න (Logout)',
                  child: InkWell(
                    onTap: () async {
                      await _authService.logout();
                      if (mounted) {
                        setState(() => _currentMode = AppViewMode.auth);
                      }
                    },
                    borderRadius: BorderRadius.circular(14),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.red.shade700.withAlpha(235),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: Colors.white24, width: 1),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.logout_rounded, size: 12, color: Colors.white),
                          SizedBox(width: 4),
                          Text(
                            'Logout',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 10.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildCurrentView() {
    switch (_currentMode) {
      case AppViewMode.auth:
        return LoginScreen(
          authService: _authService,
          onLoginSuccess: (roleKey) {
            setState(() {
              if (roleKey == 'admin') {
                _currentMode = AppViewMode.admin;
              } else if (roleKey == 'owner' || roleKey == 'machine_owner') {
                _currentMode = AppViewMode.owner;
              } else {
                _currentMode = AppViewMode.farmer;
              }
            });
          },
        );
      case AppViewMode.farmer:
        return FarmerHomeScreen(
          onLogout: () async {
            await _authService.logout();
            setState(() => _currentMode = AppViewMode.auth);
          },
        );
      case AppViewMode.owner:
        return OwnerHomeScreen(
          onLogout: () async {
            await _authService.logout();
            setState(() => _currentMode = AppViewMode.auth);
          },
        );
      case AppViewMode.admin:
        return AdminPanelLayout(
          onSwitchToMobileApp: () => setState(() => _currentMode = AppViewMode.farmer),
          onLogout: () async {
            await _authService.logout();
            setState(() => _currentMode = AppViewMode.auth);
          },
        );
    }
  }
}
