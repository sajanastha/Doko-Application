import 'package:flutter/material.dart';

class ReportLocalizations {
  final Locale locale;

  const ReportLocalizations(this.locale);

  static ReportLocalizations of(BuildContext context) =>
      ReportLocalizations(Localizations.localeOf(context));

  String t(String key) {
    final map = locale.languageCode == 'ne' ? _ne : _en;
    return map[key] ?? _en[key] ?? key;
  }

  String reporting(String name) => t('reporting').replaceAll('{name}', name);
}

const Map<String, String> _en = {
  'chatOptions': 'Chat options',
  'reportUser': 'Report user',
  'reportUnavailable': 'This profile cannot be reported right now.',
  'reporting': 'Reporting {name}',
  'privacy': 'Your report and selected evidence will be sent privately to DOKO admins for review. Chat messages are not attached.',
  'reason': 'Reason for report',
  'scam': 'Scam or fraud',
  'fake': 'Fake profile',
  'payment': 'Payment issues',
  'harassment': 'Harassment',
  'other': 'Other',
  'explanation': 'Explanation',
  'explanationHint': 'Describe what happened (at least 10 characters).',
  'explanationValidation': 'Please enter 10–2000 characters.',
  'evidence': 'Evidence photos',
  'evidenceHint': 'Optional. Select 1–5 JPG, PNG, or WebP images (maximum 10 MB each).',
  'addPhoto': 'Add photos',
  'removePhoto': 'Remove photo',
  'invalidPhotoType': 'Only JPG, JPEG, PNG, or WebP photos are allowed.',
  'photoTooLarge': 'Each evidence photo must be 10 MB or smaller.',
  'photoPickerError': 'Could not choose photos. Please try again.',
  'submit': 'Submit report',
  'submitted': 'Report submitted',
  'submittedDescription': 'Thank you. DOKO admins will review your report and selected evidence.',
  'submitError': 'Could not submit the report. Please try again.',
};

const Map<String, String> _ne = {
  'chatOptions': 'च्याट विकल्पहरू',
  'reportUser': 'प्रयोगकर्ता रिपोर्ट गर्नुहोस्',
  'reportUnavailable': 'यो प्रोफाइल अहिले रिपोर्ट गर्न सकिँदैन।',
  'reporting': '{name} लाई रिपोर्ट गर्दै',
  'privacy': 'तपाईंको रिपोर्ट र छानिएका प्रमाणहरू DOKO प्रशासकलाई निजी रूपमा समीक्षा गर्न पठाइनेछ। च्याट सन्देशहरू संलग्न गरिँदैनन्।',
  'reason': 'रिपोर्टको कारण',
  'scam': 'ठगी वा धोखाधडी',
  'fake': 'नक्कली प्रोफाइल',
  'payment': 'भुक्तानी समस्या',
  'harassment': 'दुव्र्यवहार',
  'other': 'अन्य',
  'explanation': 'विवरण',
  'explanationHint': 'के भयो वर्णन गर्नुहोस् (कम्तीमा १० अक्षर)।',
  'explanationValidation': 'कृपया १०–२००० अक्षर लेख्नुहोस्।',
  'evidence': 'प्रमाणका फोटोहरू',
  'evidenceHint': 'वैकल्पिक। १–५ JPG, PNG वा WebP तस्बिर छान्नुहोस् (प्रत्येक अधिकतम १० MB)।',
  'addPhoto': 'फोटो थप्नुहोस्',
  'removePhoto': 'फोटो हटाउनुहोस्',
  'invalidPhotoType': 'JPG, JPEG, PNG वा WebP तस्बिर मात्र मान्य छन्।',
  'photoTooLarge': 'प्रत्येक प्रमाण फोटो १० MB वा कम हुनुपर्छ।',
  'photoPickerError': 'फोटो छान्न सकिएन। कृपया पुनः प्रयास गर्नुहोस्।',
  'submit': 'रिपोर्ट पठाउनुहोस्',
  'submitted': 'रिपोर्ट पठाइयो',
  'submittedDescription': 'धन्यवाद। DOKO प्रशासकले तपाईंको रिपोर्ट र छानिएका प्रमाणहरू समीक्षा गर्नुहुनेछ।',
  'submitError': 'रिपोर्ट पठाउन सकिएन। कृपया पुनः प्रयास गर्नुहोस्।',
};
