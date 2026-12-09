import 'package:flutter/material.dart';
import 'package:flutter_secure_storage_platform_interface/flutter_secure_storage_platform_interface.dart';
import 'package:flutter_secure_storage/test/test_flutter_secure_storage_platform.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:assignment2_doko/app.dart';
import 'package:assignment2_doko/features/chat/models/chat_message_model.dart';
import 'package:assignment2_doko/features/chat/models/conversation_model.dart';
import 'package:assignment2_doko/features/marketplace/models/order_model.dart';
import 'package:assignment2_doko/features/marketplace/models/produce_model.dart';
import 'package:assignment2_doko/features/auth/screens/role_selection_screen.dart';
import 'package:assignment2_doko/features/auth/controllers/auth_controller.dart';
import 'package:assignment2_doko/features/auth/screens/login_screen.dart';
import 'package:assignment2_doko/features/auth/screens/password_reset_localizations.dart';
import 'package:assignment2_doko/features/auth/screens/reset_password_screen.dart';
import 'package:assignment2_doko/features/chat/screens/report_localizations.dart';
import 'package:assignment2_doko/features/chat/screens/chat_screen.dart';
import 'package:assignment2_doko/core/localization/dashboard_profile_localizations.dart';
import 'package:assignment2_doko/core/widgets/dashboard_profile_card.dart';

void main() {
  setUp(() {
    FlutterSecureStoragePlatform.instance = TestFlutterSecureStoragePlatform(
      {},
    );
  });

  testWidgets('shows the welcome screen when there is no saved session', (
    tester,
  ) async {
    await tester.pumpWidget(const DokoApp());

    // Session restore runs after the first frame; the in-memory secure
    // storage is empty, so the app should fall back to the welcome screen.
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 50));
      if (find.text('Log in').evaluate().isNotEmpty) break;
    }

    expect(find.text('Doko'), findsWidgets);
    expect(find.text('Log in'), findsOneWidget);
    expect(find.text('Register'), findsOneWidget);
  });

  testWidgets('requires an explicit farmer or business selection', (
    tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: RoleSelectionScreen()));

    expect(find.byIcon(Icons.radio_button_checked), findsNothing);
    expect(
      tester.widget<ElevatedButton>(find.byType(ElevatedButton)).onPressed,
      isNull,
    );

    await tester.tap(find.text('Farmer'));
    await tester.pump();

    expect(find.byIcon(Icons.radio_button_checked), findsOneWidget);
    expect(
      tester.widget<ElevatedButton>(find.byType(ElevatedButton)).onPressed,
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
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          home: LoginScreen(),
        ),
      ),
    );
    final link = find.text(
      PasswordResetLocalizations(const Locale('ne')).t('forgotTitle'),
    );
    await tester.ensureVisible(link);
    await tester.tap(link);
    await tester.pumpAndSettle();

    expect(find.text('इमेल ठेगाना'), findsOneWidget);
    expect(find.text('रिसेट निर्देशन पठाउनुहोस्'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
    auth.dispose();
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
        home: ResetPasswordScreen(onResetComplete: () {}),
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
}
