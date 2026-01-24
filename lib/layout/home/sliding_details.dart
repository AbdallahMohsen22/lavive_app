import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:vegesea/models/banners_model.dart' as banner_model;
import 'package:vegesea/shared/shared/components/components.dart';

class SlidingDetails extends StatelessWidget {
  final banner_model.Data banner;

  const SlidingDetails({super.key, required this.banner});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: 400.h,
            pinned: true,
            backgroundColor: Colors.white,
            leading: IconButton(
              onPressed: () => Navigator.pop(context),
              icon: const Icon(Icons.arrow_back_ios_new),
            ),
            flexibleSpace: FlexibleSpaceBar(
              background: Hero(
                tag: 'banner_${banner.id}',
                child: CachedNetworkImage(
                  imageUrl: banner.photo ?? "",
                  fit: BoxFit.contain,
                  placeholder: (context, url) =>
                      Container(color: Colors.grey[200]),
                  errorWidget: (context, url, error) => const Icon(Icons.error),
                ),
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.all(20.w),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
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
                      const Spacer(),
                      Text(
                        banner.createdAt?.split('T')[0] ?? "",
                        style: GoogleFonts.poppins(
                          color: Colors.grey,
                          fontSize: 12.sp,
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 20.h),
                  Text(
                    banner.myTitle ?? banner.titleEn ?? "",
                    style: GoogleFonts.poppins(
                      fontSize: 24.sp,
                      fontWeight: FontWeight.bold,
                      color: Colors.black,
                    ),
                  ),
                  SizedBox(height: 15.h),
                  Container(
                    height: 2.h,
                    width: 50.w,
                    color: kMainColor,
                  ),
                  SizedBox(height: 20.h),
                  Text(
                    banner.myDescription ??
                        banner.descriptionEn ??
                        "No description available",
                    style: GoogleFonts.poppins(
                      fontSize: 16.sp,
                      color: Colors.grey[700],
                      height: 1.6,
                    ),
                  ),
                  SizedBox(height: 40.h),
                  if (banner.link != null && banner.link.toString().isNotEmpty)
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
                          showSnackBarMessage(context, "Invalid link format",
                              Colors.red, Icons.error);
                        }
                      },
                      text: "View More",
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
