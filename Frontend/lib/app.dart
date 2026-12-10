import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';

import 'core/constants/app_colors.dart';
import 'core/constants/app_strings.dart';
import 'core/constants/app_text_styles.dart';
import 'core/localization/language_provider.dart';
import 'core/services/api_service.dart';
import 'core/theme/app_theme.dart';
import 'features/auth/controllers/auth_controller.dart';
import 'features/auth/screens/login_screen.dart';
import 'features/auth/screens/role_selection_screen.dart';
import 'features/auth/screens/welcome_screen.dart';
import 'features/chat/controllers/conversations_controller.dart';
import 'features/farmer_dashboard/screens/dashboard_screen.dart';
import 'features/marketplace/controllers/orders_controller.dart';
import 'features/marketplace/controllers/products_controller.dart';
import 'features/marketplace/screens/marketplace_home_screen.dart';
import 'features/notifications/controllers/notification_controller.dart';
import 'l10n/app_localizations.dart';

/// Root widget of the Doko app.
/// Holds the MaterialApp config — theme, title, and the first screen
/// shown on launch — plus the app-wide controllers (login state,
/// products, orders) that talk to the Django backend.
class DokoApp extends StatefulWidget {
  final LanguageProvider languageProvider;

  const DokoApp({super.key, required this.languageProvider});

  @override
  State<DokoApp> createState() => _DokoAppState();
}

class _DokoAppState extends State<DokoApp> {
  final GlobalKey<NavigatorState> _navigatorKey = GlobalKey<NavigatorState>();

  late final AuthController _auth = AuthController();
  late final ProductsController _products = ProductsController();
  late final OrdersController _orders = OrdersController();
  late final ConversationsController _conversations = ConversationsController();
  late final NotificationController _notifications = NotificationController();

  @override
  void initState() {
    super.initState();
    _notifications.onNewNotification = (notification) {
      if (notification.isChatMessage) {
        _conversations.load(currentProfileId: _auth.profileId);
      }
    };

    // If the server rejects our tokens (expired / logged out elsewhere),
    // forget everything and send the user back to the login screen.
    ApiService.instance.onSessionExpired = () {
      _auth.clearLocalState();
      _products.reset();
      _orders.reset();
      _conversations.clear();
      _notifications.clear();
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
        ChangeNotifierProvider<ConversationsController>.value(
          value: _conversations,
        ),
        ChangeNotifierProvider<NotificationController>.value(
          value: _notifications,
        ),
        ChangeNotifierProvider<LanguageProvider>.value(
          value: widget.languageProvider,
        ),
      ],
      child: Consumer<LanguageProvider>(
        builder: (context, language, _) => MaterialApp(
          navigatorKey: _navigatorKey,
          title: AppStrings.appName,
          locale: language.locale,
          supportedLocales: LanguageProvider.supportedLocales,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          debugShowCheckedModeBanner: false,
          theme: AppTheme.lightTheme,

          // Keep the upstream startup gate, including role selection for
          // accounts whose profile setup is incomplete.
          home: const _StartupGate(),
        ),
      ),
    );
  }
}

class _StartupGate extends StatefulWidget {
  const _StartupGate();

  @override
  State<_StartupGate> createState() => _StartupGateState();
}

class _StartupGateState extends State<_StartupGate> {
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _restore());
  }

  Future<void> _restore() async {
    final auth = context.read<AuthController>();
    await auth.restoreSession();
    if (!mounted) return;
    setState(() => _loading = false);
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const _SplashScreen();

    final auth = context.watch<AuthController>();
    if (auth.needsProfileSetup) {
      return const RoleSelectionScreen(completingProfile: true);
    }
    if (auth.isFarmer) return const FarmerDashboardScreen();
    if (auth.isBusiness) return const MarketplaceHomeScreen();
    return const WelcomeScreen();
  }
}

class _SplashScreen extends StatelessWidget {
  const _SplashScreen();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Image.asset(
              'assets/images/logo.png',
              width: 96,
              height: 96,
              errorBuilder: (_, _, _) => const Icon(
                Icons.eco_rounded,
                size: 72,
                color: AppColors.primaryDark,
              ),
            ),
            const SizedBox(height: 16),
            Text(AppStrings.appName, style: AppTextStyles.h1),
            const SizedBox(height: 24),
            const SizedBox(
              height: 24,
              width: 24,
              child: CircularProgressIndicator(
                strokeWidth: 2.4,
                color: AppColors.primaryDark,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
