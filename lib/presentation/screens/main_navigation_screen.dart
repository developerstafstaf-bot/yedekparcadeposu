import 'dart:async';
import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../data/services/api_service.dart';
import '../../data/services/notification_service.dart';
import '../../data/services/user_profile_service.dart';
import 'auctions_screen.dart';
import 'create_auction_screen.dart';
import 'notifications_screen.dart';
import 'profile_screen.dart';
import 'admin_dashboard_screen.dart';

class MainNavigationScreen extends StatefulWidget {
  const MainNavigationScreen({super.key});

  @override
  State<MainNavigationScreen> createState() => _MainNavigationScreenState();
}

class _MainNavigationScreenState extends State<MainNavigationScreen> {
  int _currentIndex = 0;
  Key _auctionsKey = UniqueKey();
  Timer? _bgNotifTimer;

  @override
  void initState() {
    super.initState();
    NotificationService.updateUnreadCount();
    _startBgSync();
  }

  void _startBgSync() {
    _bgNotifTimer?.cancel();
    _bgNotifTimer = Timer.periodic(const Duration(seconds: 6), (_) {
      if (mounted) {
        ApiService.fetchNotifications();
      }
    });
  }

  @override
  void dispose() {
    _bgNotifTimer?.cancel();
    super.dispose();
  }

  void _onAuctionCreated() {
    setState(() {
      _auctionsKey = UniqueKey(); // Force refresh AuctionsScreen
      _currentIndex = 0; // Switch tab to İhaleler
    });
  }

  void _showLocationWarningDialog(String actionName) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.bgCard,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: Colors.amber, width: 1.5),
        ),
        title: const Row(
          children: [
            Icon(Icons.location_off, color: Colors.amber),
            SizedBox(width: 8),
            Text('Konum Bilgisi Eksik', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
          ],
        ),
        content: Text(
          'Lütfen $actionName için önce profilinizden İl ve İlçe konum bilgilerinizi tamamlayın.',
          style: const TextStyle(color: AppColors.textMain, fontSize: 13),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('İptal', style: TextStyle(color: AppColors.textMuted)),
          ),
          ElevatedButton.icon(
            onPressed: () {
              Navigator.pop(ctx);
              setState(() {
                _currentIndex = UserProfileService.currentIsAdmin ? 4 : 3; // Switch tab to ProfileScreen
              });
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.amber.shade800,
              foregroundColor: Colors.white,
            ),
            icon: const Icon(Icons.person, size: 16),
            label: const Text('👤 Profile Git & Doldur', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bool isAdmin = UserProfileService.currentIsAdmin;

    final List<Widget> screens = [
      AuctionsScreen(key: _auctionsKey),
      CreateAuctionScreen(onAuctionCreated: _onAuctionCreated),
      if (isAdmin) const AdminDashboardScreen(),
      const NotificationsScreen(),
      const ProfileScreen(),
    ];

    return Scaffold(
      body: IndexedStack(
        index: _currentIndex >= screens.length ? 0 : _currentIndex,
        children: screens,
      ),
      bottomNavigationBar: ValueListenableBuilder<int>(
        valueListenable: NotificationService.unreadCountNotifier,
        builder: (context, unreadCount, _) {
          final bool hasUnread = unreadCount > 0;

          return Container(
            decoration: const BoxDecoration(
              border: Border(top: BorderSide(color: AppColors.border, width: 1)),
            ),
            child: BottomNavigationBar(
              currentIndex: _currentIndex >= screens.length ? 0 : _currentIndex,
              onTap: (index) {
                if (index == 1 && !UserProfileService.hasLocationInfo()) {
                  _showLocationWarningDialog('ihale açabilmek');
                  return;
                }
                setState(() {
                  if (index == 0) _auctionsKey = UniqueKey();
                  _currentIndex = index;
                });
              },
              type: BottomNavigationBarType.fixed,
              backgroundColor: AppColors.bgCard,
              selectedItemColor: AppColors.neonCyanDark,
              unselectedItemColor: AppColors.textMuted,
              selectedFontSize: 10.5,
              unselectedFontSize: 10.5,
              selectedLabelStyle: const TextStyle(fontWeight: FontWeight.bold),
              items: [
                const BottomNavigationBarItem(
                  icon: Icon(Icons.gavel_outlined),
                  activeIcon: Icon(Icons.gavel, color: AppColors.neonCyanDark),
                  label: 'İhaleler',
                ),
                const BottomNavigationBarItem(
                  icon: Icon(Icons.add_circle_outline),
                  activeIcon: Icon(Icons.add_circle, color: AppColors.neonGreenDark),
                  label: 'İhale Oluştur',
                ),
                if (isAdmin)
                  const BottomNavigationBarItem(
                    icon: Icon(Icons.admin_panel_settings_outlined),
                    activeIcon: Icon(Icons.admin_panel_settings, color: Colors.amber),
                    label: '👑 Yönetim',
                  ),
                BottomNavigationBarItem(
                  icon: hasUnread
                      ? Badge(
                          label: Text(
                            '$unreadCount',
                            style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.white),
                          ),
                          backgroundColor: AppColors.neonPinkDark,
                          child: const Icon(Icons.notifications_active, color: AppColors.neonPinkDark),
                        )
                      : const Icon(Icons.notifications_none_outlined),
                  activeIcon: hasUnread
                      ? Badge(
                          label: Text(
                            '$unreadCount',
                            style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.white),
                          ),
                          backgroundColor: AppColors.neonPinkDark,
                          child: const Icon(Icons.notifications_active, color: AppColors.neonPinkDark),
                        )
                      : const Icon(Icons.notifications, color: AppColors.neonCyanDark),
                  label: 'Bildirimler',
                ),
                const BottomNavigationBarItem(
                  icon: Icon(Icons.person_outline),
                  activeIcon: Icon(Icons.person, color: AppColors.neonCyanDark),
                  label: 'Profilim',
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
