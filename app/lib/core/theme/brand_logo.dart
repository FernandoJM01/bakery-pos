import 'package:flutter/material.dart';

/// The Cowbread POS logo: gold mark on black, in a rounded square.
class BrandLogo extends StatelessWidget {
  const BrandLogo({super.key, this.size = 40, this.radius});

  static const asset = 'assets/brand/cowbread-logo.png';

  final double size;
  final double? radius;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius ?? size * 0.26),
      child: Image.asset(
        asset,
        width: size,
        height: size,
        fit: BoxFit.cover,
        filterQuality: FilterQuality.medium,
        // A missing asset (some tests) shows the dark square, not an error.
        errorBuilder: (context, error, stack) =>
            Container(width: size, height: size, color: Colors.black),
      ),
    );
  }
}
