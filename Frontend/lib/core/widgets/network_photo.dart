import 'package:flutter/material.dart';

/// Shows a network image with a graceful fallback when the URL is missing or
/// fails to load. Used for profile pictures and cover photos that come from
/// the backend.
class NetworkPhoto extends StatelessWidget {
  final String? url;
  final Widget fallback;
  final BoxFit fit;
  final BorderRadius? borderRadius;
  final bool circle;

  const NetworkPhoto({
    super.key,
    required this.url,
    required this.fallback,
    this.fit = BoxFit.cover,
    this.borderRadius,
    this.circle = false,
  });

  @override
  Widget build(BuildContext context) {
    final source = (url ?? '').trim();
    final Widget image = source.isEmpty
        ? fallback
        : Image.network(
            source,
            fit: fit,
            width: double.infinity,
            height: double.infinity,
            errorBuilder: (_, _, _) => fallback,
            loadingBuilder: (context, child, progress) {
              if (progress == null) return child;
              return fallback;
            },
          );

    if (circle) return ClipOval(child: image);
    if (borderRadius != null) {
      return ClipRRect(borderRadius: borderRadius!, child: image);
    }
    return image;
  }
}
