import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

class StationCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final String price;
  final String? secondaryPrice;
  final Color color;
  final Color accentColor;
  final String? logoAsset;

  const StationCard({
    super.key,
    required this.title,
    required this.subtitle,
    required this.price,
    this.secondaryPrice,
    required this.color,
    required this.accentColor,
    this.logoAsset,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      borderRadius: BorderRadius.circular(24),
      elevation: 12,
      color: color,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(24),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontFamily: 'Chakra Petch',
                      color: accentColor,
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      fontFamily: 'Chakra Petch',
                      color: Colors.white70,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          price,
                          overflow: TextOverflow.visible,
                          style: TextStyle(
                            fontFamily: 'Chakra Petch',
                            color: accentColor,
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          secondaryPrice ?? '',
                          overflow: TextOverflow.visible,
                          style: TextStyle(
                            fontFamily: 'Chakra Petch',
                            color: accentColor,
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 16),
            SizedBox(
              width: 100,
              height: 100,
              child: logoAsset!.toLowerCase().endsWith('.svg')
                  ? SvgPicture.asset(
                      logoAsset!,
                      fit: BoxFit.contain,
                      placeholderBuilder: (context) => Container(
                        decoration: BoxDecoration(
                          color: Colors.white10,
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    )
                  : Image.asset(logoAsset!, fit: BoxFit.contain),
            ),
          ],
        ),
      ),
    );
  }
}
