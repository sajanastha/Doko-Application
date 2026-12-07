import 'package:flutter/material.dart';
import '../../../core/services/api_service.dart';
import '../models/produce_model.dart';

/// Products for browsing (everyone) and the farmer's own listings.
class ProductsController extends ChangeNotifier {
  final ApiService _api = ApiService.instance;

  // --- Browse list (active products from all farmers) ---
  List<ProduceModel> products = [];
  bool isLoading = false;
  String? error;
  String search = '';
  String? category;

  // --- Farmer's own listings ---
  List<ProduceModel> myProducts = [];
  bool isLoadingMine = false;
  String? errorMine;

  Future<void> loadProducts({String? search, String? category, bool keepFilters = false}) async {
    if (!keepFilters) {
      this.search = search ?? '';
      this.category = category;
    }
    isLoading = true;
    error = null;
    notifyListeners();
    try {
      final rows = await _api.listProducts(search: this.search, category: this.category);
      products = rows.map(ProduceModel.fromJson).toList();
    } on ApiException catch (e) {
      error = e.message;
    } catch (_) {
      error = 'Could not load produce.';
    }
    isLoading = false;
    notifyListeners();
  }

  Future<void> loadMyProducts() async {
    isLoadingMine = true;
    errorMine = null;
    notifyListeners();
    try {
      final rows = await _api.myProducts();
      myProducts = rows.map(ProduceModel.fromJson).toList();
    } on ApiException catch (e) {
      errorMine = e.message;
    } catch (_) {
      errorMine = 'Could not load your produce.';
    }
    isLoadingMine = false;
    notifyListeners();
  }

  /// Returns null on success, or an error message.
  Future<String?> saveProduct({String? id, required Map<String, dynamic> body}) async {
    try {
      if (id == null) {
        await _api.createProduct(body);
      } else {
        await _api.updateProduct(id, body);
      }
      await loadMyProducts();
      return null;
    } on ApiException catch (e) {
      return e.message;
    } catch (_) {
      return 'Something went wrong. Please try again.';
    }
  }

  /// Returns null on success, or an error message.
  Future<String?> deleteProduct(String id) async {
    try {
      await _api.deleteProduct(id);
      await loadMyProducts();
      return null;
    } on ApiException catch (e) {
      return e.message;
    } catch (_) {
      return 'Something went wrong. Please try again.';
    }
  }

  /// Fetches one product with the farmer's contact details (detail endpoint).
  Future<Map<String, dynamic>?> loadFarmerInfo(String productId) async {
    try {
      final json = await _api.getProduct(productId);
      return Map<String, dynamic>.from(json['farmer_info'] as Map);
    } catch (_) {
      return null;
    }
  }

  void reset() {
    products = [];
    myProducts = [];
    error = null;
    errorMine = null;
    search = '';
    category = null;
    notifyListeners();
  }
}