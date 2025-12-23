import 'dart:developer';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vegesea/layout/Auth/auth_container.dart';
import 'package:vegesea/layout/Auth/login.dart';
import 'package:vegesea/layout/orders/order_detail_screen.dart';
import 'package:vegesea/layout/root_view.dart';
import 'package:vegesea/models/all_orders_model.dart';
import 'package:vegesea/services/orders_services.dart';
import 'package:vegesea/shared/shared/app_localization.dart';
import 'package:vegesea/shared/shared/components/components.dart';

import '../../shared/shared/constants.dart';
import '../Auth/register.dart';

class OrdersScreen extends StatefulWidget {
  const OrdersScreen({
    super.key,
    this.showBackButton = true,
  });
  final bool showBackButton;

  @override
  State<OrdersScreen> createState() => _OrdersScreenState();
}

class _OrdersScreenState extends State<OrdersScreen> {
  late Future<AllOrdersModel> futureOrders;

  @override
  void initState() {
    super.initState();
    futureOrders = fetchAllOrders(); // استدعاء خدمة جلب الطلبات
    log("token===>>$token");
  }

  @override
  Widget build(BuildContext context) {
    final screenSize = MediaQuery.of(context).size;
    final screenHeight = screenSize.height;
    final screenWidth = screenSize.width;
    return Scaffold(
      floatingActionButton: const MovableFloatingButton(),
      appBar: AppBar(
        leading: widget.showBackButton
            ? IconButton(
                onPressed: () {
                  if (Navigator.canPop(context)) {
                    Navigator.pop(context);
                  }
                },
                icon: const Icon(Icons.arrow_back_ios))
            : null,
        title: Text(
          AppLocalizations.of(context).translate("orders"),
          style: GoogleFonts.lato(
            textStyle: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w900,
            ),
          ),
        ),
        centerTitle: true,
      ),
      body: FutureBuilder<AllOrdersModel>(
        future: futureOrders,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          } else if (token == null) {
            return Padding(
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
            );
          } else if (snapshot.hasError) {
            log("FutureBuilder error: ${snapshot.error}");
            log("Error stack trace: ${snapshot.stackTrace}");
            return Center(
                child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Image.asset(
                  "assets/images/no-signal.png",
                  height: 100,
                ),
                const SizedBox(
                  height: 16,
                ),
                Text(
                    style: const TextStyle(
                        color: Color(0xffF54D40),
                        fontSize: 18,
                        fontWeight: FontWeight.w500),
                    textAlign: TextAlign.center,
                    AppLocalizations.of(context)
                        .translate("orders load error")),
                const SizedBox(height: 8),
                Text(
                    style: const TextStyle(fontSize: 12),
                    textAlign: TextAlign.center,
                    "${snapshot.error}"),
              ],
            ));
          } else if (snapshot.hasData) {
            final orders = snapshot.data!.data;
            return ListView.builder(
              itemCount: orders?.length ?? 0,
              itemBuilder: (context, index) {
                return OrderItem(order: orders![index]); // عرض الطلب
              },
            );
          }
          return Center(
              child:
                  Text(AppLocalizations.of(context).translate("orders empty")));
        },
      ),
    );
  }
}

class OrderItem extends StatelessWidget {
  final Data order;

  const OrderItem({super.key, required this.order});

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 8, horizontal: 16),
      child: ListTile(
        title: Text(
          '${AppLocalizations.of(context).translate("order id")} : ${order.id}',
          style: GoogleFonts.lato(
            textStyle: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'ِ${AppLocalizations.of(context).translate("history")}: ${order.createdAt}',
              style: GoogleFonts.lato(
                textStyle: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            Text(
              '${AppLocalizations.of(context).translate("price")}: ${order.priceAfterOffer != null && double.tryParse(order.priceAfterOffer ?? '0') != 0 ? '${order.priceAfterOffer}' : '${order.price}'}',
              style: GoogleFonts.lato(
                textStyle: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            if (order.address != null)
              Text(
                '${AppLocalizations.of(context).translate("address")}: ${order.address!.address}',
                style: GoogleFonts.lato(
                  textStyle: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
          ],
        ),
        trailing: const Icon(Icons.arrow_forward),
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => OrderDetailScreen(
                orderId: order.id!,
                address: order.address?.address ?? "",
              ),
            ),
          );
        },
      ),
    );
  }
}
