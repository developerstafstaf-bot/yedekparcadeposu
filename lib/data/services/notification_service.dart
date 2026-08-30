import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'user_profile_service.dart';

class NotificationService {
  static final List<Map<String, dynamic>> userNotifications = [];
  static File? _notificationsFile;
  static final ValueNotifier<int> unreadCountNotifier = ValueNotifier<int>(0);
  static final ValueNotifier<int> notificationsVersionNotifier = ValueNotifier<int>(0);

  static Future<void> init() async {
    try {
      final dir = await getApplicationDocumentsDirectory();
      _notificationsFile = File('${dir.path}/ypd_notifications.json');
      await loadNotifications();
    } catch (e) {
      // Storage fallback
    }
  }

  static void updateUnreadCount() {
    final currentMail = UserProfileService.currentEmail.trim().toLowerCase();
    final currentName = UserProfileService.currentUserName.replaceAll('(Siz)', '').trim().toLowerCase();

    final unreadList = userNotifications.where((n) {
      if (n['isUnread'] != true) return false;
      final isBroadcast = n['isBroadcast'] == true;
      final recipient = n['recipient']?.toString().trim().toLowerCase();

      // Only true broadcast notifications are visible to all users
      if (isBroadcast) return true;

      // Private notification must have a valid recipient and match current user
      if (recipient == null || recipient.isEmpty) return false;

      // Strict exact match by Email or Name
      if (currentMail.isNotEmpty && recipient == currentMail) return true;
      if (currentName.isNotEmpty && recipient == currentName) return true;

      return false;
    }).toList();

    unreadCountNotifier.value = unreadList.length;
    notificationsVersionNotifier.value++;
  }

  static Future<void> addNotification({
    required String title,
    required String body,
    String? recipient,
    bool isBroadcast = false,
  }) async {
    final targetRecipient = (recipient != null && recipient.trim().isNotEmpty)
        ? recipient.replaceAll('(Siz)', '').trim().toLowerCase()
        : (isBroadcast ? null : UserProfileService.currentEmail.trim().toLowerCase());

    final notif = {
      'id': 'notif-${DateTime.now().millisecondsSinceEpoch}',
      'title': title,
      'body': body,
      'recipient': targetRecipient,
      'time': 'Az önce',
      'isUnread': true,
      'isBroadcast': isBroadcast,
      'createdAt': DateTime.now().toIso8601String(),
    };

    userNotifications.insert(0, notif);
    updateUnreadCount();
    await saveNotifications();
  }

  static List<Map<String, dynamic>> getNotificationsForUser(String username) {
    final currentMail = UserProfileService.currentEmail.trim().toLowerCase();
    final cleanUser = username.replaceAll('(Siz)', '').trim().toLowerCase();

    return userNotifications.where((n) {
      final isBroadcast = n['isBroadcast'] == true;
      final recipient = n['recipient']?.toString().trim().toLowerCase();

      // Only true broadcast notifications are visible to all users
      if (isBroadcast) return true;

      // Private notification without recipient must not leak to everyone
      if (recipient == null || recipient.isEmpty) return false;

      // Strict exact match by Email or Name
      if (currentMail.isNotEmpty && recipient == currentMail) return true;
      if (cleanUser.isNotEmpty && recipient == cleanUser) return true;

      return false;
    }).toList();
  }

  static Future<void> markAllAsRead() async {
    for (var n in userNotifications) {
      n['isUnread'] = false;
    }
    updateUnreadCount();
    await saveNotifications();
  }

  static Future<void> markAsRead(String id) async {
    for (var n in userNotifications) {
      if (n['id']?.toString() == id) {
        n['isUnread'] = false;
        break;
      }
    }
    updateUnreadCount();
    await saveNotifications();
  }

  static Future<void> saveNotifications() async {
    if (_notificationsFile == null) return;
    try {
      await _notificationsFile!.writeAsString(json.encode(userNotifications));
    } catch (e) {
      // Ignore
    }
  }

  static Future<void> loadNotifications() async {
    if (_notificationsFile == null || !await _notificationsFile!.exists()) {
      if (userNotifications.isEmpty) {
        userNotifications.addAll([
          {
            'id': 'notif-welcome',
            'title': '🎉 YedekParçaDeposu\'na Hoş Geldiniz!',
            'body': 'İhale açarak parça arayabilir, diğer ihalelere teklif vererek parça satışı yapabilirsiniz.',
            'time': 'Bugün',
            'isUnread': true,
            'isBroadcast': true,
            'createdAt': DateTime.now().toIso8601String(),
          }
        ]);
        updateUnreadCount();
        await saveNotifications();
      }
      return;
    }
    try {
      final content = await _notificationsFile!.readAsString();
      if (content.trim().isEmpty) return;
      final List<dynamic> list = json.decode(content);
      userNotifications.clear();
      for (var item in list) {
        if (item is Map<String, dynamic>) {
          userNotifications.add(item);
        }
      }
      updateUnreadCount();
    } catch (e) {
      // Ignore
    }
  }
}
