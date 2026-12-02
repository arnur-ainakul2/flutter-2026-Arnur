import 'package:flutter/material.dart';

/// A 56x40 flag with a neutral placeholder for a missing or broken image.
class FlagThumb extends StatelessWidget {
  const FlagThumb({super.key, required this.url, required this.alt});

  final String url;
  final String alt;

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(6),
    child: SizedBox(
      width: 56,
      height: 40,
      child: url.isEmpty
          ? const ColoredBox(color: Colors.black12)
          : Image.network(
              url,
              fit: BoxFit.cover,
              semanticLabel: alt,
              errorBuilder: (_, _, _) => const ColoredBox(
                color: Colors.black12,
                child: Icon(Icons.flag_outlined, size: 20),
              ),
            ),
    ),
  );
}
