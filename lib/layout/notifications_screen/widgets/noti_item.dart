import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shimmer/shimmer.dart';
import 'package:vegesea/cubits/notis_cubit/notis_cubit.dart';
import 'package:vegesea/layout/home/widgets/sub_categories_grid.dart';
import 'package:vegesea/layout/orders/order_detail_screen.dart';
import 'package:vegesea/layout/product_screen/product_screen.dart';
import 'package:vegesea/shared/shared/components/components.dart';
import 'package:vegesea/shared/shared/constants.dart';

class NotiItem extends StatefulWidget {
  const NotiItem({
    super.key,
  });

  @override
  State<NotiItem> createState() => _NotiItemState();
}

class _NotiItemState extends State<NotiItem> {
  @override
  void initState() {
    BlocProvider.of<NotisCubit>(context).getAllNotis();
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final screenHeight = MediaQuery.of(context).size.height;
    return BlocBuilder<NotisCubit, NotisState>(
      builder: (context, state) {
        if (state is GetNotisLoading) {
          return ListView.builder(
            itemCount: 10,
            itemBuilder: (context, index) {
              return Padding(
                padding: EdgeInsets.all(screenWidth * 0.025),
                child: Shimmer.fromColors(
                  baseColor: Colors.grey.shade300,
                  highlightColor: Colors.grey.shade100,
                  child: Row(
                    children: [
                      Container(
                        height: screenWidth * 0.26,
                        width: screenWidth * 0.26,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(16),
                          color: Colors.grey.shade300,
                        ),
                      ),
                      SizedBox(width: screenWidth * 0.025),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              height: screenHeight * 0.02,
                              width: screenWidth * 0.4,
                              color: Colors.grey.shade300,
                            ),
                            SizedBox(height: screenHeight * 0.01),
                            Container(
                              height: screenHeight * 0.02,
                              width: screenWidth * 0.2,
                              color: Colors.grey.shade300,
                            ),
                            SizedBox(height: screenHeight * 0.01),
                            Container(
                              height: screenHeight * 0.02,
                              width: screenWidth * 0.3,
                              color: Colors.grey.shade300,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        } else if (state is GetNotisSuccess) {
          final allNotis = state.allnotis.data!;
          return ListView.builder(
            itemCount: allNotis.length,
            itemBuilder: (context, index) {
              final productID = allNotis[index].productId;
              final categoryID = allNotis[index].categoryId;
              final orderID = allNotis[index].orderId;
              if (productID != null) {
                sharedPreferences!
                    .setInt("product_id_from_notis_screen", productID);
              }
              if (categoryID != null) {
                sharedPreferences!
                    .setInt("category_id_from_notis_screen", categoryID);
              }
              if (orderID != null) {
                sharedPreferences!
                    .setInt("order_id_from_notis_screen", orderID);
              }
              return GestureDetector(
                onTap: () {
                  if (productID != null) {
                    navigateTo(context, const ProductScreen());
                  } else if (categoryID != null) {
                    navigateTo(context, const SubCategoriesGrid());
                  } else if (orderID != null) {
                    navigateTo(context, const OrderDetailScreen());
                  }
                },
                child: Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    children: [
                      CachedNetworkImage(
                          errorWidget: (context, url, error) =>
                              const Icon(Icons.error),
                          imageUrl: allNotis[index].photo.toString()),
                      const SizedBox(
                        width: 32,
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            allNotis[index].title!,
                            style: const TextStyle(
                                fontWeight: FontWeight.bold, fontSize: 18),
                          ),
                          Text(
                            allNotis[index].body!,
                            style: const TextStyle(
                                color: Colors.grey,
                                fontWeight: FontWeight.bold),
                          ),
                          Text(
                            allNotis[index].createdAt!,
                          ),
                        ],
                      )
                    ],
                  ),
                ),
              );
            },
          );
        } else {
          return const Center(
            child: Text("No Notifications"),
          );
        }
      },
    );
  }
}
