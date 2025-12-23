import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:shimmer/shimmer.dart';
import 'package:vegesea/cubits/banners_cubit/banners_cubit.dart';

class SlidingItem extends StatefulWidget {
  const SlidingItem({super.key});

  @override
  State<SlidingItem> createState() => _SlidingItemState();
}

class _SlidingItemState extends State<SlidingItem> {
  final ScrollController _scrollController = ScrollController();
  bool _scrolling = true;

  @override
  void initState() {
    super.initState();
    context.read<BannersCubit>().getBanners();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _startScrolling();
    });
  }

  void _startScrolling() async {
    while (_scrolling) {
      if (_scrollController.hasClients) {
        if (_scrollController.position.atEdge) {
          if (_scrollController.position.pixels == 0) {
            await _scrollToEnd();
          } else {
            await _scrollToStart();
          }
        } else {
          await _scrollToEnd();
        }
      }
      await Future.delayed(const Duration(seconds: 1));
    }
  }

  Future<void> _scrollToEnd() async {
    if (_scrollController.hasClients) {
      await _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(seconds: 5),
        curve: Curves.linear,
      );
    }
  }

  Future<void> _scrollToStart() async {
    if (_scrollController.hasClients) {
      await _scrollController.animateTo(
        0,
        duration: const Duration(seconds: 5),
        curve: Curves.linear,
      );
    }
  }

  @override
  void dispose() {
    _scrolling = false;
    _scrollController.dispose();
    super.dispose();
  }

  Widget _buildBannerItem(String imageUrl, {bool isAsset = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: SizedBox(
        width: 320.w,
        height: 200.h,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(15),
          child: isAsset
              ? Image.asset(
                  imageUrl,
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) {
                    return Container(
                      color: Colors.grey[300],
                      child: const Icon(Icons.error),
                    );
                  },
                )
              : CachedNetworkImage(
                  imageUrl: imageUrl,
                  fit: BoxFit.cover,
                  placeholder: (context, url) => Container(
                    color: Colors.grey[300],
                    child: const Center(
                      child: CircularProgressIndicator(),
                    ),
                  ),
                  errorWidget: (context, url, error) {
                    return Container(
                      color: Colors.grey[300],
                      child: const Icon(Icons.error),
                    );
                  },
                ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<BannersCubit, BannersState>(
      builder: (context, state) {
        final cubit = context.read<BannersCubit>();

        if (state is BannersLoading) {
          return Shimmer.fromColors(
            baseColor: Colors.grey[300]!,
            highlightColor: Colors.grey[100]!,
            child: SizedBox(
              height: 200.h,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                itemCount: 3,
                itemBuilder: (context, index) {
                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    child: Container(
                      width: 320.w,
                      height: 200.h,
                      decoration: BoxDecoration(
                        color: Colors.grey[300],
                        borderRadius: BorderRadius.circular(15),
                      ),
                    ),
                  );
                },
              ),
            ),
          );
        } else if (state is BannersSuccess) {
          final banners = state.bannersModel.data;

          // ✅ تحقق من وجود بيانات
          if (banners == null || banners.isEmpty) {
            return _buildStaticBanners();
          }

          return SizedBox(
            height: 200.h,
            child: ListView.builder(
              controller: _scrollController,
              padding: const EdgeInsets.symmetric(vertical: 8),
              scrollDirection: Axis.horizontal,
              itemCount: banners.length, // ✅ استخدم طول الـ banners الحقيقي
              itemBuilder: (context, index) {
                return _buildBannerItem(
                  banners[index].photo ?? "",
                );
              },
            ),
          );
        } else if (state is BannersFailure) {
          // Check cached banners
          if (cubit.cachedBanners?.data?.isNotEmpty == true) {
            final cachedBanners = cubit.cachedBanners!.data!;
            return SizedBox(
              height: 200.h,
              child: ListView.builder(
                controller: _scrollController,
                padding: const EdgeInsets.symmetric(vertical: 8),
                scrollDirection: Axis.horizontal,
                itemCount: cachedBanners.length,
                itemBuilder: (context, index) {
                  return _buildBannerItem(
                    cachedBanners[index].photo ?? "",
                  );
                },
              ),
            );
          } else {
            return _buildStaticBanners();
          }
        }

        return const SizedBox.shrink();
      },
    );
  }

  Widget _buildStaticBanners() {
    final List<String> staticBanners = [
      "assets/images/banner1.png",
      "assets/images/banner2.png",
      "assets/images/banner3.png",
      "assets/images/banner4.png",
    ];

    return SizedBox(
      height: 200.h,
      child: ListView.builder(
        controller: _scrollController,
        padding: const EdgeInsets.symmetric(vertical: 8),
        scrollDirection: Axis.horizontal,
        itemCount: staticBanners.length,
        itemBuilder: (context, index) {
          return _buildBannerItem(
            staticBanners[index],
            isAsset: true,
          );
        },
      ),
    );
  }
}
