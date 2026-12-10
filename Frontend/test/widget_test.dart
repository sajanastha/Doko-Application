import 'package:flutter/material.dart';
import 'package:flutter_secure_storage_platform_interface/flutter_secure_storage_platform_interface.dart';
import 'package:flutter_secure_storage/test/test_flutter_secure_storage_platform.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:provider/provider.dart';

import 'package:assignment2_doko/app.dart';
import 'package:assignment2_doko/core/localization/language_provider.dart';
import 'package:assignment2_doko/features/chat/models/chat_message_model.dart';
import 'package:assignment2_doko/features/chat/models/conversation_model.dart';
import 'package:assignment2_doko/features/marketplace/models/order_model.dart';
import 'package:assignment2_doko/features/marketplace/models/produce_model.dart';
import 'package:assignment2_doko/features/auth/screens/role_selection_screen.dart';
import 'package:assignment2_doko/features/auth/controllers/auth_controller.dart';
import 'package:assignment2_doko/features/auth/screens/login_screen.dart';
import 'package:assignment2_doko/features/auth/screens/forgot_password_screen.dart';
import 'package:assignment2_doko/features/auth/screens/reset_password_screen.dart';
import 'package:assignment2_doko/features/chat/screens/report_localizations.dart';
import 'package:assignment2_doko/features/chat/screens/chat_screen.dart';
import 'package:assignment2_doko/features/chat/screens/report_user_screen.dart';
import 'package:assignment2_doko/core/localization/dashboard_profile_localizations.dart';
import 'package:assignment2_doko/core/widgets/animated_bottom_nav.dart';
import 'package:assignment2_doko/core/widgets/custom_button.dart';
import 'package:assignment2_doko/core/widgets/dashboard_profile_card.dart';
import 'package:assignment2_doko/core/widgets/language_toggle.dart';
import 'package:assignment2_doko/core/widgets/payment_arrangement_notice.dart';
import 'package:assignment2_doko/core/widgets/profile_header_images.dart';
import 'package:assignment2_doko/features/farmer_dashboard/widgets/farm_profile_view.dart';
import 'package:assignment2_doko/features/marketplace/controllers/orders_controller.dart';
import 'package:assignment2_doko/features/marketplace/widgets/business_profile_view.dart';
import 'package:assignment2_doko/features/notifications/controllers/notification_controller.dart';
import 'package:assignment2_doko/features/notifications/widgets/notification_bell.dart';
import 'package:assignment2_doko/l10n/app_localizations.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStoragePlatform.instance = TestFlutterSecureStoragePlatform(
      {},
    );
  });

  test('LanguageProvider persists the selected language', () async {
    final provider = await LanguageProvider.load();
    await provider.setLanguage('ne');
    provider.dispose();

    final restored = await LanguageProvider.load();
    expect(restored.languageCode, 'ne');
    restored.dispose();
  });

  test('known profile and order errors use Nepali copy', () {
    const localizations = AppLocalizations(Locale('ne'));

    expect(
      localizations.errorMessage('Could not update this image.'),
      'तस्बिर अद्यावधिक गर्न सकिएन। कृपया पुनः प्रयास गर्नुहोस्।',
    );
    expect(
      localizations.errorMessage('Could not load your profile.'),
      'तपाईंको प्रोफाइल लोड गर्न सकिएन।',
    );
    expect(
      localizations.errorMessage('Could not load this order.'),
      'यो अर्डर लोड गर्न सकिएन।',
    );
  });

  testWidgets('language toggle changes the app locale and persists it', (
    tester,
  ) async {
    final language = await LanguageProvider.load();
    await tester.pumpWidget(
      ChangeNotifierProvider<LanguageProvider>.value(
        value: language,
        child: Consumer<LanguageProvider>(
          builder: (context, provider, _) => MaterialApp(
            locale: provider.locale,
            supportedLocales: LanguageProvider.supportedLocales,
            localizationsDelegates: const [
              AppLocalizations.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            home: Scaffold(
              body: Column(
                children: [
                  const LanguageToggle(),
                  Builder(
                    builder: (context) => Text(context.l10n.t('goodMorning')),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Good morning'), findsOneWidget);
    await tester.tap(find.text('नेपाली'));
    await tester.pumpAndSettle();

    expect(find.text('शुभ बिहानी'), findsOneWidget);
    expect(
      (await SharedPreferences.getInstance()).getString('app_language_code'),
      'ne',
    );
    language.dispose();
  });

  testWidgets('shows the welcome screen when there is no saved session', (
    tester,
  ) async {
    final languageProvider = await LanguageProvider.load();
    await tester.pumpWidget(DokoApp(languageProvider: languageProvider));

    // Session restore runs after the first frame; the in-memory secure
    // storage is empty, so the app should fall back to the welcome screen.
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 50));
      if (find.text('Log in').evaluate().isNotEmpty) break;
    }

    expect(find.text('Doko'), findsWidgets);
    expect(find.text('Log in'), findsOneWidget);
    expect(find.text('Register'), findsOneWidget);

    await tester.tap(find.text('नेपाली'));
    await tester.pumpAndSettle();
    expect(find.text('लग इन'), findsOneWidget);
    expect(find.text('दर्ता गर्नुहोस्'), findsOneWidget);
    expect(
      (await SharedPreferences.getInstance()).getString('app_language_code'),
      'ne',
    );

    await tester.tap(find.text('लग इन'));
    await tester.pumpAndSettle();
    expect(find.text('फेरि स्वागत छ।'), findsOneWidget);
    expect(find.text('प्रयोगकर्ता नाम/इमेल'), findsOneWidget);
  });

  testWidgets('requires an explicit farmer or business selection', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        localizationsDelegates: [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        home: RoleSelectionScreen(),
      ),
    );

    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.radio_button_checked), findsNothing);
    expect(
      tester.widget<CustomButton>(find.byType(CustomButton)).onPressed,
      isNull,
    );

    await tester.tap(find.text("I'm a farmer"));
    await tester.pump();

    expect(find.byIcon(Icons.radio_button_checked), findsOneWidget);
    expect(
      tester.widget<CustomButton>(find.byType(CustomButton)).onPressed,
      isNotNull,
    );
  });

  test('OrderModel reads buyer and farmer profile ids', () {
    final order = OrderModel.fromJson({
      'id': 7,
      'product': 3,
      'product_name': 'Tomato',
      'buyer': 12,
      'buyer_username': 'shop@example.com',
      'farmer': 9,
      'farmer_username': 'farmer@example.com',
      'quantity': '2.00',
      'unit': 'kg',
      'unit_price': '60.00',
      'total_price': '120.00',
      'status': 'pending',
      'note': 'Deliver in the morning',
      'created_at': '2026-01-01T08:00:00Z',
    });

    expect(order.id, '7');
    expect(order.buyerProfileId, 12);
    expect(order.farmerProfileId, 9);
    expect(order.isPending, isTrue);
    expect(order.priceLabel, 'Rs 120');
  });

  test('ProduceModel supports custom units and uploaded image URLs', () {
    final produce = ProduceModel.fromJson({
      'id': 5,
      'farmer': 3,
      'farmer_username': 'farmer@example.com',
      'name': 'Tomato',
      'category': 'other',
      'other_category': 'Tomato',
      'available_quantity': '50.00',
      'unit': 'crates',
      'price_per_unit': '60.00',
      'location': 'Pokhara',
      'image': 'http://127.0.0.1:8000/media/products/2026/07/tomato.png',
    });

    expect(produce.unit, 'crates');
    expect(produce.priceLabel, 'Rs 60/crates');
    expect(produce.quantityLabel, '50 crates');
    expect(produce.stockLabel, '50 crates left');
    expect(
      produce.imageUrl,
      'http://127.0.0.1:8000/media/products/2026/07/tomato.png',
    );
  });

  test('ConversationModel picks the other participant and unread count', () {
    final conversation = ConversationModel.fromJson({
      'id': 4,
      'other_participant': {
        'id': 9,
        'username': 'farmer@example.com',
        'role': 'farmer',
        'display_name': 'Asha Gurung',
        'profile_image': 'https://example.test/asha.jpg',
      },
      'product_name': 'Tomato',
      'order': 7,
      'updated_at': '2026-01-01T09:00:00Z',
      'unread_count': 2,
      'last_message': {
        'id': 33,
        'conversation': 4,
        'sender_id': 9,
        'sender': {'id': 9, 'role': 'farmer', 'display_name': 'Asha Gurung'},
        'content': 'I can deliver tomorrow.',
        'sent_at': '2026-01-01T09:00:00Z',
        'is_read': false,
      },
    }, currentProfileId: 12);

    expect(conversation.otherParticipantId, 9);
    expect(conversation.otherParticipantName, 'Asha Gurung');
    expect(conversation.otherParticipantImage, 'https://example.test/asha.jpg');
    expect(conversation.contextLabel, 'Tomato');
    expect(conversation.unreadCount, 2);
    expect(conversation.lastMessagePreview, 'I can deliver tomorrow.');
    expect(conversation.lastMessage?.isMine(12), isFalse);
  });

  test('ChatMessageModel marks the current profile messages as mine', () {
    final message = ChatMessageModel.fromJson({
      'id': 44,
      'conversation': 4,
      'sender_id': 12,
      'sender': {
        'id': 12,
        'role': 'business',
        'display_name': 'Himalaya Store',
      },
      'content': 'Is 50 kg available?',
      'sent_at': '2026-01-01T10:15:00Z',
      'is_read': true,
    });

    expect(message.isMine(12), isTrue);
    expect(message.isMine(9), isFalse);
    expect(message.isRead, isTrue);
    expect(message.content, 'Is 50 kg available?');
  });

  test('report form strings support English and Nepali', () {
    const english = ReportLocalizations(Locale('en'));
    const nepali = ReportLocalizations(Locale('ne'));

    expect(english.t('reportUser'), 'Report user');
    expect(english.t('viewProfile'), 'View profile');
    expect(english.t('payment'), 'Payment issues');
    expect(nepali.t('reportUser'), 'प्रयोगकर्ता रिपोर्ट गर्नुहोस्');
    expect(nepali.t('viewProfile'), 'प्रोफाइल हेर्नुहोस्');
    expect(nepali.t('payment'), 'भुक्तानी समस्या');
  });

  test(
    'payment arrangement copy is localized and discourages app payments',
    () {
      const english = AppLocalizations(Locale('en'));
      const nepali = AppLocalizations(Locale('ne'));

      expect(english.t('cashAfterDelivery'), 'Cash after delivery.');
      expect(english.t('onlinePaymentThroughChat'), contains('Doko chat only'));
      expect(nepali.t('cashAfterDelivery'), 'डेलिभरीपछि नगद भुक्तानी।');
      expect(nepali.t('onlinePaymentThroughChat'), contains('च्याटबाट मात्र'));
    },
  );

  testWidgets('payment notice offers chat for online arrangements', (
    tester,
  ) async {
    var arrangedInChat = false;
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: const [AppLocalizations.delegate],
        supportedLocales: LanguageProvider.supportedLocales,
        home: Scaffold(
          body: PaymentArrangementNotice(
            onArrangeOnlinePayment: () => arrangedInChat = true,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Cash after delivery.'), findsOneWidget);
    expect(find.textContaining('Doko chat only'), findsOneWidget);
    await tester.tap(find.text('Arrange online payment in chat'));
    expect(arrangedInChat, isTrue);
  });

  testWidgets('a report cannot be submitted without evidence photos', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: ReportUserScreen(reportedUserId: 7, reportedUserName: 'Asha'),
      ),
    );
    await tester.enterText(
      find.byType(TextFormField),
      'This profile is sending false product offers.',
    );
    await tester.tap(find.text('Submit report'));
    await tester.pump();

    expect(
      find.text('Add at least one evidence photo to submit this report.'),
      findsOneWidget,
    );
  });

  testWidgets('notification bell displays its unread count and opens', (
    tester,
  ) async {
    final notifications = NotificationController()..unreadCount = 4;
    var opened = false;

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<NotificationController>.value(
            value: notifications,
          ),
        ],
        child: MaterialApp(
          localizationsDelegates: const [AppLocalizations.delegate],
          supportedLocales: LanguageProvider.supportedLocales,
          home: Scaffold(body: NotificationBell(onTap: () => opened = true)),
        ),
      ),
    );

    await tester.pumpAndSettle();
    expect(find.text('4'), findsOneWidget);
    await tester.tap(find.byType(NotificationBell));
    expect(opened, isTrue);
    notifications.dispose();
  });

  testWidgets('bottom navigation displays message unread badge', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          bottomNavigationBar: AnimatedBottomNav(
            currentIndex: 0,
            onTap: (_) {},
            items: const [
              BottomNavItem.simple(icon: Icons.home, label: 'Home'),
              BottomNavItem.simple(
                icon: Icons.forum,
                label: 'Messages',
                badgeCount: 6,
              ),
            ],
          ),
        ),
      ),
    );

    expect(find.text('6'), findsOneWidget);
  });

  testWidgets('chat options stay visible and preserve actions in both themes', (
    tester,
  ) async {
    final conversation = ConversationModel.fromJson({
      'id': 4,
      'other_participant': {
        'id': 9,
        'username': 'farmer@example.com',
        'role': 'farmer',
        'display_name': 'Asha Gurung',
      },
      'product_name': 'Tomato',
    });
    final auth = AuthController();

    for (final theme in [ThemeData.light(), ThemeData.dark()]) {
      await tester.pumpWidget(
        ChangeNotifierProvider<AuthController>.value(
          value: auth,
          child: MaterialApp(
            theme: theme,
            localizationsDelegates: const [
              AppLocalizations.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            home: ChatScreen(conversation: conversation),
          ),
        ),
      );
      await tester.pump();

      expect(find.byIcon(Icons.arrow_back_rounded), findsOneWidget);
      expect(find.byTooltip('Chat options'), findsOneWidget);
      final menuFinder = find.byType(PopupMenuButton<String>);
      final menu = tester.widget<PopupMenuButton<String>>(menuFinder);
      expect(tester.getSize(menuFinder).width, greaterThanOrEqualTo(48));
      final entries = menu.itemBuilder(tester.element(menuFinder));
      expect(
        entries.whereType<PopupMenuItem<String>>().map((item) => item.value),
        containsAll(['profile', 'report']),
      );
    }

    await tester.tap(find.byTooltip('Chat options'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump();
    expect(find.text('View profile'), findsOneWidget);
    await tester.tap(find.text('View profile'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Profile'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    auth.dispose();
  });

  testWidgets('forgot password link opens localized request form', (
    tester,
  ) async {
    final auth = AuthController();
    await tester.pumpWidget(
      ChangeNotifierProvider<AuthController>.value(
        value: auth,
        child: const MaterialApp(
          locale: Locale('ne'),
          supportedLocales: [Locale('en'), Locale('ne')],
          localizationsDelegates: [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          home: LoginScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final link = find.byType(TextButton);
    await tester.ensureVisible(link);
    await tester.tap(link);
    await tester.pumpAndSettle();

    expect(find.text('इमेल ठेगाना'), findsOneWidget);
    expect(find.text('नयाँ पासवर्डमा जानुहोस्'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
    auth.dispose();
  });

  testWidgets('password reset request opens new-password form directly', (
    tester,
  ) async {
    String? requestedEmail;
    await tester.pumpWidget(
      MaterialApp(
        home: ForgotPasswordScreen(
          onResetComplete: () {},
          passwordResetRequester: (email) async {
            requestedEmail = email;
          },
        ),
      ),
    );

    await tester.enterText(find.byType(TextFormField), '  user@example.com  ');
    await tester.tap(find.text('Continue to new password'));
    await tester.pumpAndSettle();

    expect(requestedEmail, 'user@example.com');
    expect(find.text('New password'), findsOneWidget);
    expect(find.text('One-time reset code'), findsOneWidget);
    expect(find.text('New Password'), findsOneWidget);
    expect(find.text('Confirm Password'), findsOneWidget);
    expect(find.text('Continue to new password'), findsNothing);
  });

  testWidgets('dashboard profile card shows own role data and both actions', (
    tester,
  ) async {
    var viewed = 0;
    var edited = 0;
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('ne'),
        supportedLocales: const [Locale('en'), Locale('ne')],
        localizationsDelegates: [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        home: Scaffold(
          body: DashboardProfileCard(
            profile: const {
              'full_name': 'Asha Farmer',
              'farm_name': 'Green Valley',
              'district': 'Central',
            },
            fallbackName: 'Asha',
            isFarmer: true,
            onViewProfile: () => viewed++,
            onEditProfile: () => edited++,
          ),
        ),
      ),
    );

    expect(find.text('Asha Farmer'), findsOneWidget);
    expect(find.text('Green Valley · Central'), findsOneWidget);
    expect(
      find.text(
        DashboardProfileLocalizations(const Locale('ne')).t('viewProfile'),
      ),
      findsOneWidget,
    );
    await tester.tap(find.text('प्रोफाइल हेर्नुहोस्'));
    await tester.tap(find.text('प्रोफाइल सम्पादन गर्नुहोस्'));
    expect(viewed, 1);
    expect(edited, 1);

    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('ne'),
        supportedLocales: const [Locale('en'), Locale('ne')],
        localizationsDelegates: [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        home: Scaffold(
          body: DashboardProfileCard(
            profile: const {
              'full_name': 'Ravi Buyer',
              'company_name': 'Market House',
              'business_type': 'Retail',
            },
            fallbackName: 'Ravi',
            isFarmer: false,
            onViewProfile: () {},
            onEditProfile: () {},
          ),
        ),
      ),
    );
    expect(find.text('Ravi Buyer'), findsOneWidget);
    expect(find.text('Market House · Retail'), findsOneWidget);
    expect(find.text('व्यवसाय'), findsOneWidget);
  });

  testWidgets('farmer and business profiles use their own uploaded images', (
    tester,
  ) async {
    final auth = AuthController();
    final orders = OrdersController();
    auth
      ..role = 'farmer'
      ..profile = {
        'farmer_image': 'https://example.test/farmer.jpg',
        'cover_image': 'https://example.test/farm-cover.jpg',
      };

    Widget withProviders(Widget child) {
      return MultiProvider(
        providers: [
          ChangeNotifierProvider<AuthController>.value(value: auth),
          ChangeNotifierProvider<OrdersController>.value(value: orders),
        ],
        child: MaterialApp(
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          home: child,
        ),
      );
    }

    await tester.pumpWidget(withProviders(const FarmProfileView()));
    await tester.pumpAndSettle();
    var header = tester.widget<ProfileHeaderImages>(
      find.byType(ProfileHeaderImages),
    );
    expect(header.profileImageUrl, 'https://example.test/farmer.jpg');
    expect(header.coverImageUrl, 'https://example.test/farm-cover.jpg');

    auth
      ..role = 'business'
      ..profile = {
        'business_image': 'https://example.test/business.jpg',
        'cover_image': 'https://example.test/shop-cover.jpg',
      };
    await tester.pumpWidget(withProviders(const BusinessProfileView()));
    await tester.pumpAndSettle();
    header = tester.widget<ProfileHeaderImages>(
      find.byType(ProfileHeaderImages),
    );
    expect(header.profileImageUrl, 'https://example.test/business.jpg');
    expect(header.coverImageUrl, 'https://example.test/shop-cover.jpg');

    await tester.pumpWidget(const SizedBox.shrink());
    auth.dispose();
    orders.dispose();
  });

  testWidgets('reset password form validates mismatched passwords in Nepali', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('ne'),
        supportedLocales: const [Locale('en'), Locale('ne')],
        localizationsDelegates: [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        home: ResetPasswordScreen(
          email: 'reset@example.com',
          onResetComplete: () {},
        ),
      ),
    );

    await tester.enterText(find.byType(TextFormField).at(0), 'x' * 43);
    await tester.enterText(find.byType(TextFormField).at(1), 'NewStrong456!');
    await tester.enterText(find.byType(TextFormField).at(2), 'Different456!');
    await tester.tap(
      find.widgetWithText(ElevatedButton, 'पासवर्ड रिसेट गर्नुहोस्'),
    );
    await tester.pump();

    expect(find.text('पासवर्डहरू मेल खाएनन्।'), findsOneWidget);
  });

  testWidgets('successful password reset automatically returns to login', (
    tester,
  ) async {
    var redirectedToLogin = false;
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('en'),
        supportedLocales: const [Locale('en'), Locale('ne')],
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        home: ResetPasswordScreen(
          email: 'reset@example.com',
          onResetComplete: () => redirectedToLogin = true,
          passwordResetConfirmer: ({
            required token,
            required newPassword,
          }) async {},
        ),
      ),
    );

    await tester.enterText(find.byType(TextFormField).at(0), 'x' * 43);
    await tester.enterText(find.byType(TextFormField).at(1), 'NewStrong456!');
    await tester.enterText(find.byType(TextFormField).at(2), 'NewStrong456!');
    await tester.tap(find.text('Reset password'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 900));

    expect(
      find.text('Your password has been changed. You can now log in.'),
      findsOneWidget,
    );
    expect(redirectedToLogin, isTrue);
  });
}
