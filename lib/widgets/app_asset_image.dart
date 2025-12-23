import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

class AppAssetImage extends Image {
  AppAssetImage({
    String? path = "",
    double? width = double.infinity,
    double? height = double.infinity,
    Color? color,
  }) : super(
    image: AssetImage(path!),
    width: width,
    height: height,
    color: color != null ? color : null,
  );
}
