import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../services/fitness_content_service.dart';
import '../theme/finesse_brand.dart';
import '../theme/finesse_theme.dart';
import '../widgets/finesse_screen_chrome.dart';

class ExerciseDetailScreen extends StatefulWidget {
  final String token;
  final int exerciseId;

  const ExerciseDetailScreen({
    super.key,
    required this.token,
    required this.exerciseId,
  });

  @override
  State<ExerciseDetailScreen> createState() => _ExerciseDetailScreenState();
}

class _ExerciseDetailScreenState extends State<ExerciseDetailScreen> {
  Map<String, dynamic>? _data;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    final m = await FitnessContentService.fetchExercise(
      widget.token,
      widget.exerciseId,
    );
    if (!mounted) return;
    if (m == null) {
      setState(() {
        _loading = false;
        _error = "Could not load exercise.";
      });
      return;
    }
    setState(() {
      _data = m;
      _loading = false;
    });
  }

  Future<void> _openVideo() async {
    final raw = _data?["video_url"]?.toString();
    if (raw == null || raw.isEmpty) return;
    final u = Uri.tryParse(raw);
    if (u == null ||
        !(u.hasScheme && (u.scheme == 'http' || u.scheme == 'https'))) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Video link is not valid.")),
        );
      }
      return;
    }
    final ok = await launchUrl(u, mode: LaunchMode.externalApplication);
    if (!ok && mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text("Could not open the link.")));
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      backgroundColor: FinesseTheme.pageCanvas(context),
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: 168,
            pinned: true,
            backgroundColor: Colors.transparent,
            surfaceTintColor: Colors.transparent,
            foregroundColor: Colors.white,
            flexibleSpace: FlexibleSpaceBar(
              title: Text(
                _data?["name"]?.toString() ?? "Exercise",
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 16,
                  shadows: [Shadow(color: Colors.black54, blurRadius: 8)],
                ),
              ),
              background: Container(
                decoration: FinesseScreenChrome.heroAppBarDecoration(context),
                alignment: Alignment.bottomLeft,
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 52),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: const Icon(
                        Icons.fitness_center_rounded,
                        color: Colors.white,
                        size: 32,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (_loading)
            const SliverFillRemaining(
              child: Center(child: CircularProgressIndicator()),
            )
          else if (_error != null)
            SliverFillRemaining(
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(_error!, style: TextStyle(color: scheme.error)),
                    const SizedBox(height: 12),
                    FilledButton(onPressed: _load, child: const Text("Retry")),
                  ],
                ),
              ),
            )
          else
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
              sliver: SliverList(
                delegate: SliverChildListDelegate([
                  _InfoCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _row(
                          Icons.track_changes_outlined,
                          "Target muscle",
                          _data?["target_muscle"]?.toString() ?? "—",
                          scheme,
                        ),
                        const Divider(height: 28),
                        _row(
                          Icons.speed_rounded,
                          "Difficulty",
                          _data?["difficulty"]?.toString() ?? "—",
                          scheme,
                        ),
                        const Divider(height: 28),
                        _row(
                          Icons.repeat_rounded,
                          "Sets / reps",
                          _setsRepsLine(_data),
                          scheme,
                        ),
                        const Divider(height: 28),
                        _row(
                          Icons.timer_outlined,
                          "Est. duration",
                          "${_data?["duration_minutes"] ?? "—"} min",
                          scheme,
                        ),
                      ],
                    ),
                  ),
                  if ((_data?["description"]?.toString() ?? "").isNotEmpty) ...[
                    const SizedBox(height: 14),
                    _InfoCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            "How to",
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 15,
                              color: scheme.onSurface,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            _data!["description"].toString(),
                            style: TextStyle(
                              height: 1.45,
                              color: scheme.onSurface.withValues(alpha: 0.8),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  if ((_data?["equipment"]?.toString() ?? "").isNotEmpty) ...[
                    const SizedBox(height: 14),
                    _InfoCard(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(
                            Icons.sports_handball_outlined,
                            color: FinesseBrand.accent,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              _data!["equipment"].toString(),
                              style: TextStyle(
                                color: scheme.onSurface.withValues(alpha: 0.85),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: FinesseBrand.slate,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      onPressed: (_data?["video_url"]?.toString() ?? "").isEmpty
                          ? null
                          : _openVideo,
                      icon: const Icon(Icons.play_circle_fill_rounded),
                      label: Text(
                        (_data?["video_url"]?.toString() ?? "").isEmpty
                            ? "No video linked"
                            : "Watch video",
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ),
                ]),
              ),
            ),
        ],
      ),
    );
  }

  static String _setsRepsLine(Map<String, dynamic>? d) {
    if (d == null) return "—";
    final s = d["sets"];
    final r = d["reps"];
    final sn = s is num ? s.toInt() : int.tryParse(s?.toString() ?? "");
    final rn = r is num ? r.toInt() : int.tryParse(r?.toString() ?? "");
    if (sn != null && rn != null) return "$sn × $rn";
    if (sn != null) return "$sn sets";
    if (rn != null) return "$rn reps";
    return "—";
  }

  static Widget _row(
    IconData icon,
    String label,
    String value,
    ColorScheme scheme,
  ) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 22, color: FinesseBrand.accent),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: scheme.onSurface.withValues(alpha: 0.55),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                value,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: scheme.onSurface,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _InfoCard extends StatelessWidget {
  final Widget child;

  const _InfoCard({required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Theme.of(
          context,
        ).colorScheme.surfaceContainerHighest.withValues(alpha: 0.35),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: Theme.of(context).dividerColor.withValues(alpha: 0.2),
        ),
      ),
      child: child,
    );
  }
}
