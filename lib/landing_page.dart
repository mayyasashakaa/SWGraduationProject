import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'login_screen.dart';
import 'signup_screen.dart';

void main() => runApp(const FinesseApp());

class FinesseApp extends StatelessWidget {
  const FinesseApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Finesse',
    debugShowCheckedModeBanner: false,
    theme: ThemeData(scaffoldBackgroundColor: Colors.white, fontFamily: 'Sora'),
    home: const LandingPage(),
  );
}

// ── COLORS (Finesse original white/green) ──
class FC {
  static const bg = Color(0xFFFFFFFF);
  static const bgAlt = Color(0xFFF3F6FB);
  static const bgDark = Color(0xFF0F172A);
  static const bgDark2 = Color(0xFF1E293B);
  static const border = Color(0xFFE5E7EB);
  static const txtPri = Color(0xFF111827);
  static const txtSec = Color(0xFF374151);
  static const txtMuted = Color(0xFF6B7280);
  static const green = Color(0xFF22C55E);
  static const greenDark = Color(0xFF16A34A);
  static const greenLight = Color(0xFFDCFCE7);
  static const greenSoft = Color(0xFFF0FDF4);
}

// ── DYNAMIC LOG WIDGET ──
class DynamicLogWidget extends StatefulWidget {
  const DynamicLogWidget({super.key});
  @override
  State<DynamicLogWidget> createState() => _DynamicLogWidgetState();
}

class _DynamicLogWidgetState extends State<DynamicLogWidget> {
  final List<Map<String, dynamic>> _logs = [];
  Timer? _timer;
  final _rand = Random();

  String _randomIP() =>
      '${_rand.nextInt(255)}.${_rand.nextInt(255)}.${_rand.nextInt(255)}.${_rand.nextInt(255)}';

  Map<String, dynamic> _randomLog() {
    final ip = _randomIP();
    final msgs = [
      {'text': '[OK  ] Workout logged for user $ip', 'color': FC.green},
      {
        'text': '[INFO] Meal plan generated for $ip',
        'color': const Color(0xFF3B82F6),
      },
      {
        'text': '[WARN] Goal deviation detected: $ip',
        'color': const Color(0xFFF59E0B),
      },
      {'text': '[DATA] Progress updated for user $ip', 'color': FC.txtMuted},
    ];
    return msgs[_rand.nextInt(msgs.length)];
  }

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(milliseconds: 1500), (_) {
      if (!mounted) return;
      setState(() {
        _logs.insert(0, _randomLog());
        if (_logs.length > 4) _logs.removeRange(4, _logs.length);
      });
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: _logs
        .map(
          (l) => Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Text(
              l['text'] as String,
              style: TextStyle(
                fontFamily: 'monospace',
                fontSize: 11,
                color: l['color'] as Color,
              ),
            ),
          ),
        )
        .toList(),
  );
}

// ── SHIELD / LOGO PAINTER ──
class ShieldPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height / 2;
    final r = size.width * 0.44;

    canvas.drawCircle(Offset(cx, cy), r, Paint()..color = FC.greenLight);
    canvas.drawCircle(
      Offset(cx, cy),
      r,
      Paint()
        ..color = FC.green
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );

    final path = Path()
      ..moveTo(cx, cy - r * 0.55)
      ..lineTo(cx + r * 0.38, cy - r * 0.28)
      ..lineTo(cx + r * 0.38, cy + r * 0.08)
      ..cubicTo(
        cx + r * 0.38,
        cy + r * 0.44,
        cx,
        cy + r * 0.58,
        cx,
        cy + r * 0.58,
      )
      ..cubicTo(
        cx,
        cy + r * 0.58,
        cx - r * 0.38,
        cy + r * 0.44,
        cx - r * 0.38,
        cy + r * 0.08,
      )
      ..lineTo(cx - r * 0.38, cy - r * 0.28)
      ..close();

    canvas.drawPath(path, Paint()..color = FC.green.withOpacity(0.3));
    canvas.drawPath(
      path,
      Paint()
        ..color = FC.green
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1,
    );

    final check = Path()
      ..moveTo(cx - r * 0.18, cy + r * 0.04)
      ..lineTo(cx - r * 0.04, cy + r * 0.19)
      ..lineTo(cx + r * 0.22, cy - r * 0.1);

    canvas.drawPath(
      check,
      Paint()
        ..color = FC.green
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(_) => false;
}

// ── HERO ILLUSTRATION ──
class HeroIllustrationPainter extends CustomPainter {
  final double animValue;
  HeroIllustrationPainter(this.animValue);

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // Background glow
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(w / 2, h / 2),
        width: w * 0.9,
        height: h * 0.85,
      ),
      Paint()
        ..shader =
            RadialGradient(
              colors: [FC.green.withOpacity(0.10), Colors.transparent],
            ).createShader(
              Rect.fromCircle(center: Offset(w / 2, h / 2), radius: w * 0.5),
            ),
    );

    // Main screen
    final rrect = RRect.fromRectAndRadius(
      Rect.fromLTWH(w * 0.1, h * 0.08, w * 0.8, h * 0.65),
      const Radius.circular(16),
    );
    canvas.drawRRect(rrect, Paint()..color = const Color(0xFFF9FAFB));
    canvas.drawRRect(
      rrect,
      Paint()
        ..color = FC.border
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );

    // Header bar
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.1, h * 0.08, w * 0.8, h * 0.1),
        const Radius.circular(16),
      ),
      Paint()..color = FC.bgAlt,
    );

    // Window dots
    for (var i = 0; i < 3; i++) {
      canvas.drawCircle(
        Offset(w * 0.16 + i * w * 0.04, h * 0.13),
        5,
        Paint()
          ..color = [Colors.red, Colors.orange, FC.green][i].withOpacity(0.8),
      );
    }

    // Title in header
    (TextPainter(
      text: const TextSpan(
        text: 'Finesse — AI Fitness Dashboard',
        style: TextStyle(
          color: Color(0xFF111827),
          fontSize: 11,
          fontWeight: FontWeight.bold,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout()).paint(canvas, Offset(w * 0.28, h * 0.108));

    // LIVE badge
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.74, h * 0.095, w * 0.12, h * 0.048),
        const Radius.circular(6),
      ),
      Paint()..color = FC.green.withOpacity(0.12),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.74, h * 0.095, w * 0.12, h * 0.048),
        const Radius.circular(6),
      ),
      Paint()
        ..color = FC.green
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1,
    );
    (TextPainter(
      text: const TextSpan(
        text: 'LIVE',
        style: TextStyle(
          color: FC.green,
          fontSize: 9,
          fontWeight: FontWeight.bold,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout()).paint(canvas, Offset(w * 0.762, h * 0.104));

    // Stats cards
    final statsData = [
      {'label': 'Workouts', 'val': '124', 'color': FC.green},
      {'label': 'Calories', 'val': '1.8K', 'color': const Color(0xFF3B82F6)},
      {'label': 'Goal %', 'val': '87%', 'color': const Color(0xFFF59E0B)},
    ];
    for (var i = 0; i < 3; i++) {
      final sx = w * 0.13 + i * w * 0.265;
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(sx, h * 0.22, w * 0.22, h * 0.14),
          const Radius.circular(10),
        ),
        Paint()..color = Colors.white,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(sx, h * 0.22, w * 0.22, h * 0.14),
          const Radius.circular(10),
        ),
        Paint()
          ..color = FC.border
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1,
      );

      final valPainter = TextPainter(
        text: TextSpan(
          text: statsData[i]['val'] as String,
          style: TextStyle(
            color: statsData[i]['color'] as Color,
            fontSize: 18,
            fontWeight: FontWeight.w800,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      valPainter.paint(
        canvas,
        Offset(sx + w * 0.11 - valPainter.width / 2, h * 0.265),
      );

      final lblPainter = TextPainter(
        text: TextSpan(
          text: statsData[i]['label'] as String,
          style: const TextStyle(color: FC.txtMuted, fontSize: 9),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      lblPainter.paint(
        canvas,
        Offset(sx + w * 0.11 - lblPainter.width / 2, h * 0.32),
      );
    }

    // Bar chart area
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.13, h * 0.39, w * 0.74, h * 0.22),
        const Radius.circular(10),
      ),
      Paint()..color = Colors.white,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.13, h * 0.39, w * 0.74, h * 0.22),
        const Radius.circular(10),
      ),
      Paint()
        ..color = FC.border
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1,
    );

    final barColors = [
      FC.green,
      FC.green,
      const Color(0xFF3B82F6),
      FC.green,
      const Color(0xFFF59E0B),
      FC.green,
      FC.green,
      FC.green,
    ];
    for (var i = 0; i < 8; i++) {
      final bh = (0.06 + (i * 0.017 + animValue * 0.02) % 0.1);
      final bx = w * 0.16 + i * w * 0.088;
      final by = h * 0.39 + h * 0.22 - bh * h - 8;
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(bx, by, w * 0.055, bh * h),
          const Radius.circular(4),
        ),
        Paint()..color = barColors[i].withOpacity(0.75),
      );
    }

    // Activity rows
    final items = [
      {'txt': '🏋️ Bicep Curl — 3×12 reps', 'tag': 'DONE', 'color': FC.green},
      {
        'txt': '🥗 Lunch Plan — 650 kcal',
        'tag': 'OK',
        'color': const Color(0xFF3B82F6),
      },
      {
        'txt': '⚠️  Calorie deficit warning',
        'tag': 'WARN',
        'color': const Color(0xFFF59E0B),
      },
    ];
    for (var i = 0; i < 3; i++) {
      if (i % 2 == 0) {
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(
              w * 0.13,
              h * 0.635 + i * h * 0.06,
              w * 0.74,
              h * 0.048,
            ),
            const Radius.circular(5),
          ),
          Paint()..color = FC.bgAlt,
        );
      }
      (TextPainter(
        text: TextSpan(
          text: items[i]['txt'] as String,
          style: const TextStyle(color: FC.txtSec, fontSize: 10),
        ),
        textDirection: TextDirection.ltr,
      )..layout()).paint(canvas, Offset(w * 0.16, h * 0.645 + i * h * 0.06));

      final tagColor = items[i]['color'] as Color;
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(
            w * 0.76,
            h * 0.638 + i * h * 0.06,
            w * 0.072,
            h * 0.034,
          ),
          const Radius.circular(4),
        ),
        Paint()..color = tagColor.withOpacity(0.15),
      );
      final tagPainter = TextPainter(
        text: TextSpan(
          text: items[i]['tag'] as String,
          style: TextStyle(
            color: tagColor,
            fontSize: 8,
            fontWeight: FontWeight.bold,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tagPainter.paint(
        canvas,
        Offset(
          w * 0.763 + w * 0.036 - tagPainter.width / 2,
          h * 0.643 + i * h * 0.06,
        ),
      );
    }

    // Floating shield
    final shieldY = h * 0.04 + sin(animValue * 2 * pi) * 6;
    canvas.drawCircle(
      Offset(w * 0.82, shieldY + 28),
      28,
      Paint()..color = FC.greenLight,
    );
    canvas.drawCircle(
      Offset(w * 0.82, shieldY + 28),
      28,
      Paint()
        ..color = FC.green
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );

    // Side nodes
    for (var i = 0; i < 3; i++) {
      canvas.drawCircle(
        Offset(w * 0.06, h * 0.38 + i * h * 0.1),
        [6.0, 4.0, 5.0][i],
        Paint()
          ..color = [
            FC.green,
            const Color(0xFF8B5CF6),
            const Color(0xFFEC4899),
          ][i].withOpacity(0.7),
      );
    }
  }

  @override
  bool shouldRepaint(HeroIllustrationPainter old) => old.animValue != animValue;
}

class HeroIllustration extends StatefulWidget {
  const HeroIllustration({super.key});
  @override
  State<HeroIllustration> createState() => _HeroIllustrationState();
}

class _HeroIllustrationState extends State<HeroIllustration>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 4),
    )..repeat();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _ctrl,
    builder: (_, __) => CustomPaint(
      painter: HeroIllustrationPainter(_ctrl.value),
      size: const Size(520, 420),
    ),
  );
}

// ── FEATURE ILLUSTRATION ──
class FeatureIllustration extends StatelessWidget {
  const FeatureIllustration({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(maxWidth: 460),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: FC.border),
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.06),
            blurRadius: 24,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Text(
                'AI Fitness Report',
                style: TextStyle(
                  color: FC.txtPri,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: FC.green.withOpacity(0.12),
                  border: Border.all(color: FC.green),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: const Text(
                  'LIVE',
                  style: TextStyle(
                    color: FC.green,
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              _StatBox(label: 'Workouts', value: '24', color: FC.green),
              const SizedBox(width: 12),
              _StatBox(label: 'Meals', value: '8', color: Color(0xFF3B82F6)),
              const SizedBox(width: 12),
              _StatBox(label: 'Goal', value: '87%', color: Color(0xFFF59E0B)),
            ],
          ),
          const SizedBox(height: 16),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: FC.bgAlt,
              border: Border.all(color: FC.border),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const DynamicLogWidget(),
          ),
          const SizedBox(height: 16),
          ...[
            {'label': 'Morning Run — 5km', 'color': FC.green, 'tag': 'DONE'},
            {
              'label': 'Protein Intake — 140g',
              'color': Color(0xFF3B82F6),
              'tag': 'OK',
            },
            {
              'label': 'Calorie surplus warning',
              'color': Color(0xFFF59E0B),
              'tag': 'WARN',
            },
          ].asMap().entries.map((e) {
            final i = e.key;
            final item = e.value;
            return Container(
              margin: const EdgeInsets.only(bottom: 6),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: i % 2 == 0 ? FC.bgAlt : Colors.transparent,
                borderRadius: BorderRadius.circular(5),
              ),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 4,
                    backgroundColor: item['color'] as Color,
                  ),
                  const SizedBox(width: 10),
                  Text(
                    item['label'] as String,
                    style: const TextStyle(color: FC.txtSec, fontSize: 11),
                  ),
                  const Spacer(),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: (item['color'] as Color).withOpacity(0.15),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      item['tag'] as String,
                      style: TextStyle(
                        color: item['color'] as Color,
                        fontSize: 9,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }
}

class _StatBox extends StatelessWidget {
  final String label, value;
  final Color color;
  const _StatBox({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) => Expanded(
    child: Container(
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: FC.border),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        children: [
          Text(
            value,
            style: TextStyle(
              color: color,
              fontSize: 20,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 4),
          Text(label, style: const TextStyle(color: FC.txtMuted, fontSize: 9)),
        ],
      ),
    ),
  );
}

// ── MAIN LANDING PAGE ──
class LandingPage extends StatefulWidget {
  const LandingPage({super.key});
  @override
  State<LandingPage> createState() => _LandingPageState();
}

class _LandingPageState extends State<LandingPage> {
  final _scrollCtrl = ScrollController();
  final _featuresKey = GlobalKey();
  final _howItWorksKey = GlobalKey();
  final _pricingKey = GlobalKey();

  void _scrollTo(GlobalKey key) {
    final ctx = key.currentContext;
    if (ctx != null) {
      Scrollable.ensureVisible(
        ctx,
        duration: const Duration(milliseconds: 600),
        curve: Curves.easeInOut,
      );
    }
  }

  final List<Map<String, dynamic>> _plans = [
    {
      'tier': 'Free',
      'price': '0',
      'period': '',
      'badge': null,
      'audience': '👤 Students & Beginners',
      'featured': false,
      'features': [
        {'text': 'Basic Workout Tracking', 'ok': true},
        {'text': 'Simple Meal Logging', 'ok': true},
        {'text': 'Progress View', 'ok': true},
        {'text': 'Simple Reports', 'ok': true},
        {'text': 'Advanced AI', 'ok': false},
        {'text': 'Long-term Storage', 'ok': false},
        {'text': 'AI Chat Assistant', 'ok': false},
      ],
      'limits': ['5 plans / day', 'Max 5MB per file', 'No AI Chat'],
    },
    {
      'tier': 'Pro',
      'price': '29',
      'period': '/mo',
      'badge': 'Most Popular',
      'audience': '🚀 Athletes & Freelancers',
      'featured': true,
      'features': [
        {'text': 'Unlimited Workout Plans', 'ok': true},
        {'text': 'Advanced AI Nutrition', 'ok': true},
        {'text': 'Meal Classification', 'ok': true},
        {'text': 'Detailed Reports', 'ok': true},
        {'text': 'AI Chat Assistant', 'ok': true},
        {'text': 'Data Storage', 'ok': true},
      ],
      'limits': ['100 analyses / day', 'Max 50MB per file'],
    },
    {
      'tier': 'Enterprise',
      'price': '50',
      'period': '/mo',
      'badge': null,
      'audience': '🏢 Gyms & Clinics',
      'featured': false,
      'features': [
        {'text': 'Everything in Pro', 'ok': true},
        {'text': 'API Access', 'ok': true},
        {'text': 'Multi-user Support', 'ok': true},
        {'text': 'Advanced Dashboard', 'ok': true},
        {'text': 'Real-time Monitoring', 'ok': true},
        {'text': 'Priority Support', 'ok': true},
      ],
      'limits': ['Unlimited everything'],
    },
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          SingleChildScrollView(
            controller: _scrollCtrl,
            child: Column(
              children: [
                _buildNav(),
                _buildHero(),
                _buildStats(),
                _buildFeaturesGrid(),
                _buildHowItWorks(),
                _buildFeatureDetail(),
                _buildPricing(),
                _buildCTA(),
                _buildFooter(),
              ],
            ),
          ),
          Positioned(
            bottom: 32,
            right: 32,
            child: GestureDetector(
              onTap: () => _scrollCtrl.animateTo(
                0,
                duration: const Duration(milliseconds: 500),
                curve: Curves.easeInOut,
              ),
              child: Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: FC.green,
                  borderRadius: BorderRadius.circular(10),
                  boxShadow: [
                    BoxShadow(
                      color: FC.green.withOpacity(0.4),
                      blurRadius: 16,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: const Icon(
                  Icons.keyboard_arrow_up,
                  color: Colors.white,
                  size: 20,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNav() {
    return Container(
      height: 70,
      padding: const EdgeInsets.symmetric(horizontal: 40),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border(bottom: BorderSide(color: FC.border)),
      ),
      child: Row(
        children: [
          Row(
            children: [
              SizedBox(
                width: 40,
                height: 40,
                child: CustomPaint(painter: ShieldPainter()),
              ),
              const SizedBox(width: 10),
              const Text(
                'Finesse',
                style: TextStyle(
                  color: FC.green,
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.4,
                ),
              ),
            ],
          ),
          const Spacer(),
          _navLink('Features', () => _scrollTo(_featuresKey)),
          _navLink('How It Works', () => _scrollTo(_howItWorksKey)),
          _navLink('Pricing', () => _scrollTo(_pricingKey)),
          _navLink(
            'Login',
            () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => LoginScreen()),
            ),
          ),
          const SizedBox(width: 12),
          _primaryBtn(
            'Try Free',
            () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const SignupScreen()),
            ),
            hPad: 22,
            vPad: 10,
            fontSize: 13,
          ),
        ],
      ),
    );
  }

  Widget _buildHero() {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFFF0FDF4), Colors.white],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 60, vertical: 80),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: FC.greenLight,
                    border: Border.all(color: FC.green.withOpacity(0.3)),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: const [
                      CircleAvatar(radius: 3, backgroundColor: FC.green),
                      SizedBox(width: 8),
                      Text(
                        'AI-Powered Fitness Platform',
                        style: TextStyle(
                          color: FC.greenDark,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                const Text(
                  'Track Workouts.\nEat Smarter.',
                  style: TextStyle(
                    color: FC.txtPri,
                    fontSize: 46,
                    fontWeight: FontWeight.w800,
                    height: 1.15,
                  ),
                ),
                ShaderMask(
                  shaderCallback: (b) => const LinearGradient(
                    colors: [FC.green, Color(0xFF059669)],
                  ).createShader(b),
                  child: const Text(
                    'Stay Fit.',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 46,
                      fontWeight: FontWeight.w800,
                      height: 1.3,
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                const Text(
                  'AI-powered fitness coaching that builds personalized meal plans, smart workouts, and tracks your progress — in just 30 seconds. No setup required.',
                  style: TextStyle(
                    color: FC.txtMuted,
                    fontSize: 15,
                    height: 1.75,
                  ),
                ),
                const SizedBox(height: 32),
                Row(
                  children: [
                    _primaryBtn(
                      'Get Started Free',
                      () => Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => const SignupScreen()),
                      ),
                      hPad: 36,
                      vPad: 14,
                      fontSize: 15,
                    ),
                    const SizedBox(width: 16),
                    _outlineBtn(
                      'See How It Works',
                      () => _scrollTo(_howItWorksKey),
                    ),
                  ],
                ),
                const SizedBox(height: 32),
                Wrap(
                  spacing: 20,
                  runSpacing: 8,
                  children:
                      [
                            'No credit card required',
                            'Setup in 30 seconds',
                            'Cancel anytime',
                          ]
                          .map(
                            (b) => Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Text(
                                  '✓',
                                  style: TextStyle(
                                    color: FC.green,
                                    fontSize: 14,
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  b,
                                  style: const TextStyle(
                                    color: FC.txtMuted,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          )
                          .toList(),
                ),
              ],
            ),
          ),
          const SizedBox(width: 40),
          const Expanded(child: HeroIllustration()),
        ],
      ),
    );
  }

  Widget _buildStats() {
    final stats = [
      {'num': '50K+', 'label': 'Workouts Tracked'},
      {'num': '99.8%', 'label': 'Goal Achievement Rate'},
      {'num': '30s', 'label': 'Average Plan Time'},
      {'num': '5K+', 'label': 'Active Users'},
    ];
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.symmetric(horizontal: BorderSide(color: FC.border)),
      ),
      padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 60),
      child: Row(
        children: stats
            .map(
              (s) => Expanded(
                child: Column(
                  children: [
                    Text(
                      s['num']!,
                      style: const TextStyle(
                        color: FC.txtPri,
                        fontSize: 32,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      s['label']!,
                      style: const TextStyle(
                        color: FC.txtMuted,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 0.5,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            )
            .toList(),
      ),
    );
  }

  Widget _buildFeaturesGrid() {
    final features = [
      {
        'icon': Icons.fitness_center,
        'title': 'Workout Tracking',
        'text':
            'Track exercises, reps, and sets. Auto-generate weekly workout programs tailored to your goal.',
      },
      {
        'icon': Icons.restaurant_menu,
        'title': 'Meal Planning',
        'text':
            'Get personalized daily meal plans with calculated macros and calorie targets.',
      },
      {
        'icon': Icons.auto_awesome,
        'title': 'AI Recommendations',
        'text':
            'AI engine generates smart workout and nutrition suggestions based on your progress.',
      },
      {
        'icon': Icons.fingerprint,
        'title': 'Body Analysis',
        'text':
            'Identify BMR, calorie needs, and body composition changes over time.',
      },
      {
        'icon': Icons.percent,
        'title': 'Calorie Tracking',
        'text':
            'Compare your intake vs targets. Detect surplus or deficit automatically.',
      },
      {
        'icon': Icons.build,
        'title': 'Auto Suggestions',
        'text':
            'Get actionable meal swaps and exercise adjustments automatically.',
      },
      {
        'icon': Icons.smart_toy,
        'title': 'AI Chat Assistant',
        'text':
            'Ask questions about your plan in natural language and get instant answers.',
      },
      {
        'icon': Icons.bar_chart,
        'title': 'Progress Dashboard',
        'text':
            'Monitor all metrics in a real-time interactive fitness dashboard.',
      },
      {
        'icon': Icons.shield,
        'title': 'Goal Monitoring',
        'text':
            'Continuous tracking with instant alerts when you drift from your target.',
      },
    ];

    return Container(
      key: _featuresKey,
      color: FC.bgAlt,
      padding: const EdgeInsets.symmetric(horizontal: 60, vertical: 80),
      child: Column(
        children: [
          _sectionTag('Features'),
          const SizedBox(height: 12),
          const Text(
            'Everything You Need to Stay Fit',
            style: TextStyle(
              color: FC.txtPri,
              fontSize: 32,
              fontWeight: FontWeight.w800,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 12),
          const Text(
            'Powerful AI tools that plan, track, and optimize your fitness journey automatically.',
            style: TextStyle(color: FC.txtMuted, fontSize: 15, height: 1.7),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 40),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3,
              crossAxisSpacing: 16,
              mainAxisSpacing: 16,
              childAspectRatio: 1.6,
            ),
            itemCount: features.length,
            itemBuilder: (_, i) {
              final f = features[i];
              return Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white,
                  border: Border.all(color: FC.border),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: FC.greenLight,
                        border: Border.all(color: FC.green.withOpacity(0.3)),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        f['icon'] as IconData,
                        color: FC.green,
                        size: 18,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      f['title'] as String,
                      style: const TextStyle(
                        color: FC.txtPri,
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      f['text'] as String,
                      style: const TextStyle(
                        color: FC.txtMuted,
                        fontSize: 12,
                        height: 1.55,
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildHowItWorks() {
    final steps = [
      {
        'icon': Icons.cloud_upload,
        'step': '01',
        'title': 'Enter Your Data',
        'text':
            'Fill in your age, weight, height, activity level and fitness goal. Takes less than a minute.',
      },
      {
        'icon': Icons.psychology,
        'step': '02',
        'title': 'AI Builds Your Plan',
        'text':
            'Our AI calculates your BMR, macros, and generates a personalized meal & workout plan in real-time.',
      },
      {
        'icon': Icons.check_circle,
        'step': '03',
        'title': 'Track & Improve',
        'text':
            'Log your progress weekly. The AI adapts your plan based on your results automatically.',
      },
    ];

    return Container(
      key: _howItWorksKey,
      color: Colors.white,
      padding: const EdgeInsets.symmetric(horizontal: 60, vertical: 80),
      child: Column(
        children: [
          _sectionTag('How It Works'),
          const SizedBox(height: 12),
          const Text(
            'Simple 3-Step Process',
            style: TextStyle(
              color: FC.txtPri,
              fontSize: 32,
              fontWeight: FontWeight.w800,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 12),
          const Text(
            'From your data to a personalized fitness plan in under a minute.',
            style: TextStyle(color: FC.txtMuted, fontSize: 15, height: 1.7),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 48),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: steps.asMap().entries.map((e) {
              final i = e.key;
              final s = e.value;
              return Expanded(
                child: Row(
                  children: [
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.all(28),
                        decoration: BoxDecoration(
                          color: FC.bgAlt,
                          border: Border.all(
                            color: i == 1 ? FC.green : FC.border,
                          ),
                          borderRadius: BorderRadius.circular(20),
                          boxShadow: i == 1
                              ? [
                                  BoxShadow(
                                    color: FC.green.withOpacity(0.12),
                                    blurRadius: 24,
                                  ),
                                ]
                              : [],
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'STEP ${s['step']}',
                              style: const TextStyle(
                                color: FC.green,
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 1,
                              ),
                            ),
                            const SizedBox(height: 16),
                            Container(
                              width: 60,
                              height: 60,
                              decoration: BoxDecoration(
                                color: i == 1 ? FC.greenLight : Colors.white,
                                border: Border.all(
                                  color: i == 1 ? FC.green : FC.border,
                                ),
                                shape: BoxShape.circle,
                                boxShadow: i == 1
                                    ? [
                                        BoxShadow(
                                          color: FC.green.withOpacity(0.2),
                                          blurRadius: 16,
                                        ),
                                      ]
                                    : [],
                              ),
                              child: Icon(
                                s['icon'] as IconData,
                                color: FC.green,
                                size: 26,
                              ),
                            ),
                            const SizedBox(height: 16),
                            Text(
                              s['title'] as String,
                              style: const TextStyle(
                                color: FC.txtPri,
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 10),
                            Text(
                              s['text'] as String,
                              style: const TextStyle(
                                color: FC.txtMuted,
                                fontSize: 13,
                                height: 1.65,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    if (i < 2)
                      const Padding(
                        padding: EdgeInsets.symmetric(horizontal: 8),
                        child: Text(
                          '→',
                          style: TextStyle(color: FC.border, fontSize: 24),
                        ),
                      ),
                  ],
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildFeatureDetail() {
    return Container(
      color: FC.bgAlt,
      padding: const EdgeInsets.symmetric(horizontal: 60, vertical: 80),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          const Expanded(child: FeatureIllustration()),
          const SizedBox(width: 60),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _sectionTag('AI Analysis'),
                const SizedBox(height: 12),
                RichText(
                  text: const TextSpan(
                    children: [
                      TextSpan(
                        text: 'Advanced Fitness Intelligence\n',
                        style: TextStyle(
                          color: FC.txtPri,
                          fontSize: 30,
                          fontWeight: FontWeight.w800,
                          height: 1.2,
                        ),
                      ),
                      TextSpan(
                        text: 'Powered by AI',
                        style: TextStyle(
                          color: FC.green,
                          fontSize: 30,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  "Finesse's AI engine doesn't just count calories — it understands your body, detects plateaus, and provides actionable intelligence to help you reach your goals faster.",
                  style: TextStyle(
                    color: FC.txtMuted,
                    fontSize: 14,
                    height: 1.75,
                  ),
                ),
                const SizedBox(height: 24),
                ...[
                  'Detects over 50 types of nutrition patterns',
                  'Real-time goal scoring and risk assessment',
                  'Natural language AI chat to query your plan',
                  'Automated meal swap recommendations',
                  'Full progress trail and performance reports',
                ].map(
                  (item) => Padding(
                    padding: const EdgeInsets.only(bottom: 14),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 20,
                          height: 20,
                          decoration: BoxDecoration(
                            color: FC.green.withOpacity(0.12),
                            border: Border.all(
                              color: FC.green.withOpacity(0.3),
                            ),
                            shape: BoxShape.circle,
                          ),
                          child: const Center(
                            child: Text(
                              '✓',
                              style: TextStyle(
                                color: FC.green,
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            item,
                            style: const TextStyle(
                              color: FC.txtSec,
                              fontSize: 13,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                _primaryBtn(
                  'Start Analyzing Free',
                  () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const SignupScreen()),
                  ),
                  hPad: 36,
                  vPad: 14,
                  fontSize: 15,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPricing() {
    return Container(
      key: _pricingKey,
      color: Colors.white,
      padding: const EdgeInsets.symmetric(horizontal: 60, vertical: 80),
      child: Column(
        children: [
          _sectionTag('Pricing'),
          const SizedBox(height: 12),
          const Text(
            'Simple, Transparent Pricing',
            style: TextStyle(
              color: FC.txtPri,
              fontSize: 32,
              fontWeight: FontWeight.w800,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 12),
          const Text(
            'Start free. Upgrade when you need more power. No hidden fees.',
            style: TextStyle(color: FC.txtMuted, fontSize: 15, height: 1.7),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 48),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: _plans.map((plan) {
              final featured = plan['featured'] as bool;
              return Expanded(
                child: Container(
                  margin: const EdgeInsets.symmetric(horizontal: 8),
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    border: Border.all(
                      color: featured ? FC.green : FC.border,
                      width: featured ? 2 : 1,
                    ),
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: featured
                        ? [
                            BoxShadow(
                              color: FC.green.withOpacity(0.15),
                              blurRadius: 40,
                            ),
                          ]
                        : [],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (plan['badge'] != null)
                        Container(
                          margin: const EdgeInsets.only(bottom: 12),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [FC.green, Color(0xFF059669)],
                            ),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            plan['badge'] as String,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      Text(
                        plan['tier'] as String,
                        style: const TextStyle(
                          color: FC.txtMuted,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 1,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          const Text(
                            '\$',
                            style: TextStyle(color: FC.txtMuted, fontSize: 16),
                          ),
                          Text(
                            plan['price'] as String,
                            style: const TextStyle(
                              color: FC.txtPri,
                              fontSize: 32,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          if ((plan['period'] as String).isNotEmpty)
                            Text(
                              plan['period'] as String,
                              style: const TextStyle(
                                color: FC.txtMuted,
                                fontSize: 14,
                              ),
                            ),
                        ],
                      ),
                      Text(
                        plan['audience'] as String,
                        style: const TextStyle(
                          color: FC.txtMuted,
                          fontSize: 12,
                        ),
                      ),
                      const SizedBox(height: 16),
                      Divider(color: FC.border),
                      const SizedBox(height: 12),
                      ...(plan['features'] as List<Map<String, dynamic>>).map(
                        (f) => Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Row(
                            children: [
                              Text(
                                (f['ok'] as bool) ? '✓' : '✕',
                                style: TextStyle(
                                  color: (f['ok'] as bool)
                                      ? FC.green
                                      : const Color(0xFF9CA3AF),
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                f['text'] as String,
                                style: TextStyle(
                                  color: (f['ok'] as bool)
                                      ? FC.txtSec
                                      : const Color(0xFF9CA3AF),
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Divider(color: FC.border),
                      const SizedBox(height: 8),
                      const Text(
                        'Limits',
                        style: TextStyle(
                          color: FC.txtMuted,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.5,
                        ),
                      ),
                      const SizedBox(height: 6),
                      ...(plan['limits'] as List<String>).map(
                        (l) => Padding(
                          padding: const EdgeInsets.only(bottom: 4),
                          child: Row(
                            children: [
                              Container(
                                width: 4,
                                height: 4,
                                decoration: const BoxDecoration(
                                  color: FC.green,
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                l,
                                style: const TextStyle(
                                  color: FC.txtMuted,
                                  fontSize: 11,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 20),
                      GestureDetector(
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const SignupScreen(),
                          ),
                        ),
                        child: Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          decoration: BoxDecoration(
                            color: featured ? FC.green : Colors.transparent,
                            border: Border.all(
                              color: featured ? FC.green : FC.border,
                            ),
                            borderRadius: BorderRadius.circular(10),
                            boxShadow: featured
                                ? [
                                    BoxShadow(
                                      color: FC.green.withOpacity(0.3),
                                      blurRadius: 16,
                                      offset: const Offset(0, 4),
                                    ),
                                  ]
                                : [],
                          ),
                          child: Text(
                            plan['tier'] == 'Free'
                                ? 'Get Started Free'
                                : plan['tier'] == 'Pro'
                                ? 'Start Pro'
                                : 'Contact Sales',
                            style: TextStyle(
                              color: featured ? Colors.white : FC.txtSec,
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildCTA() {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFFF0FDF4), Color(0xFFDCFCE7)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 60, vertical: 80),
      child: Center(
        child: Column(
          children: [
            const Text(
              'Ready to Transform Your Body?',
              style: TextStyle(
                color: FC.txtPri,
                fontSize: 36,
                fontWeight: FontWeight.w800,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            const Text(
              'Join thousands of users who trust Finesse to reach their fitness goals faster.',
              style: TextStyle(color: FC.txtMuted, fontSize: 15, height: 1.7),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 32),
            _primaryBtn(
              'Start for Free — No Credit Card',
              () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const SignupScreen()),
              ),
              hPad: 44,
              vPad: 16,
              fontSize: 16,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFooter() {
    return Container(
      color: FC.bgDark,
      padding: const EdgeInsets.fromLTRB(60, 60, 60, 0),
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                flex: 2,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        SizedBox(
                          width: 36,
                          height: 36,
                          child: CustomPaint(painter: ShieldPainter()),
                        ),
                        const SizedBox(width: 10),
                        const Text(
                          'Finesse',
                          style: TextStyle(
                            color: FC.green,
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'AI-powered fitness coaching that builds personalized meal plans and tracks your progress. Reach your goals in seconds.',
                      style: TextStyle(
                        color: Color(0xFF4B5880),
                        fontSize: 13,
                        height: 1.7,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children:
                          [
                                Icons.facebook,
                                Icons.chat,
                                Icons.business,
                                Icons.camera_alt,
                              ]
                              .map(
                                (icon) => Container(
                                  margin: const EdgeInsets.only(right: 10),
                                  width: 36,
                                  height: 36,
                                  decoration: BoxDecoration(
                                    color: const Color(0xFF1E293B),
                                    border: Border.all(
                                      color: const Color(0xFF334155),
                                    ),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Icon(
                                    icon,
                                    color: const Color(0xFF6B7592),
                                    size: 16,
                                  ),
                                ),
                              )
                              .toList(),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 40),
              Expanded(
                child: _footerCol('Quick Links', [
                  'Home',
                  'Features',
                  'Pricing',
                  'Login',
                  'Register',
                ]),
              ),
              Expanded(
                child: _footerCol('Features', [
                  'Workout Tracking',
                  'AI Analysis',
                  'Meal Planning',
                  'Body Analysis',
                  'Auto Fix',
                ]),
              ),
              Expanded(
                child: _footerCol('Support', [
                  'Documentation',
                  'API Reference',
                  'Status',
                  'Contact',
                  'Privacy Policy',
                ]),
              ),
            ],
          ),
          const SizedBox(height: 40),
          const Divider(color: Color(0xFF1A1F2E)),
          const SizedBox(height: 20),
          const Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '© 2026 Finesse. All rights reserved.',
                style: TextStyle(color: Color(0xFF3D4660), fontSize: 12),
              ),
              Text(
                'Built with ❤️ for Fitness Teams',
                style: TextStyle(color: Color(0xFF252A38), fontSize: 12),
              ),
            ],
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  Widget _footerCol(String title, List<String> links) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        title,
        style: const TextStyle(
          color: Color(0xFFE2E8F5),
          fontSize: 13,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.5,
        ),
      ),
      const SizedBox(height: 16),
      ...links.map(
        (l) => Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Text(
            l,
            style: const TextStyle(color: Color(0xFF4B5880), fontSize: 13),
          ),
        ),
      ),
    ],
  );

  Widget _sectionTag(String label) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
    decoration: BoxDecoration(
      color: FC.green.withOpacity(0.1),
      border: Border.all(color: FC.green.withOpacity(0.3)),
      borderRadius: BorderRadius.circular(20),
    ),
    child: Text(
      label,
      style: const TextStyle(
        color: FC.green,
        fontSize: 12,
        fontWeight: FontWeight.w700,
        letterSpacing: 0.8,
      ),
    ),
  );

  Widget _navLink(String label, VoidCallback onTap) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 14),
    child: GestureDetector(
      onTap: onTap,
      child: Text(
        label,
        style: const TextStyle(
          color: FC.txtMuted,
          fontSize: 14,
          fontWeight: FontWeight.w600,
        ),
      ),
    ),
  );

  Widget _primaryBtn(
    String label,
    VoidCallback onTap, {
    double hPad = 22,
    double vPad = 10,
    double fontSize = 13,
  }) => GestureDetector(
    onTap: onTap,
    child: Container(
      padding: EdgeInsets.symmetric(horizontal: hPad, vertical: vPad),
      decoration: BoxDecoration(
        color: FC.green,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: FC.green.withOpacity(0.35),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Text(
        label,
        style: TextStyle(
          color: Colors.white,
          fontSize: fontSize,
          fontWeight: FontWeight.w700,
        ),
      ),
    ),
  );

  Widget _outlineBtn(String label, VoidCallback onTap) => GestureDetector(
    onTap: onTap,
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 36, vertical: 14),
      decoration: BoxDecoration(
        border: Border.all(color: FC.border),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        label,
        style: const TextStyle(
          color: FC.txtSec,
          fontSize: 15,
          fontWeight: FontWeight.w700,
        ),
      ),
    ),
  );
}
