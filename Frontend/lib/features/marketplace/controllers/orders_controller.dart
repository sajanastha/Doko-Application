import 'package:flutter/material.dart';

import '../../../core/services/api_service.dart';
import '../models/order_model.dart';

/// Orders for both roles: a business sees the orders it placed, a farmer
/// sees the orders that came in for their products.
class OrdersController extends ChangeNotifier {
  final ApiService _api = ApiService.instance;

  List<OrderModel> myOrders = []; // business
  bool isLoadingMine = false;
  bool hasLoadedMine = false;
  String? errorMine;

  List<OrderModel> incoming = []; // farmer
  bool isLoadingIncoming = false;
  bool hasLoadedIncoming = false;
  String? errorIncoming;

  Future<void> loadMyOrders() async {
    if (isLoadingMine) return;
    isLoadingMine = true;
    errorMine = null;
    notifyListeners();
    try {
      final rows = await _api.myOrders();
      myOrders = rows.map(OrderModel.fromJson).toList();
      hasLoadedMine = true;
    } on ApiException catch (e) {
      errorMine = e.message;
    } catch (_) {
      errorMine = 'Could not load your orders.';
    }
    isLoadingMine = false;
    notifyListeners();
  }

  Future<void> loadIncoming() async {
    if (isLoadingIncoming) return;
    isLoadingIncoming = true;
    errorIncoming = null;
    notifyListeners();
    try {
      final rows = await _api.incomingOrders();
      incoming = rows.map(OrderModel.fromJson).toList();
      hasLoadedIncoming = true;
    } on ApiException catch (e) {
      errorIncoming = e.message;
    } catch (_) {
      errorIncoming = 'Could not load incoming orders.';
    }
    isLoadingIncoming = false;
    notifyListeners();
  }

  /// Business: place an order. Returns null on success, or an error message.
  Future<String?> placeOrder({
    required String productId,
    required double quantity,
    String note = '',
  }) async {
    try {
      await _api.createOrder(
        productId: productId,
        quantity: quantity.toStringAsFixed(2),
        note: note,
      );
      await loadMyOrders();
      return null;
    } on ApiException catch (e) {
      return e.message;
    } catch (_) {
      return 'Something went wrong. Please try again.';
    }
  }

  /// accept / reject (farmer), cancel / complete (business).
  /// Returns null on success, or an error message.
  Future<String?> act(
    OrderModel order,
    String action, {
    required bool asFarmer,
  }) async {
    try {
      await _api.orderAction(order.id, action);
      if (asFarmer) {
        await loadIncoming();
      } else {
        await loadMyOrders();
      }
      return null;
    } on ApiException catch (e) {
      return e.message;
    } catch (_) {
      return 'Something went wrong. Please try again.';
    }
  }

  void reset() {
    myOrders = [];
    incoming = [];
    errorMine = null;
    errorIncoming = null;
    hasLoadedMine = false;
    hasLoadedIncoming = false;
    notifyListeners();
  }
}
