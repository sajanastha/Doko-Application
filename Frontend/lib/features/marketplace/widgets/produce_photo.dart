import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';
import '../models/produce_model.dart';

class ProducePhoto extends StatelessWidget {
  final ProduceModel produce;
  final double? width;
  final double? height;
  final BoxFit fit;
  final double iconSize;

  const ProducePhoto({
    super.key,
    required this.produce,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
    this.iconSize = 30,
  });

  @override
  Widget build(BuildContext context) {
    final fallback = Container(
      width: width,
      height: height,
      color: AppColors.surfaceMuted,
      child: Icon(
        Icons.eco_outlined,
        color: AppColors.primaryLight,
        size: iconSize,
      ),
    );

    final imageUrl = produce.imageUrl;
    if (imageUrl != null) {
      return Image.network(
        imageUrl,
        width: width,
        height: height,
        fit: fit,
        loadingBuilder: (context, child, progress) {
          if (progress == null) return child;
          return Container(
            width: width,
            height: height,
            color: AppColors.surfaceMuted,
            alignment: Alignment.center,
            child: const SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: AppColors.primaryLight,
              ),
            ),
          );
        },
        errorBuilder: (_, _, _) => fallback,
      );
    }

    if (produce.imageAsset.isNotEmpty) {
      return Image.asset(
        produce.imageAsset,
        width: width,
        height: height,
        fit: fit,
        errorBuilder: (_, _, _) => fallback,
      );
    }

    return fallback;
  }
}
