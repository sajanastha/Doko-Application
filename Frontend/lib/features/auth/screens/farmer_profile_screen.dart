import 'package:flutter/material.dart';

import '../user_role.dart';
import 'register_screen.dart';

class FarmerProfileScreen extends StatelessWidget {
  final bool completingProfile;

  const FarmerProfileScreen({super.key, this.completingProfile = false});

  @override
  Widget build(BuildContext context) {
    return RegisterScreen(
      initialRole: UserRole.farmer,
      completingProfile: completingProfile,
    );
  }
}
