import 'dart:developer';
import 'package:curved_navigation_bar/curved_navigation_bar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:vegesea/layout/profile_and_settings/settings_and_profile_screen.dart';
import '../cubits/wallet_cubit/wallet_cubit.dart';
import '../shared/shared/app_localization.dart';
import '../shared/shared/components/components.dart';
import 'cart/cart_screen.dart';
import 'favourite/favourite_screen.dart';
import 'home/home.dart';
import 'orders/orders_screen.dart';
import '../cubits/cart_cubit/cart_cubit.dart';

class RootView extends StatefulWidget {
  const RootView({super.key});

  @override
  State<RootView> createState() => _RootViewState();
}

class _RootViewState extends State<RootView> {
  final _pageController = PageController(initialPage: 2);
  int currentScreen = 2; // Default to the Home screen

  @override
  void initState() {
    super.initState();
    // Initialize the screens list
    screens = [
      const CartScreen(),
      const OrdersScreen(showBackButton: false),
      const HomePage(),
      const FavoriteScreen(),
      const SettingsAndProfileScreen(),
    ];
    context.read<WalletCubit>().fetchWalletBalance();
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  /// List of screens to display in the PageView
  late List<Widget> screens;

  /// List of labels for the CurvedNavigationBar
  late final List<String> _labels = [
    AppLocalizations.of(context).translate('cart'),
    AppLocalizations.of(context).translate('order'),
    AppLocalizations.of(context).translate('home'),
    AppLocalizations.of(context).translate('favorites'),
    AppLocalizations.of(context).translate('settings'),
  ];

  /// List of icons for the CurvedNavigationBar
  List<Widget> get _icons => [
    BlocBuilder<CartCubit, CartState>(
      builder: (context, state) {
        int count = 0;
        if (state is CartSuccess) {
          count = state.products.length;
        }
        return Stack(
          clipBehavior: Clip.none,
          children: [
            SvgPicture.asset(
              'assets/images/ic_cart.svg',
              height: 30,
              width: 30,
              color: Colors.white,
            ),
            if (count > 0)
              Positioned(
                right: -6,
                top: -6,
                child: Container(
                  padding: const EdgeInsets.all(2),
                  decoration: BoxDecoration(
                    color: Colors.red,
                    shape: BoxShape.circle,
                    border: Border.all(color: kMainColor, width: 1.5),
                  ),
                  constraints: const BoxConstraints(
                    minWidth: 18,
                    minHeight: 18,
                  ),
                  child: Center(
                    child: Text(
                      count.toString(),
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 10.sp,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    ),
    SvgPicture.asset(
      'assets/images/arrows.svg',
      height: 30,
      width: 30,
      color: Colors.white,
    ),
    SvgPicture.asset(
      "assets/images/home.svg",
      height: 30,
      width: 30,
      color: Colors.white,
    ),
    SvgPicture.asset(
      'assets/images/heart.svg',
      height: 30,
      width: 30,
      color: Colors.white,
    ),
    Image.asset(
      'assets/images/setting.png',
      height: 30,
      width: 30,
      color: Colors.white,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      extendBody: true,
      body: PageView(
        controller: _pageController,
        physics: const NeverScrollableScrollPhysics(),
        children: screens,
      ),
      bottomNavigationBar: SafeArea(
        child: CurvedNavigationBar(
          animationCurve: Curves.easeOut,
          color: kMainColor, // Background color of the navigation bar
          buttonBackgroundColor: kMainColor, // Color of the selected button
          backgroundColor: Colors.transparent, // Transparent background
          index: currentScreen, // Current selected index
          height: 75.h, // Height of the navigation bar
          items: List.generate(_icons.length, (index) {
            return Padding(
              padding: const EdgeInsets.all(5.0),
              child: Center(
                child: Column(
                  mainAxisSize:
                      MainAxisSize.max, // Minimize the space taken by the Column
                  mainAxisAlignment: MainAxisAlignment.end,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    _icons[index],
                    SizedBox(height: 4.h), // Space between icon and label
                    Text(
                      _labels[index], // Label
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 10.sp,
                      ),
                    ),
                  ],
                ),
              ),
            );
          }),
          onTap: (index) {
            setState(() {
              currentScreen = index; // Update the current screen index
            });
            _pageController.jumpToPage(index); // Navigate to the selected page
            log('Current selected index: $index');
          },
        ),
      ),
    );
  }
}
