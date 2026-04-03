import 'dart:async';

import 'package:flutter/foundation.dart';

import '../models/app_notification.dart';
import 'firestore_service.dart';

class InAppNotificationService extends ChangeNotifier {
  InAppNotificationService({required this.firestoreService});

  final FirestoreService firestoreService;
  final List<AppNotification> _notifications = <AppNotification>[];
  AppNotification? _activeBanner;
  Timer? _bannerTimer;
  StreamSubscription<List<AppNotification>>? _notificationsSubscription;
  String? _userId;

  List<AppNotification> get notifications =>
      List<AppNotification>.unmodifiable(_notifications);

  AppNotification? get activeBanner => _activeBanner;

  int get unreadCount =>
      _notifications.where((notification) => !notification.isRead).length;

  void bindUser(String? userId) {
    _notificationsSubscription?.cancel();
    _userId = userId;
    _notifications.clear();
    _activeBanner = null;

    if (userId == null) {
      notifyListeners();
      return;
    }

    _notificationsSubscription =
        firestoreService.streamNotifications(userId).listen((notifications) {
      _notifications
        ..clear()
        ..addAll(notifications);
      notifyListeners();
    });
  }

  void addBookingNotification({
    required String restaurantName,
    required String date,
    required String time,
    required String tableLabel,
  }) {
    final notification = AppNotification(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      title: 'Table booked',
      message:
          'You have booked $tableLabel at $restaurantName on $date at $time.',
      createdAt: DateTime.now(),
      isRead: false,
    );

    _showBanner(notification);
    final userId = _userId;
    if (userId == null) {
      _notifications.insert(0, notification);
      notifyListeners();
      return;
    }

    unawaited(
      firestoreService.createNotification(
        userId: userId,
        title: notification.title,
        message: notification.message,
      ),
    );
  }

  void dismissBanner() {
    _bannerTimer?.cancel();
    _activeBanner = null;
    notifyListeners();
  }

  void markAllAsRead() {
    final userId = _userId;
    if (userId == null) return;
    unawaited(firestoreService.markAllNotificationsAsRead(userId));
  }

  void _showBanner(AppNotification notification) {
    _bannerTimer?.cancel();
    _activeBanner = notification;
    _bannerTimer = Timer(const Duration(seconds: 4), () {
      _activeBanner = null;
      notifyListeners();
    });
  }

  @override
  void dispose() {
    _bannerTimer?.cancel();
    _notificationsSubscription?.cancel();
    super.dispose();
  }
}
