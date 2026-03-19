import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

class UniversityImage extends StatelessWidget {
  final String imageUrl;
  final double height;

  const UniversityImage({
    super.key,
    required this.imageUrl,
    required this.height,
  });

  @override
  Widget build(BuildContext context) {
    final url = imageUrl.trim().isEmpty
        ? AppTheme.fallbackUniversityImage
        : imageUrl;
    return CachedNetworkImage(
      imageUrl: url,
      height: height,
      width: double.infinity,
      fit: BoxFit.cover,
      placeholder: (context, _) => Container(
        height: height,
        width: double.infinity,
        color: Colors.grey.shade300,
      ),
      errorWidget: (context, _, _) => Image.network(
        AppTheme.fallbackUniversityImage,
        height: height,
        width: double.infinity,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => Container(
          height: height,
          color: AppTheme.primary.withValues(alpha: 0.08),
          alignment: Alignment.center,
          child: const Icon(Icons.school, size: 40),
        ),
      ),
    );
  }
}
