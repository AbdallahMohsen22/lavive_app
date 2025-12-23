import 'package:flutter/material.dart';

class QuantityProvider extends ChangeNotifier {
  final Map<String, int> _quantities = {};

  int getQuantity(String productId) {
    return _quantities[productId] ?? 1;
  }

  void increaseQuantity(String productId) {
    _quantities[productId] = getQuantity(productId) + 1;
    notifyListeners();
  }

  void decreaseQuantity(String productId) {
    if (_quantities[productId]! > 1) {
      _quantities[productId] = getQuantity(productId) - 1;
      notifyListeners();
    }
  }
}
