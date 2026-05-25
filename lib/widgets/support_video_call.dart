import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../theme/finesse_brand.dart';

/// Join link from a support chat message (Jitsi or legacy Zoom).
String? extractVideoCallUrl(String body) {
  final match = RegExp(
    r'https?://[^\s]+',
    caseSensitive: false,
  ).allMatches(body).map((m) => m.group(0)!);

  for (final url in match) {
    final lower = url.toLowerCase();
    if (lower.contains('meet.jit.si') ||
        lower.contains('8x8.vc') ||
        lower.contains('zoom.us/')) {
      return url;
    }
  }
  return null;
}

bool messageHasVideoCallLink(String body) => extractVideoCallUrl(body) != null;

Future<bool> launchVideoCallUrl(String url) async {
  final uri = Uri.tryParse(url);
  if (uri == null) return false;
  return launchUrl(uri, mode: LaunchMode.externalApplication);
}

class SupportVideoCallButton extends StatelessWidget {
  final bool loading;
  final bool enabled;
  final VoidCallback onPressed;

  const SupportVideoCallButton({
    super.key,
    required this.onPressed,
    this.loading = false,
    this.enabled = true,
  });

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: 'Video call',
      onPressed: !enabled || loading ? null : onPressed,
      icon: loading
          ? const SizedBox(
              width: 22,
              height: 22,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : const Icon(Icons.videocam_rounded),
      style: IconButton.styleFrom(
        foregroundColor: FinesseBrand.accent,
        backgroundColor: FinesseBrand.accent.withValues(alpha: 0.15),
      ),
    );
  }
}

class SupportVideoJoinChip extends StatelessWidget {
  final String joinUrl;

  const SupportVideoJoinChip({super.key, required this.joinUrl});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: FilledButton.icon(
        onPressed: () => launchVideoCallUrl(joinUrl),
        icon: const Icon(Icons.videocam_rounded, size: 18),
        label: const Text('Join video call'),
        style: FilledButton.styleFrom(
          backgroundColor: FinesseBrand.tealDeep,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12),
        ),
      ),
    );
  }
}

void showVideoCallSnackBar(BuildContext context, {required bool reused}) {
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text(reused ? 'Rejoining video room…' : 'Opening video call…'),
      behavior: SnackBarBehavior.floating,
      backgroundColor: FinesseBrand.tealDeep,
    ),
  );
}
