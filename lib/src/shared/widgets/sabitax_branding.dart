import 'package:flutter/material.dart';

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
      errorBuilder: (_, __, ___) => const Text('SabiTax'),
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
          fontWeight: FontWeight.w700,
          letterSpacing: -0.2,
        ),
        children: const [
          TextSpan(text: 'Sabi', style: TextStyle(color: Color(0xFF1F3570))),
          TextSpan(text: 'Tax', style: TextStyle(color: Color(0xFF2F8E46))),
        ],
      ),
    );
  }
}
