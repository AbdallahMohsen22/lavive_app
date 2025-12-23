import 'dart:developer';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hive/hive.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vegesea/cubits/cart_cubit/cart_cubit.dart';
import 'package:vegesea/layout/cart/success_view.dart';
import 'package:vegesea/layout/orders/orders_screen.dart';
import 'package:vegesea/layout/orders/payment_form_screen.dart';
import 'package:vegesea/layout/orders/shipping_address_screen.dart';
import 'package:vegesea/layout/orders/webview_screen.dart';
import 'package:vegesea/services/address_services.dart';
import 'package:vegesea/shared/shared/app_localization.dart';
import 'package:vegesea/shared/shared/components/components.dart';
import 'package:vegesea/shared/shared/constants.dart';
import 'dart:convert';
import '../../cubits/wallet_cubit/wallet_cubit.dart';
import '../../cubits/wallet_cubit/wallet_state.dart';
import '../../models/one_product_model.dart';
import '../../models/promo_code_model.dart';
import '../../services/promo_code_services.dart';
import '../../shared/shared/Network/end_points.dart';
import '../Auth/login.dart';
import '../Auth/register.dart';

class CartScreen extends StatefulWidget {
  const CartScreen({super.key});

  @override
  State<CartScreen> createState() => _CartScreenState();
}

class _CartScreenState extends State<CartScreen> {
  bool isDonateSelected = false;
  double vaccumPrice = 0.0;
  bool isVaccumSelected = false;

  final TextEditingController promoCodeController = TextEditingController();
  PromoCodeData? appliedPromoCode;
  bool isPromoCodeApplied = false;
  bool isValidatingPromoCode = false;
  final TextEditingController notesController = TextEditingController();

  Future<bool> createOrder(String addressId, String paymentType) async {
    print(
        'createOrder START – addressId: $addressId, paymentType: $paymentType');

    // احصل على الـ Cubits من الـ Global context (لازم تكون متاحة)
    final cartCubit = context.read<CartCubit>();
    final walletCubit = context.read<WalletCubit>();

    final cartState = cartCubit.state;
    if (cartState is! CartSuccess || cartState.products.isEmpty) {
      print('createOrder FAIL – cart empty');
      return false;
    }

    String? token =
        await SharedPreferences.getInstance().then((v) => v.getString('token'));
    final prefs = await SharedPreferences.getInstance();
    String notes = notesController.text;
    await prefs.setString('order_notes', notes);
    print('createOrder – notes saved: $notes');

    double originalPrice = double.tryParse(cartCubit.totalPrice) ?? 0.0;
    double walletBalance = 0.0;
    if (walletCubit.state is WalletSuccess) {
      walletBalance = (walletCubit.state as WalletSuccess).wallet.balance;
    }
    double walletDeduction = walletBalance > 0
        ? (walletBalance >= originalPrice ? originalPrice : walletBalance)
        : 0.0;

    var requestData = {
      'address_id': addressId,
      'payment_type': paymentType,
      'notes': notes,
      'wallet_deduction': walletDeduction.toStringAsFixed(2),
    };
    if (isPromoCodeApplied && appliedPromoCode != null) {
      requestData['promo_code'] = appliedPromoCode!.code;
    }

    final products = cartState.products;
    // for (int i = 0; i < products.length; i++) {
    //   requestData['products[$i][id]'] = products[i].data!.id.toString();
    //   requestData['products[$i][amount]'] =
    //       products[i].data!.quantity.toString();
    // }

    for (int i = 0; i < products.length; i++) {
      requestData['products[$i][id]'] = products[i].data!.id.toString();
      requestData['products[$i][amount]'] =
          products[i].data!.quantity.toString();
      requestData['products[$i][packaging]'] =
          products[i].data!.isPackaging?.toString() ??
              '0'; // Add packaging flag
    }

    try {
      print('createOrder – sending request...');
      final response = await http.post(
        Uri.parse('$BASE_URL/order'),
        body: requestData,
        headers: {
          "Accept": "application/json",
          'Authorization': 'Bearer $token'
        },
      );

      print('createOrder – response ${response.statusCode}');

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['status'] == true) {
          print('createOrder SUCCESS – clearing cart & wallet');
          cartCubit.clearCart();
          walletCubit.updateWalletBalance(walletBalance - walletDeduction);

          // لا تستخدم setState هنا – الـ widget ممكن يكون اتقفل
          promoCodeController.clear();
          notesController.clear();
          isPromoCodeApplied = false;
          appliedPromoCode = null;
          isDonateSelected = false;

          await prefs.remove('order_notes');

          return true;
        }
      }
    } catch (e, s) {
      print('createOrder EXCEPTION: $e\n$s');
    }

    print('createOrder FAIL');
    return false;
  }

  double _getFinalPriceDisplay() {
    double originalPrice =
        double.tryParse(context.read<CartCubit>().totalPrice) ?? 0.0;

    // Apply discount if promo code is applied
    if (isPromoCodeApplied && appliedPromoCode != null) {
      if (appliedPromoCode!.discountType == 'percentage') {
        final discountValue =
            double.tryParse(appliedPromoCode!.discountValue) ?? 0.0;
        originalPrice = originalPrice * (1 - (discountValue / 100));
      }
    }

    return originalPrice;
  }

  double _getWalletDeduction() {
    double finalPrice = _getFinalPriceDisplay();

    if (context.read<WalletCubit>().state is WalletSuccess) {
      double walletBalance =
          (context.read<WalletCubit>().state as WalletSuccess).wallet.balance;
      return walletBalance > 0
          ? (walletBalance >= finalPrice ? finalPrice : walletBalance)
          : 0.0;
    }
    return 0.0;
  }

  double _getAmountToPay() {
    return _getFinalPriceDisplay();
  }

  Future<void> _validatePromoCode() async {
    if (promoCodeController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          margin: EdgeInsets.only(
            bottom: MediaQuery.of(context).size.height * 0.03,
            left: 16,
            right: 16,
          ),
          content: Text(
            AppLocalizations.of(context).translate('enter promo code'),
          ),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    setState(() {
      isValidatingPromoCode = true;
    });

    try {
      final result = await validatePromoCode(promoCodeController.text.trim());

      if (result.status && result.data != null) {
        setState(() {
          appliedPromoCode = result.data;
          isPromoCodeApplied = true;
          isValidatingPromoCode = false;
        });

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              behavior: SnackBarBehavior.floating,
              margin: EdgeInsets.only(
                bottom: MediaQuery.of(context).size.height * 0.03,
                left: 16,
                right: 16,
              ),
              content: Text(
                AppLocalizations.of(context)
                    .translate('promo code applied successfully'),
              ),
              backgroundColor: Colors.green,
              duration: const Duration(seconds: 3),
            ),
          );
        }
      } else {
        setState(() {
          isValidatingPromoCode = false;
          isPromoCodeApplied = false;
          appliedPromoCode = null;
        });

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              behavior: SnackBarBehavior.floating,
              margin: EdgeInsets.only(
                bottom: MediaQuery.of(context).size.height * 0.03,
                left: 16,
                right: 16,
              ),
              content: Text(result.msg),
              backgroundColor: Colors.red,
              duration: const Duration(seconds: 3),
            ),
          );
        }
      }
    } catch (e) {
      setState(() {
        isValidatingPromoCode = false;
        isPromoCodeApplied = false;
        appliedPromoCode = null;
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            behavior: SnackBarBehavior.floating,
            margin: EdgeInsets.only(
              bottom: MediaQuery.of(context).size.height * 0.03,
              left: 16,
              right: 16,
            ),
            content: Text(AppLocalizations.of(context)
                .translate('error validating promo code')),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  double _calculateDiscountedPrice() {
    final totalPrice =
        double.tryParse(context.read<CartCubit>().totalPrice) ?? 0.0;

    if (isPromoCodeApplied && appliedPromoCode != null) {
      if (appliedPromoCode!.discountType == 'percentage') {
        final discountValue =
            double.tryParse(appliedPromoCode!.discountValue) ?? 0.0;
        final discountAmount = totalPrice * (discountValue / 100);
        return totalPrice - discountAmount;
      }
    }

    return totalPrice;
  }

  double _calculateDiscountAmount() {
    final totalPrice =
        double.tryParse(context.read<CartCubit>().totalPrice) ?? 0.0;

    if (isPromoCodeApplied && appliedPromoCode != null) {
      if (appliedPromoCode!.discountType == 'percentage') {
        final discountValue =
            double.tryParse(appliedPromoCode!.discountValue) ?? 0.0;
        return totalPrice * (discountValue / 100);
      }
    }

    return 0.0;
  }

  @override
  void dispose() {
    promoCodeController.dispose();
    notesController.dispose();
    super.dispose();
  }

  Future<void> storeOrderCreationTime(int orderId) async {
    final prefs = await SharedPreferences.getInstance();
    final now = DateTime.now().millisecondsSinceEpoch;
    prefs.setInt('order_creation_time_$orderId', now);
  }

  void _openPaymentLink(String link) {
    if (!context.mounted) return;
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => WebViewScreen(link: link),
      ),
    );
  }

  void _showPaymentTypeSelection(NavigatorState navigator, String addressId) {
    print('_showPaymentTypeSelection OPEN – addressId: $addressId');

    showDialog(
      context: navigator.context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return AlertDialog(
          title: Text(AppLocalizations.of(navigator.context)
              .translate('payment method')),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Card(
                child: ListTile(
                  title: Text(AppLocalizations.of(navigator.context)
                      .translate('cash on delivery')),
                  trailing: const Icon(Icons.arrow_forward_ios),
                  onTap: () async {
                    print('Cash on delivery TAP');
                    Navigator.of(dialogContext).pop(); // اقفل الـ Dialog
                    print('Dialog POPPED');

                    // نفذ الطلب
                    final success = await createOrder(addressId, 'cash');
                    print('createOrder returned: $success');

                    if (success) {
                      print('NAVIGATING TO SuccessView');
                      navigator.pushAndRemoveUntil(
                        MaterialPageRoute(builder: (_) => const SuccessView()),
                        (route) => false,
                      );

                      final prefs = await SharedPreferences.getInstance();
                      prefs.setInt('order_creation_time',
                          DateTime.now().millisecondsSinceEpoch);
                      print('order_creation_time saved');
                    } else {
                      print('Order FAILED');
                    }
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  void _showAddressSelectionBottomSheet(
      BuildContext context, bool isDonate) async {
    final addresses = await fetchAllAddresses();
    if (!mounted) return;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return DraggableScrollableSheet(
          initialChildSize: 0.6,
          minChildSize: 0.3,
          maxChildSize: 0.9,
          expand: false,
          builder: (context, scrollController) {
            return Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    AppLocalizations.of(context)
                        .translate('choose an address or payment method'),
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 16),
                  //if (addresses.data!.isEmpty)
                  Center(
                      child: defaultButton(
                          function: () {
                            Navigator.pop(context);
                            navigateTo(context, const ShippingAddressScreen());
                          },
                          text: AppLocalizations.of(context)
                              .translate('add new address'))),
                  //else
                  Expanded(
                    child: Column(
                      children: [
                        Expanded(
                            child: isDonate == true
                                ? ListView.builder(
                                    controller: scrollController,
                                    itemCount: addresses.data!.length,
                                    itemBuilder: (context, index) {
                                      final address = addresses.data![index];
                                      return Column(
                                        children: [
                                          Card(
                                            margin: const EdgeInsets.symmetric(
                                                vertical: 8.0),
                                            child: ListTile(
                                              title: Text(
                                                address.address!,
                                                style: const TextStyle(
                                                    fontWeight:
                                                        FontWeight.w600),
                                              ),
                                              trailing: const Icon(
                                                  Icons.arrow_forward_ios),
                                              onTap: () {
                                                final navigator = Navigator.of(
                                                    context); // خد الـ Navigator من CartScreen
                                                navigator
                                                    .pop(); // اقفل الـ Bottom Sheet

                                                // مرر الـ navigator للدالة
                                                _showPaymentTypeSelection(
                                                    navigator,
                                                    address.id!.toString());
                                              },
                                            ),
                                          ),
                                          const SizedBox(height: 40),
                                          defaultButton(
                                            function: () {
                                              _showAddressSelectionBottomSheet(
                                                  context, false);
                                            },
                                            text: AppLocalizations.of(context)
                                                .translate('Donate'),
                                          ),
                                        ],
                                      );
                                    },
                                  )
                                : ListView.builder(
                                    padding: const EdgeInsets.symmetric(
                                        vertical: 20),
                                    controller: scrollController,
                                    itemCount: 1,
                                    itemBuilder: (context, index) {
                                      final address = addresses.data![index];
                                      return defaultButton(
                                          function: () {
                                            final navigator = Navigator.of(
                                                context); // خد الـ Navigator من CartScreen
                                            navigator
                                                .pop(); // اقفل الـ Bottom Sheet

                                            // مرر الـ navigator للدالة
                                            _showPaymentTypeSelection(navigator,
                                                address.id!.toString());
                                          },
                                          text: AppLocalizations.of(context)
                                              .translate('donate now'));
                                    },
                                  )),
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Future<bool> checkStockAvailability() async {
    final cartCubit = context.read<CartCubit>();
    if (cartCubit.state is! CartSuccess) return true;

    final products = (cartCubit.state as CartSuccess).products;
    List<String> outOfStockItems = [];

    String? token =
        await SharedPreferences.getInstance().then((v) => v.getString('token'));

    for (var cartItem in products) {
      try {
        final response = await http.get(
          Uri.parse('$BASE_URL/product/${cartItem.data!.id}'),
          headers: {
            "Accept": "application/json",
            if (token != null) 'Authorization': 'Bearer $token'
          },
        );

        if (response.statusCode == 200) {
          final data = jsonDecode(response.body);
          if (data['status'] == true && data['data'] != null) {
            int currentStock = data['data']['amount'] ?? 0;
            int requestedQty = cartItem.data!.quantity ?? 0;

            if (currentStock < requestedQty) {
              String packagingInfo = cartItem.data!.isPackaging == 1
                  ? ' (${AppLocalizations.of(context).translate("Vacuum Packed")})'
                  : '';
              outOfStockItems.add(
                  '${cartItem.data!.title}$packagingInfo: ${AppLocalizations.of(context).translate("Only")} $currentStock ${AppLocalizations.of(context).translate("available")}');
            }
          }
        }
      } catch (e) {
        print('Error checking stock for product ${cartItem.data!.id}: $e');
      }
    }

    if (outOfStockItems.isNotEmpty) {
      if (!mounted) return false;

      showDialog(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(
            AppLocalizations.of(context).translate('Stock Alert'),
            style:
                const TextStyle(fontWeight: FontWeight.bold, color: Colors.red),
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  AppLocalizations.of(context).translate(
                      'Some items are out of stock or have limited quantity:'),
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 10),
                ...outOfStockItems.map((item) => Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(Icons.warning,
                              color: Colors.orange, size: 16),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              item,
                              style: TextStyle(color: Colors.red.shade700),
                            ),
                          ),
                        ],
                      ),
                    )),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(AppLocalizations.of(context).translate('OK')),
            ),
          ],
        ),
      );
      return false;
    }

    return true;
  }

  Future<bool> _checkCartStock() async {
    final cartCubit = context.read<CartCubit>();
    if (cartCubit.state is! CartSuccess) return true;

    final products = (cartCubit.state as CartSuccess).products;

    String? token =
        await SharedPreferences.getInstance().then((v) => v.getString('token'));

    for (var cartItem in products) {
      try {
        final response = await http.get(
          Uri.parse('$BASE_URL/product/${cartItem.data!.id}'),
          headers: {
            "Accept": "application/json",
            if (token != null) 'Authorization': 'Bearer $token'
          },
        );

        if (response.statusCode == 200) {
          final data = jsonDecode(response.body);
          if (data['status'] == true && data['data'] != null) {
            int currentStock = data['data']['amount'] ?? 0;
            int requestedQty = cartItem.data!.quantity ?? 0;

            if (currentStock < requestedQty) {
              return false;
            }
          }
        }
      } catch (e) {
        print('Error checking stock: $e');
      }
    }

    return true;
  }

  @override
  Widget build(BuildContext context) {
    final screenSize = MediaQuery.of(context).size;
    final screenHeight = screenSize.height;
    final screenWidth = screenSize.width;
    return Scaffold(
      appBar: AppBar(
        centerTitle: false,
        title: Text(
          AppLocalizations.of(context).translate('cart'),
          style: GoogleFonts.poppins(
            textStyle: TextStyle(
              fontSize: MediaQuery.of(context).size.width * 0.06,
            ),
          ),
        ),
        actions: [
          TextButton(
              onPressed: () {
                navigateTo(context, const OrdersScreen());
              },
              child: Text(
                AppLocalizations.of(context).translate('previos orders'),
                style: TextStyle(
                    fontSize: MediaQuery.of(context).size.width * 0.045,
                    fontWeight: FontWeight.bold,
                    color: kMainColor),
              ))
        ],
      ),
      body: token != null
          ? BlocConsumer<CartCubit, CartState>(
              listener: (context, state) {
                setState(() {});
              },
              builder: (context, state) {
                if (state is CartSuccess) {
                  if (state.products.isEmpty) {
                    return Center(
                      child: Text(
                          AppLocalizations.of(context).translate('Empty Cart')),
                    );
                  }

                  return LayoutBuilder(
                    builder: (context, constraints) {
                      return Column(
                        children: [
                          Expanded(
                            child: SingleChildScrollView(
                              padding:
                                  EdgeInsets.all(constraints.maxWidth * 0.05),
                              child: Column(
                                children: [
                                  // Wallet Display Widget - TOP POSITION
                                  BlocBuilder<WalletCubit, WalletState>(
                                    builder: (context, walletState) {
                                      if (walletState is WalletSuccess) {
                                        return Padding(
                                          padding: EdgeInsets.only(
                                              bottom:
                                                  constraints.maxHeight * 0.02),
                                          child: Container(
                                            padding: EdgeInsets.all(
                                                constraints.maxWidth * 0.04),
                                            decoration: BoxDecoration(
                                              color: kMainColor,
                                              borderRadius:
                                                  BorderRadius.circular(12),
                                              boxShadow: [
                                                BoxShadow(
                                                  color: Colors.blue
                                                      .withOpacity(0.3),
                                                  blurRadius: 8,
                                                  offset: const Offset(0, 4),
                                                ),
                                              ],
                                            ),
                                            child: Row(
                                              mainAxisAlignment:
                                                  MainAxisAlignment
                                                      .spaceBetween,
                                              children: [
                                                Row(
                                                  children: [
                                                    const Icon(
                                                        Icons
                                                            .account_balance_wallet,
                                                        color: Colors.white,
                                                        size: 28),
                                                    SizedBox(
                                                        width: constraints
                                                                .maxWidth *
                                                            0.03),
                                                    Column(
                                                      crossAxisAlignment:
                                                          CrossAxisAlignment
                                                              .start,
                                                      children: [
                                                        Text(
                                                          AppLocalizations.of(
                                                                  context)
                                                              .translate(
                                                                  'Wallet Balance'),
                                                          style:
                                                              const TextStyle(
                                                            color:
                                                                Colors.white70,
                                                            fontSize: 14,
                                                          ),
                                                        ),
                                                        Text(
                                                          '${walletState.wallet.balance.toStringAsFixed(2)} LE',
                                                          style:
                                                              const TextStyle(
                                                            color: Colors.white,
                                                            fontSize: 18,
                                                            fontWeight:
                                                                FontWeight.bold,
                                                          ),
                                                        ),
                                                      ],
                                                    ),
                                                  ],
                                                ),
                                              ],
                                            ),
                                          ),
                                        );
                                      }
                                      return const SizedBox();
                                    },
                                  ),
                                  // StreamBuilder(
                                  //   stream: Stream.periodic(
                                  //       const Duration(seconds: 10)),
                                  //   builder: (context, snapshot) {
                                  //     return FutureBuilder(
                                  //       future: _checkCartStock(),
                                  //       builder: (context, stockSnapshot) {
                                  //         if (stockSnapshot.hasData &&
                                  //             stockSnapshot.data == false) {
                                  //           return Container(
                                  //             margin: EdgeInsets.only(
                                  //                 bottom:
                                  //                     constraints.maxHeight *
                                  //                         0.02),
                                  //             padding: EdgeInsets.all(
                                  //                 constraints.maxWidth * 0.04),
                                  //             decoration: BoxDecoration(
                                  //               color: Colors.red.shade50,
                                  //               borderRadius:
                                  //                   BorderRadius.circular(12),
                                  //               border: Border.all(
                                  //                   color: Colors.red),
                                  //             ),
                                  //             child: Row(
                                  //               children: [
                                  //                 const Icon(Icons.warning,
                                  //                     color: Colors.red),
                                  //                 SizedBox(
                                  //                     width:
                                  //                         constraints.maxWidth *
                                  //                             0.03),
                                  //                 Expanded(
                                  //                   child: Text(
                                  //                     AppLocalizations.of(
                                  //                             context)
                                  //                         .translate(
                                  //                             'Some items in your cart are out of stock or quantity has changed'),
                                  //                     style: const TextStyle(
                                  //                       color: Colors.red,
                                  //                       fontWeight:
                                  //                           FontWeight.w600,
                                  //                     ),
                                  //                   ),
                                  //                 ),
                                  //               ],
                                  //             ),
                                  //           );
                                  //         }
                                  //         return const SizedBox();
                                  //       },
                                  //     );
                                  //   },
                                  // ),
                                  // Cart Products List - Give it a fixed height
                                  SizedBox(
                                    height: constraints.maxHeight *
                                        0.6, // Adjust this value as needed
                                    child: ListView.builder(
                                      shrinkWrap: true,
                                      padding: EdgeInsets.zero,
                                      itemCount: state.products.length,
                                      itemBuilder: (context, index) {
                                        final item = state.products[index];
                                        return CartItemTile(
                                          data: item.data!,
                                          onRemove: () {
                                            context
                                                .read<CartCubit>()
                                                .removeProduct(item);
                                          },
                                          onQuantityChange: (change) {
                                            context
                                                .read<CartCubit>()
                                                .updateQuantity(item, change);
                                          },
                                          constraints: constraints,
                                        );
                                      },
                                    ),
                                  ),
                                  // Notes Section
                                  Container(
                                    padding: EdgeInsets.all(
                                        constraints.maxWidth * 0.04),
                                    margin: EdgeInsets.only(
                                        bottom: constraints.maxHeight * 0.02),
                                    decoration: BoxDecoration(
                                      color: Colors.white,
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          AppLocalizations.of(context)
                                              .translate('notes'),
                                          style: GoogleFonts.lato(
                                            textStyle: TextStyle(
                                              fontSize:
                                                  constraints.maxWidth * 0.04,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                        ),
                                        SizedBox(
                                            height:
                                                constraints.maxHeight * 0.01),
                                        TextField(
                                          controller: notesController,
                                          maxLines: 1,
                                          decoration: InputDecoration(
                                            hintText: AppLocalizations.of(
                                                    context)
                                                .translate(
                                                    'add order description'),
                                            border: OutlineInputBorder(
                                              borderRadius:
                                                  BorderRadius.circular(8),
                                            ),
                                            filled: true,
                                            fillColor: Colors.white,
                                            contentPadding:
                                                EdgeInsets.symmetric(
                                              horizontal:
                                                  constraints.maxWidth * 0.03,
                                              vertical:
                                                  constraints.maxHeight * 0.015,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  // Promo Code Section
                                  Container(
                                    padding: EdgeInsets.all(
                                        constraints.maxWidth * 0.04),
                                    margin: EdgeInsets.only(
                                        bottom: constraints.maxHeight * 0.02),
                                    decoration: BoxDecoration(
                                      color: Colors.white,
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          AppLocalizations.of(context)
                                              .translate('have a promo code'),
                                          style: GoogleFonts.lato(
                                            textStyle: TextStyle(
                                              fontSize:
                                                  constraints.maxWidth * 0.04,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                        ),
                                        SizedBox(
                                            height:
                                                constraints.maxHeight * 0.01),
                                        Row(
                                          children: [
                                            Expanded(
                                              child: TextField(
                                                controller: promoCodeController,
                                                enabled: !isPromoCodeApplied,
                                                decoration: InputDecoration(
                                                  hintText: AppLocalizations.of(
                                                          context)
                                                      .translate(
                                                          'enter promo code'),
                                                  border: OutlineInputBorder(
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                            8),
                                                  ),
                                                  filled: true,
                                                  fillColor: Colors.white,
                                                  contentPadding:
                                                      EdgeInsets.symmetric(
                                                    horizontal:
                                                        constraints.maxWidth *
                                                            0.03,
                                                    vertical:
                                                        constraints.maxHeight *
                                                            0.015,
                                                  ),
                                                ),
                                              ),
                                            ),
                                            SizedBox(
                                                width: constraints.maxWidth *
                                                    0.02),
                                            isPromoCodeApplied
                                                ? IconButton(
                                                    icon: const Icon(
                                                        Icons.close,
                                                        color: Colors.red),
                                                    onPressed: () {
                                                      showDialog(
                                                        context: context,
                                                        builder: (context) =>
                                                            AlertDialog(
                                                          title: Text(
                                                            AppLocalizations.of(
                                                                    context)
                                                                .translate(
                                                                    'Remove Promo Code?'),
                                                            style:
                                                                const TextStyle(
                                                              fontWeight:
                                                                  FontWeight
                                                                      .bold,
                                                            ),
                                                          ),
                                                          content: Text(
                                                            AppLocalizations.of(
                                                                    context)
                                                                .translate(
                                                                    'This promo code can only be used once. If you remove it now, you won\'t be able to apply it again.'),
                                                          ),
                                                          actions: [
                                                            TextButton(
                                                              onPressed: () =>
                                                                  Navigator.pop(
                                                                      context),
                                                              child: Text(
                                                                AppLocalizations.of(
                                                                        context)
                                                                    .translate(
                                                                        'Cancel'),
                                                                style: const TextStyle(
                                                                    color: Colors
                                                                        .grey),
                                                              ),
                                                            ),
                                                            TextButton(
                                                              onPressed: () {
                                                                Navigator.pop(
                                                                    context);
                                                                setState(() {
                                                                  isPromoCodeApplied =
                                                                      false;
                                                                  appliedPromoCode =
                                                                      null;
                                                                  promoCodeController
                                                                      .clear();
                                                                });
                                                              },
                                                              child: Text(
                                                                AppLocalizations.of(
                                                                        context)
                                                                    .translate(
                                                                        'Remove'),
                                                                style: const TextStyle(
                                                                    color: Colors
                                                                        .red),
                                                              ),
                                                            ),
                                                          ],
                                                        ),
                                                      );
                                                    },
                                                  )
                                                : ElevatedButton(
                                                    onPressed:
                                                        isValidatingPromoCode
                                                            ? null
                                                            : _validatePromoCode,
                                                    style: ElevatedButton
                                                        .styleFrom(
                                                      backgroundColor:
                                                          kMainColor,
                                                      padding:
                                                          EdgeInsets.symmetric(
                                                        horizontal: constraints
                                                                .maxWidth *
                                                            0.04,
                                                        vertical: constraints
                                                                .maxHeight *
                                                            0.015,
                                                      ),
                                                    ),
                                                    child: isValidatingPromoCode
                                                        ? const SizedBox(
                                                            width: 20,
                                                            height: 20,
                                                            child:
                                                                CircularProgressIndicator(
                                                              strokeWidth: 2,
                                                              color:
                                                                  Colors.white,
                                                            ),
                                                          )
                                                        : Text(
                                                            AppLocalizations.of(
                                                                    context)
                                                                .translate(
                                                                    'apply'),
                                                            style:
                                                                const TextStyle(
                                                                    color: Colors
                                                                        .white),
                                                          ),
                                                  ),
                                          ],
                                        ),
                                        if (isPromoCodeApplied &&
                                            appliedPromoCode != null)
                                          Padding(
                                            padding: EdgeInsets.only(
                                                top: constraints.maxHeight *
                                                    0.01),
                                            child: Row(
                                              children: [
                                                const Icon(Icons.check_circle,
                                                    color: Colors.green,
                                                    size: 16),
                                                SizedBox(
                                                    width:
                                                        constraints.maxWidth *
                                                            0.02),
                                                Text(
                                                  '${appliedPromoCode!.discountValue}% ${AppLocalizations.of(context).translate('discount applied')}',
                                                  style: TextStyle(
                                                    color: Colors.green,
                                                    fontSize:
                                                        constraints.maxWidth *
                                                            0.035,
                                                    fontWeight: FontWeight.w600,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                      ],
                                    ),
                                  ),
                                  // Price Summary
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(
                                        AppLocalizations.of(context)
                                            .translate('Subtotal'),
                                        style: GoogleFonts.lato(
                                          textStyle: TextStyle(
                                            fontSize:
                                                constraints.maxWidth * 0.045,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ),
                                      Text(
                                        '${context.read<CartCubit>().totalPrice} LE',
                                        style: TextStyle(
                                          fontSize:
                                              constraints.maxWidth * 0.045,
                                          fontWeight: FontWeight.w600,
                                          decoration: isPromoCodeApplied
                                              ? TextDecoration.lineThrough
                                              : null,
                                          color: isPromoCodeApplied
                                              ? Colors.grey
                                              : Colors.black,
                                        ),
                                      ),
                                    ],
                                  ),
                                  if (isPromoCodeApplied) ...[
                                    SizedBox(
                                        height: constraints.maxHeight * 0.01),
                                    Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [
                                        Text(
                                          AppLocalizations.of(context)
                                              .translate('Discount'),
                                          style: GoogleFonts.lato(
                                            textStyle: TextStyle(
                                              fontSize:
                                                  constraints.maxWidth * 0.045,
                                              fontWeight: FontWeight.w700,
                                              color: Colors.green,
                                            ),
                                          ),
                                        ),
                                        Text(
                                          '- ${_calculateDiscountAmount().toStringAsFixed(2)} LE',
                                          style: TextStyle(
                                            fontSize:
                                                constraints.maxWidth * 0.045,
                                            fontWeight: FontWeight.w600,
                                            color: Colors.green,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                  // Wallet Deduction Section
                                  BlocBuilder<WalletCubit, WalletState>(
                                    builder: (context, walletState) {
                                      if (walletState is WalletSuccess &&
                                          _getWalletDeduction() > 0) {
                                        return Padding(
                                          padding: EdgeInsets.only(
                                              top:
                                                  constraints.maxHeight * 0.01),
                                          child: Row(
                                            mainAxisAlignment:
                                                MainAxisAlignment.spaceBetween,
                                            children: [
                                              Row(
                                                children: [
                                                  const Icon(
                                                      Icons
                                                          .account_balance_wallet,
                                                      color: Colors.blue,
                                                      size: 18),
                                                  SizedBox(
                                                      width:
                                                          constraints.maxWidth *
                                                              0.02),
                                                  Text(
                                                    AppLocalizations.of(context)
                                                        .translate(
                                                            'Wallet Deduction'),
                                                    style: GoogleFonts.lato(
                                                      textStyle: TextStyle(
                                                        fontSize: constraints
                                                                .maxWidth *
                                                            0.045,
                                                        fontWeight:
                                                            FontWeight.w700,
                                                        color: Colors.blue,
                                                      ),
                                                    ),
                                                  ),
                                                ],
                                              ),
                                              Text(
                                                '- ${_getWalletDeduction().toStringAsFixed(2)} LE',
                                                style: TextStyle(
                                                  fontSize:
                                                      constraints.maxWidth *
                                                          0.045,
                                                  fontWeight: FontWeight.w600,
                                                  color: Colors.blue,
                                                ),
                                              ),
                                            ],
                                          ),
                                        );
                                      }
                                      return const SizedBox();
                                    },
                                  ),
                                  SizedBox(
                                      height: constraints.maxHeight * 0.01),
                                  // Final Total Section
                                  if (isPromoCodeApplied ||
                                      _getWalletDeduction() > 0) ...[
                                    Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [
                                        Text(
                                          AppLocalizations.of(context)
                                              .translate('Total to Pay'),
                                          style: GoogleFonts.lato(
                                            textStyle: TextStyle(
                                              fontSize:
                                                  constraints.maxWidth * 0.05,
                                              fontWeight: FontWeight.w900,
                                              color: kMainColor,
                                            ),
                                          ),
                                        ),
                                        Text(
                                          '${_getAmountToPay().toStringAsFixed(2)} LE',
                                          style: TextStyle(
                                            fontSize:
                                                constraints.maxWidth * 0.05,
                                            fontWeight: FontWeight.w900,
                                            color: kMainColor,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ] else ...[
                                    Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [
                                        Text(
                                          AppLocalizations.of(context)
                                              .translate('Shipping fees'),
                                          style: GoogleFonts.lato(
                                            textStyle: TextStyle(
                                              fontSize:
                                                  constraints.maxWidth * 0.045,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                        ),
                                        Text(
                                          '${0} LE',
                                          style: TextStyle(
                                              fontSize:
                                                  constraints.maxWidth * 0.045,
                                              fontWeight: FontWeight.w600),
                                        ),
                                      ],
                                    ),
                                    Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [
                                        Text(
                                          AppLocalizations.of(context)
                                              .translate('Total'),
                                          style: GoogleFonts.lato(
                                            textStyle: TextStyle(
                                              fontSize:
                                                  constraints.maxWidth * 0.045,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                        ),
                                        Text(
                                          '${context.read<CartCubit>().totalPrice} LE',
                                          style: TextStyle(
                                              fontSize:
                                                  constraints.maxWidth * 0.045,
                                              fontWeight: FontWeight.w600),
                                        ),
                                      ],
                                    ),
                                  ],
                                  SizedBox(
                                      height: constraints.maxHeight * 0.02),
                                  Padding(
                                    padding: const EdgeInsets.only(bottom: 20),
                                    child: Row(
                                      children: [
                                        Expanded(
                                          flex: 7,
                                          child: defaultButton(
                                            function: () async {
                                              // _showAddressSelectionBottomSheet(
                                              //     context, true);
                                              bool stockAvailable =
                                                  await checkStockAvailability();
                                              if (stockAvailable) {
                                                _showAddressSelectionBottomSheet(
                                                    context, true);
                                              }
                                            },
                                            text: AppLocalizations.of(context)
                                                .translate('CheckOut'),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(height: 40),
                                  // const SizedBox(height: 20),
                                ],
                              ),
                            ),
                          ),
                          // // Fixed Checkout Button at bottom
                          // Container(
                          //   padding: EdgeInsets.symmetric(
                          //     horizontal: constraints.maxWidth * 0.05,
                          //     vertical: 12,
                          //   ),
                          //   decoration: BoxDecoration(
                          //     // color: Colors.white,
                          //     boxShadow: [
                          //       BoxShadow(
                          //         color: Colors.black.withOpacity(0.1),
                          //         blurRadius: 8,
                          //         offset: const Offset(0, -2),
                          //       ),
                          //     ],
                          //   ),
                          //   child: SafeArea(
                          //     child: defaultButton(
                          //       function: () {
                          //         _showAddressSelectionBottomSheet(
                          //             context, true);
                          //       },
                          //       text: AppLocalizations.of(context)
                          //           .translate('CheckOut'),
                          //     ),
                          //   ),
                          // ),
                        ],
                      );
                    },
                  );
                }
                return const Center(child: CircularProgressIndicator());
              },
            )
          : Padding(
              padding: const EdgeInsets.all(16.0),
              child: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    defaultButton(
                      height: screenHeight * 0.059,
                      width: screenWidth * 0.5,
                      function: () async {
                        navigateTo(context, const ShopLoginScreen());
                      },
                      text: AppLocalizations.of(context).translate("login"),
                      isUpperCase: true,
                    ),
                    SizedBox(height: screenHeight * 0.015),
                    SizedBox(
                      width: screenWidth * 0.5,
                      height: screenHeight * 0.055,
                      child: DecoratedBox(
                          decoration: BoxDecoration(
                            border: Border.all(color: kMainColor),
                            borderRadius: BorderRadius.circular(
                                CupertinoContextMenu.kOpenBorderRadius),
                          ),
                          child: TextButton(
                              onPressed: () {
                                navigateTo(context, const ShopRegisterScreen());
                              },
                              child: FittedBox(
                                fit: BoxFit.fill,
                                child: Text(
                                  AppLocalizations.of(context)
                                      .translate("create account"),
                                  style: GoogleFonts.poppins(
                                    textStyle: TextStyle(
                                        color: kMainColor,
                                        fontSize: screenWidth * 0.04,
                                        fontWeight: FontWeight.w900),
                                  ),
                                ),
                              ))),
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}

class CartItemTile extends StatelessWidget {
  final Data data;
  final VoidCallback onRemove;
  final Function(int) onQuantityChange;
  final BoxConstraints constraints;

  const CartItemTile({
    super.key,
    required this.data,
    required this.onRemove,
    required this.onQuantityChange,
    required this.constraints,
  });

  @override
  Widget build(BuildContext context) {
    int quantity = data.quantity ?? 1;
    double itemPrice = (double.tryParse(data.price ?? '0') ?? 0.0) * quantity;

    return Card(
      margin: EdgeInsets.symmetric(
        vertical: constraints.maxHeight * 0.01,
        horizontal: constraints.maxWidth * 0.02,
      ),
      child: Padding(
        padding: EdgeInsets.all(constraints.maxWidth * 0.02),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            data.photo != null && data.photo!.isNotEmpty
                ? Image.network(
                    data.photo!,
                    width: constraints.maxWidth * 0.20,
                    height: constraints.maxWidth * 0.20,
                    fit: BoxFit.cover,
                  )
                : Icon(Icons.image, size: constraints.maxWidth * 0.15),
            SizedBox(width: constraints.maxWidth * 0.03),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    data.title ?? 'Unknown Product',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: constraints.maxWidth * 0.04,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  if (data.isPackaging == 1)
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.inventory,
                          size: constraints.maxWidth * 0.035,
                          color: Colors.blue,
                        ),
                        SizedBox(width: constraints.maxWidth * 0.01),
                        Flexible(
                          child: Text(
                            AppLocalizations.of(context)
                                .translate('Vacuum Packed'),
                            style: TextStyle(
                              fontSize: constraints.maxWidth * 0.03,
                              color: Colors.blue,
                              fontStyle: FontStyle.italic,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  Text(
                    '${itemPrice.toStringAsFixed(2)} LE',
                    style: TextStyle(fontSize: constraints.maxWidth * 0.04),
                  ),
                ],
              ),
            ),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox(
                  width: constraints.maxWidth * 0.25,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        onPressed: () => onQuantityChange(-1),
                        icon: Icon(
                          Icons.remove_circle_outline,
                          size: constraints.maxWidth * 0.06,
                        ),
                      ),
                      Flexible(
                        child: Text(
                          '$quantity',
                          style: TextStyle(
                            fontSize: constraints.maxWidth * 0.04,
                          ),
                          textAlign: TextAlign.center,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      IconButton(
                        onPressed: () => onQuantityChange(1),
                        icon: Icon(
                          Icons.add_circle_outline,
                          size: constraints.maxWidth * 0.06,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: onRemove,
                  icon: Icon(
                    Icons.delete,
                    color: Colors.red,
                    size: constraints.maxWidth * 0.06,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
