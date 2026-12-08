import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Shows a photo from `assets/images/` found by file name only, so the file
/// extension (jpg, jpeg, png, webp) and upper/lower case do not matter.
///
/// [names] lists the accepted file names without extension, for example
/// `['shop_logo', 'logo']`. If no such file exists (or it cannot be decoded)
/// [fallback] is shown instead, so a missing photo never crashes the screen.
class AssetPhoto extends StatefulWidget {
  final List<String> names;
  final Widget fallback;
  final BoxFit fit;

  const AssetPhoto({
    super.key,
    required this.names,
    required this.fallback,
    this.fit = BoxFit.cover,
  });

  @override
  State<AssetPhoto> createState() => _AssetPhotoState();
}

class _AssetPhotoState extends State<AssetPhoto> {
  late final Future<String?> _path = _find();

  Future<String?> _find() async {
    try {
      final manifest = await AssetManifest.loadFromAssetBundle(rootBundle);
      const folder = 'assets/images/';
      final wanted = widget.names.map((n) => n.toLowerCase()).toList();
      for (final path in manifest.listAssets()) {
        if (!path.startsWith(folder)) continue;
        final file = path.substring(folder.length);
        if (file.contains('/')) continue;
        final dot = file.lastIndexOf('.');
        final stem = (dot == -1 ? file : file.substring(0, dot)).toLowerCase();
        if (wanted.contains(stem)) return path;
      }
    } catch (_) {
      // Fall through to the placeholder.
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<String?>(
      future: _path,
      builder: (context, snapshot) {
        final path = snapshot.data;
        if (path == null) return widget.fallback;
        return Image.asset(
          path,
          fit: widget.fit,
          width: double.infinity,
          height: double.infinity,
          errorBuilder: (_, __, ___) => widget.fallback,
        );
      },
    );
  }
}
