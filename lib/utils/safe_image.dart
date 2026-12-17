import 'dart:io';
import 'package:flutter/material.dart';

ImageProvider? resolveSafeImageProvider(String? path) {
  if (path == null || path.trim().isEmpty) return null;
  final clean = path.trim();
  if (clean.startsWith('http://') || clean.startsWith('https://')) {
    return NetworkImage(clean);
  }
  if (clean.startsWith('assets/')) {
    return AssetImage(clean);
  }
  final file = File(clean);
  if (file.existsSync()) {
    return FileImage(file);
  }
  return null;
}

Widget buildSafeImage(
  String? path, {
  double? width,
  double? height,
  BoxFit fit = BoxFit.cover,
  Widget? fallback,
}) {
  final Widget placeholder = fallback ??
      Container(
        width: width,
        height: height,
        color: const Color(0xFFF1F5F9),
        alignment: Alignment.center,
        child: const Icon(
          Icons.image_outlined,
          color: Color(0xFF94A3B8),
          size: 36,
        ),
      );

  if (path == null || path.trim().isEmpty) {
    return placeholder;
  }

  final clean = path.trim();
  if (clean.startsWith('http://') || clean.startsWith('https://')) {
    return Image.network(
      clean,
      width: width,
      height: height,
      fit: fit,
      errorBuilder: (_, __, ___) => placeholder,
    );
  }

  if (clean.startsWith('assets/')) {
    return Image.asset(
      clean,
      width: width,
      height: height,
      fit: fit,
      errorBuilder: (_, __, ___) => placeholder,
    );
  }

  final file = File(clean);
  if (file.existsSync()) {
    return Image.file(
      file,
      width: width,
      height: height,
      fit: fit,
      errorBuilder: (_, __, ___) => placeholder,
    );
  }

  return placeholder;
}
