import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'core/constants/app_strings.dart';
import 'core/theme/app_theme.dart';
import 'features/auth/controllers/auth_controller.dart';
import 'features/auth/screens/welcome_screen.dart';

/// Root widget of the Doko app.
/// Holds the MaterialApp config — theme, title, and the first screen
/// shown on launch. As you add more screens, named routes can be
/// registered here too (see the commented `routes:` block below) instead
/// of navigating with raw MaterialPageRoute calls everywhere.
class DokoApp extends StatelessWidget {
  const DokoApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => AuthController(),
      child: MaterialApp(
        title: AppStrings.appName,
        debugShowCheckedModeBanner: false,
        theme: AppTheme.lightTheme,

        // The first screen a user sees — photo + Login/Register choice.
        // LoginScreen itself decides where to go next based on
        // AuthController.role once login succeeds.
        home: const WelcomeScreen(),

        // Optional: named routes, once you have more than a couple of
        // screens to navigate between. Each key here matches a route
        // name you'd call with Navigator.pushNamed(context, '/register').
        //
        // routes: {
        //   '/login': (context) => const LoginScreen(),
        //   '/marketplace': (context) => const MarketplaceHomeScreen(),
        // },
      ),
    );
  }
}