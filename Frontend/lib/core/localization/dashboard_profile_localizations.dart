import 'package:flutter/widgets.dart';

class DashboardProfileLocalizations {
  final Locale locale;

  const DashboardProfileLocalizations(this.locale);

  static DashboardProfileLocalizations of(BuildContext context) =>
      DashboardProfileLocalizations(Localizations.localeOf(context));

  String t(String key) {
    final strings = locale.languageCode == 'ne' ? _ne : _en;
    return strings[key] ?? _en[key] ?? key;
  }
}

const Map<String, String> _en = {
  'profile': 'Your profile',
  'farmer': 'Farmer',
  'business': 'Business',
  'farm': 'Farm',
  'district': 'District',
  'businessType': 'Business type',
  'viewProfile': 'View profile',
  'editProfile': 'Edit profile',
  'editFarmerProfile': 'Edit farmer profile',
  'editBusinessProfile': 'Edit business profile',
  'fullName': 'Full name',
  'email': 'Email',
  'phone': 'Phone',
  'address': 'Address',
  'farmName': 'Farm name',
  'productsProduced': 'Products produced',
  'productCategories': 'Product categories',
  'farmerDescription': 'About your farm',
  'companyName': 'Business name',
  'companyAddress': 'Business address',
  'contactNumber': 'Contact number',
  'productsInterested': 'Products of interest',
  'businessDescription': 'About your business',
};

const Map<String, String> _ne = {
  'profile': 'तपाईंको प्रोफाइल',
  'farmer': 'किसान',
  'business': 'व्यवसाय',
  'farm': 'फार्म',
  'district': 'जिल्ला',
  'businessType': 'व्यवसायको प्रकार',
  'viewProfile': 'प्रोफाइल हेर्नुहोस्',
  'editProfile': 'प्रोफाइल सम्पादन गर्नुहोस्',
  'editFarmerProfile': 'किसान प्रोफाइल सम्पादन गर्नुहोस्',
  'editBusinessProfile': 'व्यवसाय प्रोफाइल सम्पादन गर्नुहोस्',
  'fullName': 'पूरा नाम',
  'email': 'इमेल',
  'phone': 'फोन',
  'address': 'ठेगाना',
  'farmName': 'फार्मको नाम',
  'productsProduced': 'उत्पादित वस्तुहरू',
  'productCategories': 'उत्पादनका प्रकार',
  'farmerDescription': 'तपाईंको फार्मबारे',
  'companyName': 'व्यवसायको नाम',
  'companyAddress': 'व्यवसायको ठेगाना',
  'contactNumber': 'सम्पर्क नम्बर',
  'productsInterested': 'रुचि भएका उत्पादनहरू',
  'businessDescription': 'तपाईंको व्यवसायबारे',
};
