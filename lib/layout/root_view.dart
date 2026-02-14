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
import '../shared/shared/helper/responsive_helper.dart';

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
  final List<Widget> _icons = [
    SvgPicture.asset(
      'assets/images/ic_cart.svg',
      height: 30,
      width: 30,
      color: Colors.white,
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
    final isTablet = Responsive.isTablet(context);

    return Scaffold(
      extendBodyBehindAppBar: true,
      extendBody: true,
      body: Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: isTablet ? 800 : double.infinity,
          ),
          child: PageView(
            controller: _pageController,
            onPageChanged: (index) {
              setState(() {
                currentScreen = index;
              });
            },
            physics: const NeverScrollableScrollPhysics(),
            children: screens,
          ),
        ),
      ),
      bottomNavigationBar: CurvedNavigationBar(
        animationCurve: Curves.easeOut,
        color: kMainColor,
        buttonBackgroundColor: kMainColor,
        backgroundColor: Colors.transparent,
        index: currentScreen,
        height: 75,
        items: List.generate(_icons.length, (index) {
          return Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                _icons[index],
                if (!isTablet) ...[
                  Text(
                    _labels[index],
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: isTablet ? 11.sp : 9.sp,
                    ),
                  ),
                ],
              ],
            ),
          );
        }),
        onTap: (index) {
          setState(() {
            currentScreen = index;
          });
          _pageController.jumpToPage(index);
          log('Current selected index: $index');
        },
      ),
    );
  }
}
