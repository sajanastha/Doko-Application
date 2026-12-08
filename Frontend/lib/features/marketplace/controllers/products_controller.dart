import 'package:flutter/material.dart';

import '../../../core/services/api_service.dart';
import '../models/produce_model.dart';

/// Products for browsing (everyone) and the farmer's own listings.
class ProductsController extends ChangeNotifier {
  final ApiService _api = ApiService.instance;

  // --- Browse list (active products from all farmers) ---
  List<ProduceModel> products = [];
  bool isLoading = false;
  bool hasLoadedProducts = false;
  String? error;
  String search = '';
  String? category;

  // --- Farmer's own listings ---
  List<ProduceModel> myProducts = [];
  bool isLoadingMine = false;
  bool hasLoadedMine = false;
  String? errorMine;

  Future<void> loadProducts({
    String? search,
    String? category,
    bool keepFilters = false,
  }) async {
    if (isLoading) return;
    if (!keepFilters) {
      this.search = search ?? '';
      this.category = category;
    }
    isLoading = true;
    error = null;
    notifyListeners();
    try {
      final rows = await _api.listProducts(
        search: this.search,
        category: this.category,
      );
      products = rows.map(ProduceModel.fromJson).toList();
      hasLoadedProducts = true;
    } on ApiException catch (e) {
      error = e.message;
    } catch (_) {
      error = 'Could not load produce.';
    }
    isLoading = false;
    notifyListeners();
  }

  Future<void> loadMyProducts() async {
    if (isLoadingMine) return;
    isLoadingMine = true;
    errorMine = null;
    notifyListeners();
    try {
      final rows = await _api.myProducts();
      myProducts = rows.map(ProduceModel.fromJson).toList();
      hasLoadedMine = true;
    } on ApiException catch (e) {
      errorMine = e.message;
    } catch (_) {
      errorMine = 'Could not load your produce.';
    }
    isLoadingMine = false;
    notifyListeners();
  }

  /// Returns null on success, or an error message.
  Future<String?> saveProduct({
    String? id,
    required Map<String, dynamic> body,
    List<int>? imageBytes,
    String? imageFilename,
  }) async {
    try {
      if (id == null) {
        await _api.createProduct(
          body,
          imageBytes: imageBytes,
          imageFilename: imageFilename,
        );
      } else {
        await _api.updateProduct(
          id,
          body,
          imageBytes: imageBytes,
          imageFilename: imageFilename,
        );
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
      myProducts.removeWhere((product) => product.id == id);
      notifyListeners();
      await loadMyProducts();
      return null;
    } on ApiException catch (e) {
      return e.message;
    } catch (_) {
      return 'Something went wrong. Please try again.';
    }
  }

  /// Shows or hides one of the farmer's listings without opening the editor.
  /// Returns null on success, or an error message.
  Future<String?> setProductActive(ProduceModel product, bool active) async {
    try {
      await _api.updateProduct(product.id, {'is_active': active});
      await loadMyProducts();
      return null;
    } on ApiException catch (e) {
      return e.message;
    } catch (_) {
      return 'Could not update this listing.';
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
    hasLoadedProducts = false;
    hasLoadedMine = false;
    search = '';
    category = null;
    notifyListeners();
  }
}
