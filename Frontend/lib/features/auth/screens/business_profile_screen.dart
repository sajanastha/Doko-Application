import 'package:flutter/material.dart';

import '../user_role.dart';
import 'register_screen.dart';

class BusinessProfileScreen extends StatelessWidget {
  final bool completingProfile;

  const BusinessProfileScreen({super.key, this.completingProfile = false});

  @override
  Widget build(BuildContext context) {
    return RegisterScreen(
      initialRole: UserRole.business,
      completingProfile: completingProfile,
    );
  }
}
