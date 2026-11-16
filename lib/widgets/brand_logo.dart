import 'package:flutter/material.dart';

class BrandLogo extends StatelessWidget {
  final double size;
  const BrandLogo({super.key, this.size = 64});

  @override
  Widget build(BuildContext context) => Image.asset(
    'asset/images/slpharma-logo.png',
    width: size * 2.2,
    fit: BoxFit.contain,
  );
}
