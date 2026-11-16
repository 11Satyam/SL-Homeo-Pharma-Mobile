import 'package:flutter/material.dart';

class ProductThumb extends StatelessWidget {
  const ProductThumb({super.key, this.imageUrl, this.size = 48});

  final String? imageUrl;
  final double size;

  @override
  Widget build(BuildContext context) {
    final url = imageUrl?.trim() ?? '';
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: Container(
        width: size,
        height: size,
        color: const Color(0xFFE8F5E9),
        child: url.isEmpty
            ? const Icon(Icons.medication_outlined, color: Color(0xFF2E7D32))
            : Image.network(
                url,
                width: size,
                height: size,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => const Icon(
                  Icons.medication_outlined,
                  color: Color(0xFF2E7D32),
                ),
              ),
      ),
    );
  }
}
