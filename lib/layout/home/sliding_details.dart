import 'dart:developer';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/svg.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:vegesea/models/banners_model.dart' as banner_model;
import 'package:vegesea/shared/shared/app_localization.dart';
import 'package:vegesea/shared/shared/components/components.dart';
import 'package:vegesea/shared/shared/helper/quantity_provider.dart';

class SlidingDetails extends StatelessWidget {
  final banner_model.Data banner;

  const SlidingDetails({super.key, required this.banner});

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final quantityProvider = Provider.of<QuantityProvider>(context);
    double quantity = quantityProvider.getQuantity(banner.id.toString());

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          onPressed: () {
            Navigator.pop(context);
          },
          icon: Icon(
            Icons.arrow_back_ios_new,
            size: size.width * 0.1,
          ),
        ),
      ),
      body: Padding(
        padding: EdgeInsets.symmetric(horizontal: size.width * 0.04),
        child: SingleChildScrollView(
          child: Column(
            children: [
              SizedBox(height: size.height * 0.02),
              Container(
                //height: size.height * 0.4,
                width: double.infinity,
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.grey.shade200),
                ),
                child: Hero(
                  tag: 'banner_${banner.id}',
                  child: CachedNetworkImage(
                    imageUrl: banner.photo ?? "",
                    fit: BoxFit.contain,
                    errorWidget: (context, url, error) {
                      return const Icon(Icons.error);
                    },
                    placeholder: (context, url) =>
                        Container(color: Colors.grey[200]),
                  ),
                ),
              ),
              /*Center(
                child: Container(
                  width: double.infinity,
                  padding: EdgeInsets.all(size.width * 0.055),
                  decoration: const BoxDecoration(
                      borderRadius: BorderRadius.only(
                          topLeft: Radius.circular(22),
                          topRight: Radius.circular(22))),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Container(
                            padding: EdgeInsets.symmetric(
                                horizontal: 12.w, vertical: 6.h),
                            decoration: BoxDecoration(
                              color: kMainColor.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              "Promotion",
                              style: GoogleFonts.poppins(
                                color: kMainColor,
                                fontWeight: FontWeight.bold,
                                fontSize: 12.sp,
                              ),
                            ),
                          ),
                          Text(
                            banner.createdAt?.split('T')[0] ?? "",
                            style: GoogleFonts.poppins(
                              color: Colors.grey,
                              fontSize: 12.sp,
                            ),
                          ),
                        ],
                      ),
                      SizedBox(height: size.height * 0.02),
                      Text(
                        banner.myTitle ?? banner.titleEn ?? "",
                        style: TextStyle(
                            fontSize: size.width * 0.05,
                            fontWeight: FontWeight.w500),
                      ),
                      SizedBox(height: size.height * 0.007),
                      Text(
                        banner.myDescription ??
                            banner.descriptionEn ??
                            "No description available",
                        style: TextStyle(fontSize: size.width * 0.035),
                      ),
                      SizedBox(height: size.height * 0.04),
                      if (banner.link != null &&
                          banner.link.toString().isNotEmpty)
                        defaultButton(
                          function: () async {
                            final Uri url = Uri.parse(banner.link.toString());
                            try {
                              if (await canLaunchUrl(url)) {
                                await launchUrl(url,
                                    mode: LaunchMode.externalApplication);
                              } else {
                                showSnackBarMessage(
                                    context,
                                    "Could not launch link",
                                    Colors.red,
                                    Icons.error);
                              }
                            } catch (e) {
                              showSnackBarMessage(
                                  context,
                                  "Invalid link format",
                                  Colors.red,
                                  Icons.error);
                            }
                          },
                          text: "View More",
                          textColor: Colors.white,
                        ),
                    ],
                  ),
                ),
              ),*/
              Center(
                child: Container(
                  width: double.infinity,
                  padding: EdgeInsets.all(size.width * 0.055),
                  decoration: const BoxDecoration(
                      borderRadius: BorderRadius.only(
                          topLeft: Radius.circular(22),
                          topRight: Radius.circular(22))),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        banner.titleEn ?? "",
                        style: TextStyle(
                            fontSize: size.width * 0.05,
                            fontWeight: FontWeight.w500),
                      ),
                      SizedBox(height: size.height * 0.007),
                      Text(
                        banner.descriptionEn ?? "",
                        style: TextStyle(fontSize: size.width * 0.035),
                      ),
                      SizedBox(height: size.height * 0.015),
                      Row(
                        children: [
                          Row(
                            children: [
                              SvgPicture.asset('assets/images/star.svg'),
                              Text(
                                '   5 (89 reviews)',
                                style: TextStyle(
                                    fontSize: size.width * 0.035,
                                    fontWeight: FontWeight.bold),
                              ),
                            ],
                          ),
                          SizedBox(width: size.width * 0.12),
                          // Row(
                          //   children: [
                          //     SvgPicture.asset('assets/images/van.svg'),
                          //     Text(
                          //       AppLocalizations.of(context)
                          //           .translate("free delivery"),
                          //       style: TextStyle(
                          //           color: Colors.green,
                          //           fontWeight: FontWeight.bold,
                          //           fontSize: size.width * 0.035),
                          //     )
                          //   ],
                          // ),
                        ],
                      ),
                      SizedBox(height: size.height * 0.02),
                      Text(
                        AppLocalizations.of(context).translate("price"),
                        style: TextStyle(fontSize: size.width * 0.04),
                      ),
                      SizedBox(height: size.height * 0.012),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            (banner.id ?? 0) > 0
                                ? Icons.check_circle
                                : Icons.cancel,
                            color: (banner.id ?? 0) > 0
                                ? Colors.green
                                : Colors.red,
                          ),
                          SizedBox(width: size.width * 0.01),
                          Text(
                            (banner.id ?? 0) > 0
                                ? '${AppLocalizations.of(context).translate("In Stock")}: ${banner.id}'
                                : AppLocalizations.of(context)
                                    .translate("Out of Stock"),
                            style: TextStyle(
                              color: (banner.id ?? 0) > 0
                                  ? Colors.green
                                  : Colors.red,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(
                        height: 10,
                      ),
                      defaultButton(
                        icon: Icon(
                          size: size.width * 0.065,
                          Icons.shopping_cart,
                          color: Colors.white,
                        ),
                        function: (banner.id ?? 0) <= 0
                            ? () {
                                showSnackBarMessage(
                                    context,
                                    AppLocalizations.of(context).translate(
                                        "This product is out of stock"),
                                    Colors.red,
                                    Icons.cancel);
                              }
                            : () {
                                if (quantity > (banner.id ?? 0)) {
                                  showSnackBarMessage(
                                      context,
                                      '${AppLocalizations.of(context).translate("Only")} ${banner.id} ${AppLocalizations.of(context).translate("available")}',
                                      Colors.red,
                                      Icons.cancel);

                                  return;
                                }
                                //addToCart(product, quantity, isPackaging: isPackaging.toString());
                                log("quantity==>>>$quantity");
                                log("banner.{id}==>>>${banner.id}");
                              },
                        text: (banner.id ?? 0) <= 0
                            ? AppLocalizations.of(context)
                                .translate("Out of Stock")
                            : AppLocalizations.of(context)
                                .translate("add to cart"),
                        textColor:
                            (banner.id ?? 0) <= 0 ? Colors.grey : Colors.white,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
