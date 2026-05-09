import 'dart:convert';

import 'package:flutter/material.dart';

/// Decodes a `data:image/...;base64,...` or raw base64 string from [users.profile_image].
ImageProvider? profileImageProvider(String? raw) {
  if (raw == null || raw.isEmpty) return null;
  try {
    final idx = raw.indexOf(',');
    final b64 = idx >= 0 ? raw.substring(idx + 1) : raw;
    final bytes = base64Decode(b64.trim());
    if (bytes.isEmpty) return null;
    return MemoryImage(bytes);
  } catch (_) {
    return null;
  }
}

class ProfileAvatar extends StatelessWidget {
  final String? profileImageDataUrl;
  final double radius;
  final String letter;
  final Color? backgroundColor;
  final Color? foregroundColor;

  const ProfileAvatar({
    super.key,
    required this.profileImageDataUrl,
    required this.radius,
    required this.letter,
    this.backgroundColor,
    this.foregroundColor,
  });

  @override
  Widget build(BuildContext context) {
    final img = profileImageProvider(profileImageDataUrl);
    final bg = backgroundColor ?? const Color(0xFFEFFDF4);
    final fg = foregroundColor ?? const Color(0xFF166534);
    final ch = letter.isNotEmpty ? letter[0].toUpperCase() : "?";
    if (img != null) {
      return CircleAvatar(
        radius: radius,
        backgroundColor: bg,
        backgroundImage: img,
      );
    }
    return CircleAvatar(
      radius: radius,
      backgroundColor: bg,
      child: Text(
        ch,
        style: TextStyle(
          fontSize: radius * 0.78,
          fontWeight: FontWeight.w700,
          color: fg,
        ),
      ),
    );
  }
}
