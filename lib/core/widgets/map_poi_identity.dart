import 'package:wayflo_mobile/app/theme/wayflo_dash_tokens.dart';
import 'package:flutter/material.dart';
import 'package:wayflo_mobile/app/theme/map_experience_theme.dart';

/// Exact aliases only: a partial name must never acquire another brand's logo.
String? mapBrandAsset(String name) {
  final key = name.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');
  const brands = {
    'adidas': 'adidas',
    'apple': 'apple',
    'apple store': 'apple',
    'coach': 'coach',
    'h&m': 'hm',
    'hm': 'hm',
    "levi's": 'levis',
    'levis': 'levis',
    'massimo dutti': 'massimodutti',
    'nike': 'nike',
    'the north face': 'northface',
    'pull&bear': 'pullbear',
    'pull & bear': 'pullbear',
    'sephora': 'sephora',
    'uniqlo': 'uniqlo',
    'zara': 'zara',
  };
  final file = brands[key];
  return file == null ? null : 'assets/images/brands/$file.png';
}

class MapPoiIdentity extends StatelessWidget {
  const MapPoiIdentity({super.key, required this.name, this.size = 48});
  final String name;
  final double size;
  @override
  Widget build(BuildContext context) {
    final asset = mapBrandAsset(name);
    return ExcludeSemantics(
      child: Container(
        width: size,
        height: size,
        padding: const EdgeInsets.all(8),
        decoration: const BoxDecoration(
          color: WayFloTokens.bgPrimary,
          borderRadius: MapGeometry.control,
        ),
        child: asset == null
            ? const Icon(
                Icons.storefront_outlined,
                color: WayFloTokens.actionBlue,
                size: 24,
              )
            : Image.asset(
                asset,
                fit: BoxFit.contain,
                cacheWidth: 144,
                errorBuilder: (_, _, _) => const Icon(
                  Icons.storefront_outlined,
                  color: WayFloTokens.actionBlue,
                ),
              ),
      ),
    );
  }
}
