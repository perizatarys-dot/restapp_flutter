import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import 'firebase_options.dart';
import 'screens/admin/admin_dashboard_screen.dart';
import 'screens/admin/manage_payments_screen.dart';
import 'screens/admin/manage_reservations_screen.dart';
import 'screens/admin/manage_tables_screen.dart';
import 'screens/customer/all_restaurants_screen.dart';
import 'screens/customer/booking_confirmation_screen.dart';
import 'screens/customer/favorites_screen.dart';
import 'screens/customer/home_screen.dart';
import 'screens/customer/login_screen.dart';
import 'screens/customer/my_bookings_screen.dart';
import 'screens/customer/notifications_screen.dart';
import 'screens/customer/onboarding_screen.dart';
import 'screens/customer/profile_screen.dart';
import 'screens/customer/restaurant_details_screen.dart';
import 'screens/customer/signup_screen.dart';
import 'services/firestore_service.dart';
import 'services/in_app_notification_service.dart';
import 'services/local_favorites_service.dart';
import 'services/local_table_store.dart';
import 'theme/app_theme.dart';
import 'widgets/top_notification_overlay.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  await FirestoreService().seedRestaurantsIfEmpty();
  runApp(const RestApp());
}

class RestApp extends StatefulWidget {
  const RestApp({super.key});

  @override
  State<RestApp> createState() => _RestAppState();
}

class _RestAppState extends State<RestApp> {
  final FirestoreService _firestoreService = FirestoreService();
  late final InAppNotificationService _notificationService =
      InAppNotificationService(firestoreService: _firestoreService);
  late final LocalFavoritesService _favoritesService =
      LocalFavoritesService(firestoreService: _firestoreService);
  final LocalTableStore _tableStore = LocalTableStore();
  late final Stream<User?> _authStateStream = FirebaseAuth.instance.authStateChanges();
  StreamSubscription<User?>? _authSubscription;

  final Map<String, _AdminCredentials> _adminAccountsByCode = {
    '001': const _AdminCredentials(
      restaurantId: 'rest_001',
      email: 'abayas.admin@restapp.kz',
      password: '123456',
    ),
    '002': const _AdminCredentials(
      restaurantId: 'rest_002',
      email: 'chefstar.admin@restapp.kz',
      password: '123456',
    ),
    '003': const _AdminCredentials(
      restaurantId: 'rest_003',
      email: 'musetti.admin@restapp.kz',
      password: '123456',
    ),
    '004': const _AdminCredentials(
      restaurantId: 'rest_004',
      email: 'discovery.admin@restapp.kz',
      password: '123456',
    ),
    '005': const _AdminCredentials(
      restaurantId: 'rest_005',
      email: 'beshbq.admin@restapp.kz',
      password: '123456',
    ),
  };

  String? _activeAdminRestaurantId;

  @override
  void initState() {
    super.initState();
    _bindUserScopedData(FirebaseAuth.instance.currentUser);
    _authSubscription = _authStateStream.listen(_bindUserScopedData);
  }

  @override
  void dispose() {
    _authSubscription?.cancel();
    _favoritesService.dispose();
    _notificationService.dispose();
    _tableStore.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Tablee',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      builder: (context, child) {
        return AnimatedBuilder(
          animation: _notificationService,
          builder: (context, _) {
            return Stack(
              children: [
                if (child != null) child,
                TopNotificationOverlay(
                  notification: _notificationService.activeBanner,
                  onDismiss: _notificationService.dismissBanner,
                ),
              ],
            );
          },
        );
      },
      routes: {
        '/': (_) => StreamBuilder<User?>(
              stream: _authStateStream,
              builder: (context, snapshot) {
                final user = snapshot.data ?? FirebaseAuth.instance.currentUser;
                if (snapshot.connectionState == ConnectionState.waiting &&
                    user == null &&
                    !snapshot.hasData) {
                  return const Scaffold(
                    body: Center(child: CircularProgressIndicator()),
                  );
                }
                if (user != null) {
                  return HomeScreen(firestoreService: _firestoreService);
                }
                return OnboardingScreen(
                  onContinue: (_) => _goTo(_, '/login'),
                );
              },
            ),
        '/login': (_) => LoginScreen(
              onAdminLogin: _loginAdmin,
            ),
        '/signup': (_) => SignUpScreen(firestoreService: _firestoreService),
        '/home': (_) => HomeScreen(firestoreService: _firestoreService),
        '/restaurants': (_) => AllRestaurantsScreen(firestoreService: _firestoreService),
        '/favorites': (_) => FavoritesScreen(
              firestoreService: _firestoreService,
              favoritesService: _favoritesService,
            ),
        '/bookings': (_) => MyBookingsScreen(firestoreService: _firestoreService),
        '/profile': (_) => ProfileScreen(
              notificationService: _notificationService,
              firestoreService: _firestoreService,
            ),
        '/notifications': (_) => NotificationsScreen(
              notificationService: _notificationService,
            ),
        '/admin': (_) => AdminDashboardScreen(
              firestoreService: _firestoreService,
              tableStore: _tableStore,
              restaurantId: _currentAdminRestaurantId,
              onLogout: _logoutAdmin,
            ),
        '/admin/tables': (_) => ManageTablesScreen(
              tableStore: _tableStore,
              restaurantId: _currentAdminRestaurantId,
            ),
        '/admin/reservations': (_) => ManageReservationsScreen(
              firestoreService: _firestoreService,
              restaurantId: _currentAdminRestaurantId,
            ),
        '/admin/payments': (_) => ManagePaymentsScreen(
              firestoreService: _firestoreService,
              restaurantId: _currentAdminRestaurantId,
            ),
      },
      onGenerateRoute: (settings) {
        if (settings.name == '/restaurant-details') {
          final args = settings.arguments as RestaurantDetailsArgs;
          return MaterialPageRoute(
            builder: (_) => RestaurantDetailsScreen(
              restaurant: args.restaurant,
              favoritesService: _favoritesService,
            ),
          );
        }
        if (settings.name == '/booking-confirmation') {
          final args = settings.arguments as BookingConfirmationArgs;
          return MaterialPageRoute(
            builder: (_) => BookingConfirmationScreen(
              restaurant: args.restaurant,
              bookingTime: args.bookingTime,
              guestCount: args.guestCount,
              firestoreService: _firestoreService,
              notificationService: _notificationService,
              tableStore: _tableStore,
            ),
          );
        }
        return null;
      },
    );
  }

  void _bindUserScopedData(User? user) {
    _favoritesService.bindUser(user?.uid);
    _notificationService.bindUser(user?.uid);
  }

  String get _currentAdminRestaurantId => _activeAdminRestaurantId ?? 'rest_001';

  void _goTo(BuildContext context, String route) {
    Navigator.of(context).pushReplacementNamed(route);
  }

  void _loginAdmin(
    BuildContext context,
    String restaurantCode,
    String email,
    String password,
  ) {
    final code = _normalizeRestaurantCode(restaurantCode);
    if (code == null) {
      _showMessage(context, 'Enter valid restaurant ID (for example: 002)');
      return;
    }

    final credentials = _adminAccountsByCode[code];
    if (credentials == null) {
      _showMessage(context, 'Restaurant ID not found');
      return;
    }

    if (credentials.email != email.trim().toLowerCase() || credentials.password != password) {
      _showMessage(context, 'Incorrect admin email or password for this restaurant ID');
      return;
    }

    setState(() {
      _activeAdminRestaurantId = credentials.restaurantId;
    });
    _goTo(context, '/admin');
  }

  void _logoutAdmin() {
    setState(() {
      _activeAdminRestaurantId = null;
    });
  }

  String? _normalizeRestaurantCode(String input) {
    final raw = input.trim().toLowerCase();
    if (raw.isEmpty) return null;
    if (raw.startsWith('rest_') && raw.length >= 8) {
      return raw.substring(raw.length - 3);
    }
    final digits = raw.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.isEmpty) return null;
    return digits.length >= 3 ? digits.substring(digits.length - 3) : digits.padLeft(3, '0');
  }

  void _showMessage(BuildContext context, String message) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }
}

class _AdminCredentials {
  final String restaurantId;
  final String email;
  final String password;

  const _AdminCredentials({
    required this.restaurantId,
    required this.email,
    required this.password,
  });
}
