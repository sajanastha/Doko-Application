import 'package:flutter/widgets.dart';

class PasswordResetLocalizations {
  final Locale locale;

  const PasswordResetLocalizations(this.locale);

  static PasswordResetLocalizations of(BuildContext context) =>
      PasswordResetLocalizations(Localizations.localeOf(context));

  String t(String key) {
    final strings = locale.languageCode == 'ne' ? _ne : _en;
    return strings[key] ?? _en[key] ?? key;
  }
}

const Map<String, String> _en = {
  'forgotTitle': 'Forgot password?',
  'forgotDescription': 'Enter the email address linked to your DOKO account. We will send a one-time reset code if an account exists.',
  'email': 'Email address',
  'continueToPassword': 'Continue to new password',
  'resetTitle': 'New password',
  'resetDescription':
      'Enter the one-time code sent to your email, then choose a new password.',
  'resetCode': 'One-time reset code',
  'newPassword': 'New Password',
  'confirmPassword': 'Confirm Password',
  'passwordsDoNotMatch': 'Passwords do not match.',
  'passwordTooShort': 'Use at least 8 characters.',
  'required': 'This field is required.',
  'validEmail': 'Enter a valid email address.',
  'resetPassword': 'Reset password',
  'resetSuccessTitle': 'Password updated',
  'resetSuccess': 'Your password has been changed. You can now log in.',
  'backToLogin': 'Back to log in',
  'requestFailed': 'Could not send reset instructions. Please try again.',
  'resetFailed': 'Could not reset the password. Check the code and try again.',
  'rateLimited': 'Too many attempts. Please wait and try again.',
  'showPassword': 'Show password',
  'hidePassword': 'Hide password',
  'back': 'Back',
};

const Map<String, String> _ne = {
  'forgotTitle': 'पासवर्ड बिर्सनुभयो?',
  'forgotDescription': 'आफ्नो DOKO खातासँग जोडिएको इमेल लेख्नुहोस्। खाता भएमा एकपटक प्रयोग हुने रिसेट कोड पठाइनेछ।',
  'email': 'इमेल ठेगाना',
  'continueToPassword': 'नयाँ पासवर्डमा जानुहोस्',
  'resetTitle': 'नयाँ पासवर्ड',
  'resetDescription':
      'इमेलमा पठाइएको एकपटक प्रयोग हुने कोड राखेर नयाँ पासवर्ड छान्नुहोस्।',
  'resetCode': 'एकपटक प्रयोग हुने रिसेट कोड',
  'newPassword': 'नयाँ पासवर्ड',
  'confirmPassword': 'पासवर्ड पुष्टि गर्नुहोस्',
  'passwordsDoNotMatch': 'पासवर्डहरू मेल खाएनन्।',
  'passwordTooShort': 'कम्तीमा ८ अक्षर प्रयोग गर्नुहोस्।',
  'required': 'यो विवरण आवश्यक छ।',
  'validEmail': 'मान्य इमेल ठेगाना लेख्नुहोस्।',
  'resetPassword': 'पासवर्ड रिसेट गर्नुहोस्',
  'resetSuccessTitle': 'पासवर्ड अद्यावधिक भयो',
  'resetSuccess': 'तपाईंको पासवर्ड परिवर्तन भयो। अब लग इन गर्न सक्नुहुन्छ।',
  'backToLogin': 'लग इनमा फर्कनुहोस्',
  'requestFailed': 'रिसेट निर्देशन पठाउन सकिएन। कृपया पुनः प्रयास गर्नुहोस्।',
  'resetFailed': 'पासवर्ड रिसेट गर्न सकिएन। कोड जाँचेर पुनः प्रयास गर्नुहोस्।',
  'rateLimited': 'धेरै पटक प्रयास भयो। केही समयपछि पुनः प्रयास गर्नुहोस्।',
  'showPassword': 'पासवर्ड देखाउनुहोस्',
  'hidePassword': 'पासवर्ड लुकाउनुहोस्',
  'back': 'पछाडि',
};
