import 'dart:async';
import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../data/services/api_service.dart';
import '../../data/services/notification_service.dart';
import '../../data/services/user_profile_service.dart';
import '../widgets/empty_state_widget.dart';
import '../widgets/loading_spinner_widget.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  List<Map<String, dynamic>> _notifications = [];
  bool _isLoading = true;
  Timer? _pollTimer;

  @override
  void initState() {
    super.initState();
    _notifications = NotificationService.getNotificationsForUser(UserProfileService.currentUserName);
    _isLoading = _notifications.isEmpty;
    NotificationService.notificationsVersionNotifier.addListener(_onNotificationsChanged);
    _loadNotifications(initial: _notifications.isEmpty);
    _startPolling();
  }

  void _onNotificationsChanged() {
    if (!mounted) return;
    setState(() {
      _notifications = NotificationService.getNotificationsForUser(UserProfileService.currentUserName);
    });
  }

  void _startPolling() {
    _pollTimer?.cancel();
    _pollTimer = Timer.periodic(const Duration(seconds: 4), (_) {
      if (mounted) {
        _loadNotifications(initial: false);
      }
    });
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    NotificationService.notificationsVersionNotifier.removeListener(_onNotificationsChanged);
    super.dispose();
  }

  Future<void> _loadNotifications({bool initial = false}) async {
    if (initial && _notifications.isEmpty) {
      setState(() => _isLoading = true);
    }
    final list = await ApiService.fetchNotifications();
    if (mounted) {
      setState(() {
        _notifications = list;
        _isLoading = false;
      });
    }
  }

  Future<void> _markAllAsRead() async {
    await NotificationService.markAllAsRead();
    await _loadNotifications(initial: false);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Tüm bildirimler okundu olarak işaretlendi.'),
          backgroundColor: AppColors.neonGreenDark,
          duration: Duration(seconds: 2),
        ),
      );
    }
  }

  Future<void> _markSingleAsRead(Map<String, dynamic> n) async {
    if (n['isUnread'] == true) {
      await NotificationService.markAsRead(n['id']?.toString() ?? '');
      setState(() {
        n['isUnread'] = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool hasUnread = _notifications.any((n) => n['isUnread'] == true);

    return Scaffold(
      backgroundColor: AppColors.bgBody,
      appBar: AppBar(
        backgroundColor: AppColors.bgCard,
        elevation: 0,
        title: const Text(
          'Bildirimlerim',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: AppColors.textMain),
        ),
        actions: [
          if (hasUnread)
            TextButton.icon(
              onPressed: _markAllAsRead,
              icon: const Icon(Icons.done_all, color: AppColors.neonCyanDark, size: 18),
              label: const Text(
                'Tümünü Oku',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.neonCyanDark),
              ),
            ),
          IconButton(
            icon: const Icon(Icons.refresh, color: AppColors.neonCyanDark),
            tooltip: 'Yenile',
            onPressed: _loadNotifications,
          ),
        ],
      ),
      body: _isLoading
          ? const AppLoadingSpinner(message: 'Bildirimler Yükleniyor...')
          : _notifications.isEmpty
              ? Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: EmptyStateWidget(
                    icon: Icons.notifications_none_outlined,
                    title: 'Henüz Bildiriminiz Bulunmuyor',
                    description: 'İhalelerinize gelen yeni teklifler, ödeme onayları ve sistem duyuruları burada anlık olarak listelenecektir.',
                    tipMessage: 'Mobil bildirimlerinizi açık tutarak ihalelerinizdeki hareketlerden anında haberdar olabilirsiniz.',
                    actionButtonText: '🔄 Kontrol Et / Yenile',
                    onActionButtonPressed: _loadNotifications,
                  ),
                )
              : RefreshIndicator(
                  onRefresh: _loadNotifications,
                  color: AppColors.neonCyanDark,
                  child: ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: _notifications.length,
                    itemBuilder: (context, index) {
                      final n = _notifications[index];
                      final isUnread = n['isUnread'] as bool? ?? false;
                      final isBroadcast = n['isBroadcast'] as bool? ?? false;

                      return InkWell(
                        onTap: () => _markSingleAsRead(n),
                        borderRadius: BorderRadius.circular(14),
                        child: Container(
                          margin: const EdgeInsets.only(bottom: 12),
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: isBroadcast
                                ? AppColors.bgDarkHeader
                                : (isUnread ? AppColors.neonCyanBg : AppColors.bgCard),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: isBroadcast
                                  ? AppColors.neonPink
                                  : (isUnread ? AppColors.neonPinkDark : AppColors.border),
                              width: (isBroadcast || isUnread) ? 1.5 : 1,
                            ),
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Icon(
                                isBroadcast
                                    ? Icons.campaign
                                    : (isUnread ? Icons.notifications_active : Icons.notifications_none_outlined),
                                color: isBroadcast
                                    ? AppColors.neonPinkDark
                                    : (isUnread ? AppColors.neonPinkDark : AppColors.neonCyanDark),
                                size: 24,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                      children: [
                                        Expanded(
                                          child: Text(
                                            n['title'] as String,
                                            style: TextStyle(
                                              fontWeight: FontWeight.bold,
                                              fontSize: 14,
                                              color: isBroadcast ? Colors.white : AppColors.textMain,
                                            ),
                                          ),
                                        ),
                                        if (isBroadcast)
                                          Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                            decoration: BoxDecoration(
                                              color: AppColors.neonPinkDark,
                                              borderRadius: BorderRadius.circular(8),
                                            ),
                                            child: const Text(
                                              'DUYURU',
                                              style: TextStyle(color: Colors.white, fontSize: 9, fontWeight: FontWeight.bold),
                                            ),
                                          )
                                        else if (isUnread)
                                          Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                            decoration: BoxDecoration(
                                              color: AppColors.neonPinkDark,
                                              borderRadius: BorderRadius.circular(8),
                                            ),
                                            child: const Text(
                                              'YENİ',
                                              style: TextStyle(color: Colors.white, fontSize: 9, fontWeight: FontWeight.bold),
                                            ),
                                          ),
                                      ],
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      n['body'] as String,
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: isBroadcast ? Colors.grey[300] : AppColors.textMuted,
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      n['time'] as String,
                                      style: TextStyle(
                                        fontSize: 10,
                                        color: isBroadcast ? Colors.grey[400] : AppColors.textSubtle,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
    );
  }
}
