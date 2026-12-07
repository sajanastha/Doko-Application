import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'core/constants/app_strings.dart';
import 'core/services/api_service.dart';
import 'core/theme/app_theme.dart';
import 'features/auth/controllers/auth_controller.dart';
import 'features/auth/screens/login_screen.dart';
import 'features/auth/screens/welcome_screen.dart';
import 'features/marketplace/controllers/orders_controller.dart';
import 'features/marketplace/controllers/products_controller.dart';

/// Root widget of the Doko app.
/// Holds the MaterialApp config — theme, title, and the first screen
/// shown on launch — plus the app-wide controllers (login state,
/// products, orders) that talk to the Django backend.
class DokoApp extends StatefulWidget {
  const DokoApp({super.key});

  @override
  State<DokoApp> createState() => _DokoAppState();
}

class _DokoAppState extends State<DokoApp> {
  final GlobalKey<NavigatorState> _navigatorKey = GlobalKey<NavigatorState>();

  late final AuthController _auth = AuthController();
  late final ProductsController _products = ProductsController();
  late final OrdersController _orders = OrdersController();

  @override
  void initState() {
    super.initState();
    // If the server rejects our tokens (expired / logged out elsewhere),
    // forget everything and send the user back to the login screen.
    ApiService.instance.onSessionExpired = () {
      _auth.clearLocalState();
      _products.reset();
      _orders.reset();
      _navigatorKey.currentState?.pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const LoginScreen()),
            (route) => false,
      );
    };
  }

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider<AuthController>.value(value: _auth),
        ChangeNotifierProvider<ProductsController>.value(value: _products),
        ChangeNotifierProvider<OrdersController>.value(value: _orders),
      ],
      child: MaterialApp(
        navigatorKey: _navigatorKey,
        title: AppStrings.appName,
        debugShowCheckedModeBanner: false,
        theme: AppTheme.lightTheme,

        // The first screen a user sees — photo + Login/Register choice.
        // LoginScreen itself decides where to go next based on
        // AuthController.role once login succeeds.
        home: const WelcomeScreen(),
      ),
    );
  }
}