import 'package:flutter/material.dart';

class SabiTaxBrandSizes {
  const SabiTaxBrandSizes._();

  static const double iconCompact = 16;
  static const double fullLandingHeader = 38;
  static const double fullSidebarHeader = 46;
  static const double fullMobileMenu = 56;
}

class SabiTaxIconLogo extends StatelessWidget {
  const SabiTaxIconLogo({super.key, this.size = 32});
  final double size;

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      'assets/SabiTax.webp',
      width: size,
      height: size,
      fit: BoxFit.contain,
      errorBuilder: (_, __, ___) => const Icon(Icons.shield_outlined),
    );
  }
}

class SabiTaxFullLogo extends StatelessWidget {
  const SabiTaxFullLogo({super.key, this.height = 52});
  final double height;

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      'assets/SabiTax1.webp',
      height: height,
      fit: BoxFit.contain,
      errorBuilder: (_, __, ___) => Text(
        'SabiTax',
        style: TextStyle(
          fontSize: height * 0.42,
          fontWeight: FontWeight.w600,
          letterSpacing: -0.2,
          color: const Color(0xFF1F3570),
        ),
      ),
    );
  }
}

class SabiTaxWordmark extends StatelessWidget {
  const SabiTaxWordmark({super.key, this.fontSize = 28});
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    return RichText(
      text: TextSpan(
        style: TextStyle(
          fontSize: fontSize,
          fontWeight: FontWeight.w600,
          letterSpacing: -0.2,
        ),
        children: [
          const TextSpan(text: 'Sab', style: TextStyle(color: Color(0xFF1F3570))),
          WidgetSpan(
            alignment: PlaceholderAlignment.baseline,
            baseline: TextBaseline.alphabetic,
            child: _AccentI(fontSize: fontSize),
          ),
          TextSpan(text: 'Tax', style: TextStyle(color: Color(0xFF2F8E46))),
        ],
      ),
    );
  }
}

class _AccentI extends StatelessWidget {
  const _AccentI({required this.fontSize});

  final double fontSize;

  @override
  Widget build(BuildContext context) {
    final dotSize = fontSize * 0.22;
    final stemHeight = fontSize * 0.66;
    final stemWidth = fontSize * 0.12;

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: fontSize * 0.01),
      child: SizedBox(
        width: stemWidth,
        height: fontSize,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            Container(
              width: dotSize,
              height: dotSize,
              decoration: const BoxDecoration(
                color: Color(0xFFF2B72F),
                shape: BoxShape.circle,
              ),
            ),
            SizedBox(height: fontSize * 0.06),
            Container(
              width: stemWidth,
              height: stemHeight,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(stemWidth),
                color: const Color(0xFF1F3570),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
