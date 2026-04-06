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
              height: 35.h,
              width: 35.w,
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
      height: 35.h,
      width: 35.w,
      color: Colors.white,
    ),
    SvgPicture.asset(
      "assets/images/home.svg",
      height: 35.h,
      width: 35.w,
      color: Colors.white,
    ),
    SvgPicture.asset(
      'assets/images/heart.svg',
      height: 35.h,
      width: 35.w,
      color: Colors.white,
    ),
    Image.asset(
      'assets/images/setting.png',
      height: 35.h,
      width: 35.w,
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
      bottomNavigationBar: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          CurvedNavigationBar(
            animationCurve: Curves.easeOut,
            color: kMainColor, // Background color of the navigation bar
            buttonBackgroundColor: kMainColor, // Color of the selected button
            backgroundColor: Colors.transparent, // Transparent background to show body through curve
            index: currentScreen, // Current selected index
            height: (MediaQuery.of(context).size.height * 0.07).clamp(65.0, 75.0),
            items: List.generate(_icons.length, (index) {
              final bool isSelected = currentScreen == index;
              return Column(
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Opacity(
                    opacity: isSelected ? 1.0 : 0.9,
                    child: Transform.scale(
                      scale: isSelected ? 1.1 : 0.95,
                      child: Container(
                        padding: EdgeInsets.all(isSelected ? 10.w : 6.w),
                        // decoration: BoxDecoration(
                        //   color: isSelected ? Colors.white.withOpacity(0.15) : Colors.transparent,
                        //   shape: BoxShape.circle,
                        // ),
                        child: _icons[index],
                      ),
                    ),
                  ),
                  SizedBox(height: 2.h),
                  Text(
                    _labels[index],
                    style: TextStyle(
                      color: Colors.white.withOpacity(isSelected ? 1.0 : 0.8),
                      fontSize: isSelected ? 10.sp : 9.sp,
                      fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                      height: 1.2,
                    ),
                  ),
                ],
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
          // Adaptive filler for gesture navigation area (iPhone bar/Android line)
          if (MediaQuery.of(context).padding.bottom > 0)
            Container(
              height: MediaQuery.of(context).padding.bottom,
              color: kMainColor, // Match the navigation bar color
            ),
        ],
      ),
    );
  }
}
