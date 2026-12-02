import 'package:flutter/material.dart';

class TruckTypeThumbnail extends StatelessWidget {
  const TruckTypeThumbnail({super.key, required this.url});

  final String? url;

  @override
  Widget build(BuildContext context) {
    final source = url;
    const placeholder = Icon(Icons.local_shipping_outlined, size: 20);
    return SizedBox(
      width: 44,
      height: 30,
      child: source == null || source.isEmpty
          ? placeholder
          : ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: Image.network(
                source,
                fit: BoxFit.cover,
                excludeFromSemantics: true,
                errorBuilder: (_, _, _) => placeholder,
              ),
            ),
    );
  }
}
