import 'package:flutter/material.dart';
import 'package:flutter_secure_storage_platform_interface/flutter_secure_storage_platform_interface.dart';
import 'package:flutter_secure_storage/test/test_flutter_secure_storage_platform.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:assignment2_doko/app.dart';
import 'package:assignment2_doko/features/chat/models/chat_message_model.dart';
import 'package:assignment2_doko/features/chat/models/conversation_model.dart';
import 'package:assignment2_doko/features/marketplace/models/order_model.dart';
import 'package:assignment2_doko/features/marketplace/models/produce_model.dart';
import 'package:assignment2_doko/features/auth/screens/role_selection_screen.dart';
import 'package:assignment2_doko/features/chat/screens/report_localizations.dart';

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
    expect(english.t('payment'), 'Payment issues');
    expect(nepali.t('reportUser'), 'प्रयोगकर्ता रिपोर्ट गर्नुहोस्');
    expect(nepali.t('payment'), 'भुक्तानी समस्या');
  });
}
