import 'dart:async';
import 'dart:developer';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vegesea/cubits/orders_cubit/orders_cubit.dart';
import 'package:vegesea/layout/orders/track_order.dart';
import 'package:vegesea/shared/shared/app_localization.dart';
import 'package:vegesea/shared/shared/components/components.dart';

import '../../cubits/wallet_cubit/wallet_cubit.dart';
import '../root_view.dart';

class OrderDetailScreen extends StatefulWidget {
  final int? orderId;
  final String? address;
  const OrderDetailScreen({super.key, this.orderId, this.address});

  @override
  State<OrderDetailScreen> createState() => _OrderDetailScreenState();
}

class _OrderDetailScreenState extends State<OrderDetailScreen> {
  bool? isOrderDeleted;
  String? orderTybe;
  int? theOrderID;
  Timer? _timer;
  int _remainingTime = 300;
  bool _isCancelButtonEnabled = true;

  Future<void> determineOrderID() async {
    final prefs = await SharedPreferences.getInstance();

    setState(() {
      if (widget.orderId != null) {
        theOrderID = widget.orderId;
      } else if (prefs.containsKey('order_id_from_notis_screen')) {
        theOrderID = prefs.getInt('order_id_from_notis_screen');
      } else if (prefs.containsKey('order_id')) {
        theOrderID = prefs.getInt('order_id');
      } else {
        theOrderID = null;
      }
    });

    if (theOrderID != null) {
      triggerOrderCubit();
    } else {
      print('Error: Unable to determine order ID.');
    }
  }

  int _calculateRemainingTime(String? createdAt, String? currentDate) {
    if (createdAt == null || currentDate == null) {
      return 0;
    }

    try {
      // Parse the dates - handling different formats
      DateTime? orderCreatedTime;
      DateTime? serverCurrentTime;

      // Try parsing created_at (format: "2025-11-30 07:21 AM")
      try {
        orderCreatedTime = DateFormat("yyyy-MM-dd hh:mm a").parse(createdAt);
      } catch (e) {
        // Try alternate format if first fails
        orderCreatedTime = DateTime.parse(createdAt);
      }

      // Try parsing current date (format: "2025-11-30 9:21 AM")
      try {
        serverCurrentTime = DateFormat("yyyy-MM-dd h:mm a").parse(currentDate);
      } catch (e) {
        // Try alternate format if first fails
        serverCurrentTime = DateTime.parse(currentDate);
      }

      // Calculate elapsed time in seconds
      final elapsedSeconds =
          serverCurrentTime.difference(orderCreatedTime).inSeconds;

      // Calculate remaining time (5 minutes = 300 seconds)
      final remaining = 300 - elapsedSeconds;

      return remaining > 0 ? remaining : 0;
    } catch (e) {
      log("Error calculating remaining time: $e");
      return 0;
    }
  }

  void _startTimer() {
    _timer?.cancel();
    const oneSec = Duration(seconds: 1);
    _timer = Timer.periodic(oneSec, (timer) {
      if (_remainingTime > 0) {
        setState(() {
          _remainingTime--;
        });
      } else {
        setState(() {
          _isCancelButtonEnabled = false;
        });
        _timer?.cancel();
      }
    });
  }

  void triggerOrderCubit() {
    BlocProvider.of<OrdersCubit>(context).getOneOrdere(theOrderID!);
  }

  Future<void> removeOrderNotificationID() async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    prefs.remove('order_id');
  }

  int? orderStatus;

  @override
  void initState() {
    determineOrderID();
    isOrderDeleted = false;
    removeOrderNotificationID();
    super.initState();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  void _showCannotCancelSnackBar() {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          AppLocalizations.of(context).translate('cannot_cancel_order'),
          style: const TextStyle(color: Colors.white),
        ),
        backgroundColor: Colors.red,
        duration: const Duration(seconds: 3),
      ),
    );
  }

  String _getStatusText(int? status) {
    switch (status) {
      case 0:
        return AppLocalizations.of(context).translate('order canceled');
      case 1:
        return AppLocalizations.of(context).translate('placed');
      case 2:
        return AppLocalizations.of(context).translate('confirmed');
      case 3:
        return AppLocalizations.of(context).translate('shipped');
      case 4:
        return AppLocalizations.of(context).translate('out for delivery');
      case 5:
        return AppLocalizations.of(context).translate('delivered');
      default:
        return AppLocalizations.of(context).translate('unknown status');
    }
  }

  Color _getStatusColor(int? status) {
    switch (status) {
      case 0:
        return Colors.red;
      case 1:
        return Colors.orange;
      case 2:
        return Colors.blue;
      case 3:
        return Colors.purple;
      case 4:
        return Colors.teal;
      case 5:
        return Colors.green;
      default:
        return Colors.grey;
    }
  }

  String _formatTime(int seconds) {
    final minutes = (seconds / 60).floor();
    final remainingSeconds = seconds % 60;
    return '$minutes:${remainingSeconds.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    log(widget.orderId.toString());
    double height = MediaQuery.of(context).size.height;
    return BlocConsumer<OrdersCubit, OrdersState>(
      listener: (context, state) {
        if (state is DeleteOrderSuccess) {
          _showMessage(state.deleteOrderSuccessMessage);
          context.read<WalletCubit>().fetchWalletBalance();
          navigateAndFinish(context, const RootView());
          BlocProvider.of<OrdersCubit>(context).getAllOrderes();
        } else if (state is DeleteOrderFaluire) {
          _showMessage(state.deleteOrderFaluireMessage);
          showDialog(
            context: context,
            builder: (context) {
              return Center(
                child: AlertDialog(
                  alignment: Alignment.center,
                  content: Text(
                    textAlign: TextAlign.center,
                    state.deleteOrderFaluireMessage,
                    style: const TextStyle(
                        fontSize: 24, fontWeight: FontWeight.bold),
                  ),
                ),
              );
            },
          );
          BlocProvider.of<OrdersCubit>(context).getOneOrdere(theOrderID!);
        } else if (state is GetOneOrderSuccess) {
          setState(() {
            isOrderDeleted = false;
            // Calculate remaining time based on server data
            final order = state.order.data;
            _remainingTime =
                _calculateRemainingTime(order?.createdAt, order?.date);

            // Check if can_cancel is true AND time hasn't expired
            _isCancelButtonEnabled =
                (order?.canCancel == true) && (_remainingTime > 0);

            if (_remainingTime > 0) {
              _startTimer();
            }
          });
        }
      },
      builder: (context, state) {
        if (state is GetOneOrderLoading) {
          return const Scaffold(
            body: Center(
              child: CircularProgressIndicator(),
            ),
          );
        } else if (state is GetOneOrderSuccess) {
          final order = state.order.data;
          orderStatus = order?.status;
          orderTybe = order?.type.toString();
          if (orderTybe == "0") {
            isOrderDeleted = true;
          } else if (orderTybe == "1") {
            isOrderDeleted = false;
          }

          return Scaffold(
            floatingActionButton: const MovableFloatingButton(),
            appBar: AppBar(
              leading: IconButton(
                onPressed: () {
                  Navigator.pop(context);
                },
                icon: const Icon(Icons.arrow_back_ios),
              ),
              title: Text(
                AppLocalizations.of(context).translate('order details'),
                style: GoogleFonts.lato(
                  textStyle: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
            ),
            body: Padding(
              padding: const EdgeInsets.all(16.0),
              child: ListView(
                children: [
                  Card(
                    elevation: 4,
                    margin: const EdgeInsets.symmetric(vertical: 10),
                    child: Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${AppLocalizations.of(context).translate("order id")}: ${order!.id}',
                            style: GoogleFonts.lato(
                              textStyle: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          Text(
                            '${AppLocalizations.of(context).translate("history")}: ${order.createdAt}',
                            style: GoogleFonts.lato(
                              textStyle: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          isOrderDeleted!
                              ? Text(
                                  style: const TextStyle(
                                    color: Colors.red,
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                  ),
                                  AppLocalizations.of(context)
                                      .translate('order canceled'),
                                )
                              : Text(
                                  _getStatusText(orderStatus),
                                  style: GoogleFonts.lato(
                                    textStyle: TextStyle(
                                      color: _getStatusColor(orderStatus),
                                      fontSize: 18,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                          isOrderDeleted!
                              ? const SizedBox()
                              : Column(
                                  children: [
                                    const SizedBox(height: 8),
                                    defaultButton(
                                      height: height * 0.06,
                                      function: () {
                                        navigateTo(
                                          context,
                                          TrackOrderView(
                                              orderStatus: orderStatus!),
                                        );
                                      },
                                      text: AppLocalizations.of(context)
                                          .translate("track order"),
                                    ),
                                  ],
                                ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Card(
                    elevation: 4,
                    margin: const EdgeInsets.symmetric(vertical: 10),
                    child: Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            AppLocalizations.of(context).translate("address"),
                            style: const TextStyle(
                                fontSize: 20, fontWeight: FontWeight.bold),
                          ),
                          Text(
                            widget.address ?? 'غير متوفر',
                            style: GoogleFonts.lato(
                              textStyle: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 4),
                  if (order.notes != null && order.notes!.isNotEmpty)
                    Card(
                      elevation: 4,
                      margin: const EdgeInsets.symmetric(vertical: 10),
                      child: Padding(
                        padding: const EdgeInsets.all(16.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              AppLocalizations.of(context).translate("notes"),
                              style: const TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              order.notes!,
                              style: GoogleFonts.lato(
                                textStyle: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  const SizedBox(height: 4),
                  Card(
                    elevation: 4,
                    margin: const EdgeInsets.symmetric(vertical: 10),
                    child: Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            AppLocalizations.of(context).translate("products"),
                            style: GoogleFonts.lato(
                              textStyle: const TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          ListView.builder(
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            itemCount: order.products?.length ?? 0,
                            itemBuilder: (context, index) {
                              final product = order.products![index];
                              return ListTile(
                                leading: product.photo != null &&
                                        product.photo!.isNotEmpty
                                    ? Image.network(
                                        product.photo!,
                                        width: 50,
                                        height: 50,
                                        fit: BoxFit.cover,
                                        errorBuilder:
                                            (context, error, stackTrace) {
                                          return const Icon(
                                              Icons.image_not_supported,
                                              size: 50);
                                        },
                                      )
                                    : const Icon(Icons.image_not_supported,
                                        size: 50),
                                title: Text(
                                  product.title ?? 'منتج غير معروف',
                                  style: GoogleFonts.lato(
                                    textStyle: const TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                                subtitle: Text(
                                  '${AppLocalizations.of(context).translate("price")}: ${product.price} LE - ${AppLocalizations.of(context).translate("quantity")}: ${product.pivot?.amount ?? 0}',
                                  style: GoogleFonts.lato(
                                    textStyle: const TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Card(
                    elevation: 4,
                    margin: const EdgeInsets.symmetric(vertical: 10),
                    child: Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            AppLocalizations.of(context)
                                .translate("price details"),
                            style: GoogleFonts.lato(
                              textStyle: const TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                AppLocalizations.of(context)
                                    .translate('Subtotal'),
                                style: GoogleFonts.lato(
                                  textStyle: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                              Text(
                                '${order.price} LE',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600,
                                  decoration: (order.promoCodeId != null ||
                                          (order.amountPaidUsingWallet !=
                                                  null &&
                                              double.tryParse(order
                                                          .amountPaidUsingWallet ??
                                                      '0') !=
                                                  0))
                                      ? TextDecoration.lineThrough
                                      : null,
                                  color: (order.promoCodeId != null ||
                                          (order.amountPaidUsingWallet !=
                                                  null &&
                                              double.tryParse(order
                                                          .amountPaidUsingWallet ??
                                                      '0') !=
                                                  0))
                                      ? Colors.grey
                                      : Colors.black,
                                ),
                              ),
                            ],
                          ),
                          if (order.promoCodeId != null &&
                              order.couponAmount != null &&
                              double.tryParse(order.priceAfterOffer ?? '0') !=
                                  0) ...[
                            const SizedBox(height: 8),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Row(
                                  children: [
                                    const Icon(Icons.local_offer,
                                        color: Colors.green, size: 18),
                                    const SizedBox(width: 8),
                                    Text(
                                      AppLocalizations.of(context)
                                          .translate('Discount'),
                                      style: GoogleFonts.lato(
                                        textStyle: const TextStyle(
                                          fontSize: 16,
                                          fontWeight: FontWeight.w600,
                                          color: Colors.green,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                Text(
                                  '- ${order.couponAmount} LE',
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w600,
                                    color: Colors.green,
                                  ),
                                ),
                              ],
                            ),
                          ],
                          if (order.amountPaidUsingWallet != null &&
                              double.tryParse(
                                      order.amountPaidUsingWallet ?? '0') !=
                                  0) ...[
                            const SizedBox(height: 8),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Row(
                                  children: [
                                    const Icon(Icons.account_balance_wallet,
                                        color: Colors.blue, size: 18),
                                    const SizedBox(width: 8),
                                    Text(
                                      AppLocalizations.of(context)
                                          .translate('Wallet Deduction'),
                                      style: GoogleFonts.lato(
                                        textStyle: const TextStyle(
                                          fontSize: 16,
                                          fontWeight: FontWeight.w600,
                                          color: Colors.blue,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                Text(
                                  '- ${order.amountPaidUsingWallet} LE',
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w600,
                                    color: Colors.blue,
                                  ),
                                ),
                              ],
                            ),
                          ],
                          const Divider(height: 24),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                AppLocalizations.of(context)
                                    .translate('Total to Pay'),
                                style: GoogleFonts.lato(
                                  textStyle: const TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w900,
                                    color: kMainColor,
                                  ),
                                ),
                              ),
                              Text(
                                order.priceAfterOffer != null &&
                                        double.tryParse(
                                                order.priceAfterOffer ?? '0') !=
                                            0
                                    ? '${order.priceAfterOffer} LE'
                                    : '${order.price} LE',
                                style: const TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w900,
                                  color: kMainColor,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                  isOrderDeleted!
                      ? const SizedBox()
                      : _isCancelButtonEnabled
                          ? Column(
                              children: [
                                Center(
                                  child: Text(
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                      color: Colors.red,
                                      fontSize: 18,
                                      fontWeight: FontWeight.bold,
                                    ),
                                    AppLocalizations.of(context)
                                        .translate('order cancel notify'),
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  'Time remaining: ${_formatTime(_remainingTime)}',
                                  style: const TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.red,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                defaultButton(
                                  background: kMainColor,
                                  function: () {
                                    showDialog(
                                      context: context,
                                      builder: (BuildContext context) {
                                        return AlertDialog(
                                          title: Text(
                                              AppLocalizations.of(context)
                                                  .translate('cancel order')),
                                          content: Text(
                                              AppLocalizations.of(context)
                                                  .translate(
                                                      'confirm_cancel_order')),
                                          actions: [
                                            TextButton(
                                              onPressed: () {
                                                Navigator.of(context).pop();
                                              },
                                              child: Text(
                                                  AppLocalizations.of(context)
                                                      .translate('no')),
                                            ),
                                            TextButton(
                                              onPressed: () {
                                                BlocProvider.of<OrdersCubit>(
                                                        context)
                                                    .deleteOrder(theOrderID!);
                                                isOrderDeleted = true;
                                                Navigator.of(context).pop();
                                              },
                                              child: Text(
                                                  AppLocalizations.of(context)
                                                      .translate('yes')),
                                            ),
                                          ],
                                        );
                                      },
                                    );
                                  },
                                  text: AppLocalizations.of(context)
                                      .translate('cancel order'),
                                ),
                              ],
                            )
                          : Column(
                              children: [
                                Center(
                                  child: Text(
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                      color: Colors.orange,
                                      fontSize: 16,
                                      fontWeight: FontWeight.w600,
                                    ),
                                    AppLocalizations.of(context)
                                        .translate('cannot_cancel_order'),
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Container(
                                  width: double.infinity,
                                  height: 70.0,
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(15),
                                    color: Colors.grey,
                                  ),
                                  child: MaterialButton(
                                    onPressed: () {
                                      _showCannotCancelSnackBar();
                                    },
                                    child: Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        Text(
                                          AppLocalizations.of(context)
                                              .translate('cancel order'),
                                          style: GoogleFonts.poppins(
                                            textStyle: const TextStyle(
                                              color: Colors.white,
                                              fontWeight: FontWeight.w800,
                                              fontSize: 16,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                ],
              ),
            ),
          );
        } else {
          return Scaffold(
            appBar: AppBar(
              leading: IconButton(
                onPressed: () {
                  Navigator.pop(context);
                },
                icon: const Icon(Icons.arrow_back_ios),
              ),
              title: Text(
                AppLocalizations.of(context).translate('order details'),
                style: GoogleFonts.lato(
                  textStyle: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
            ),
            body: Center(
              child:
                  Text(AppLocalizations.of(context).translate("empty order")),
            ),
          );
        }
      },
    );
  }
}
