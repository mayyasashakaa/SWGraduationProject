import 'package:flutter/material.dart';
import 'login_screen.dart';
import 'signup_screen.dart';

void main() {
  runApp(const FinesseApp());
}

class FinesseApp extends StatelessWidget {
  const FinesseApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Finesse – AI Fitness',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        fontFamily: 'Sora',
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF7C6EFA)),
        useMaterial3: true,
      ),
      home: const LandingPage(),
    );
  }
}

// ─── Design Tokens ───────────────────────────────────────────────────────────
const kAcc = Color(0xFF7C6EFA);
const kAcc2 = Color(0xFF9B6EFA);
const kAccLight = Color(0xFFEEEDFE);
const kAccDark = Color(0xFF534AB7);
const kGreen = Color(0xFF22C55E);
const kBorder = Color(0xFFE5E7EB);
const kMuted = Color(0xFF6B7280);
const kSec = Color(0xFF374151);
const kBgAlt = Color(0xFFF5F5F7);
const kBlue = Color(0xFF3B82F6);
const kAmber = Color(0xFFF59E0B);

// ─── Landing Page ─────────────────────────────────────────────────────────────
class LandingPage extends StatefulWidget {
  const LandingPage({super.key});

  @override
  State<LandingPage> createState() => _LandingPageState();
}

class _LandingPageState extends State<LandingPage> {
  final _scrollController = ScrollController();
  final _featuresKey = GlobalKey();

  void _scrollToFeatures() {
    final ctx = _featuresKey.currentContext;
    if (ctx != null) {
      Scrollable.ensureVisible(
        ctx,
        duration: const Duration(milliseconds: 600),
        curve: Curves.easeInOut,
      );
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SingleChildScrollView(
        controller: _scrollController,
        child: Column(
          children: [
            _Navbar(onFeaturesTab: _scrollToFeatures),
            _HeroSection(onSignup: _goSignup, onFeatures: _scrollToFeatures),
            const _StatsBar(),
            _FeaturesSection(key: _featuresKey),
            _CtaSection(onSignup: _goSignup),
            const _Footer(),
          ],
        ),
      ),
    );
  }

  void _goSignup() => Navigator.push(
    context,
    MaterialPageRoute(builder: (_) => SignupScreen()),
  );
}

// ─── Navbar ───────────────────────────────────────────────────────────────────
class _Navbar extends StatelessWidget {
  final VoidCallback onFeaturesTab;
  const _Navbar({required this.onFeaturesTab});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 70,
      padding: const EdgeInsets.symmetric(horizontal: 40),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(bottom: BorderSide(color: kBorder)),
      ),
      child: Row(
        children: [
          // Logo
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [kAcc, kAcc2],
              ),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(
              Icons.fitness_center_rounded,
              color: Colors.white,
              size: 20,
            ),
          ),
          const SizedBox(width: 10),
          const Text(
            'Finesse',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w800,
              color: kAcc,
            ),
          ),
          const Spacer(),
          _NavLink(label: 'Features', onTap: onFeaturesTab),
          const SizedBox(width: 4),
          _NavLink(
            label: 'Login',
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const LoginScreen()),
            ),
          ),
          const SizedBox(width: 12),
          _PrimaryButton(
            label: 'Try Free',
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => SignupScreen()),
            ),
          ),
        ],
      ),
    );
  }
}

class _NavLink extends StatefulWidget {
  final String label;
  final VoidCallback onTap;
  const _NavLink({required this.label, required this.onTap});

  @override
  State<_NavLink> createState() => _NavLinkState();
}

class _NavLinkState extends State<_NavLink> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            color: _hover ? kAccLight : Colors.transparent,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(
            widget.label,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: _hover ? kAcc : kMuted,
            ),
          ),
        ),
      ),
    );
  }
}

// ─── Hero Section ─────────────────────────────────────────────────────────────
class _HeroSection extends StatelessWidget {
  final VoidCallback onSignup;
  final VoidCallback onFeatures;
  const _HeroSection({required this.onSignup, required this.onFeatures});

  @override
  Widget build(BuildContext context) {
    final isWide = MediaQuery.of(context).size.width > 800;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 60, vertical: 80),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFF5F3FF), Color(0xFFFAFAFA), Color(0xFFEEF2FF)],
          stops: [0, 0.6, 1],
        ),
      ),
      child: isWide
          ? Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: _HeroLeft(onSignup: onSignup, onFeatures: onFeatures),
                ),
                const SizedBox(width: 60),
                const Expanded(child: _HeroCard()),
              ],
            )
          : Column(
              children: [
                _HeroLeft(onSignup: onSignup, onFeatures: onFeatures),
                const SizedBox(height: 40),
                const _HeroCard(),
              ],
            ),
    );
  }
}

class _HeroLeft extends StatelessWidget {
  final VoidCallback onSignup;
  final VoidCallback onFeatures;
  const _HeroLeft({required this.onSignup, required this.onFeatures});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
          decoration: BoxDecoration(
            color: kAccLight,
            border: Border.all(color: kAcc.withOpacity(0.3)),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: const BoxDecoration(
                  color: kAcc,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 8),
              const Text(
                'AI-Powered Fitness Platform',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: kAccDark,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        RichText(
          text: const TextSpan(
            style: TextStyle(
              fontSize: 46,
              fontWeight: FontWeight.w800,
              color: Color(0xFF111827),
              height: 1.15,
            ),
            children: [
              TextSpan(text: 'Track Workouts.\nEat Smarter.\n'),
              WidgetSpan(
                child: ShaderMask(
                  shaderCallback: _gradientShader,
                  child: Text(
                    'Stay Fit.',
                    style: TextStyle(
                      fontSize: 46,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        const Text(
          'AI-powered fitness coaching that builds personalized meal plans, smart workouts, and tracks your progress — in just 30 seconds. No setup required.',
          style: TextStyle(color: kMuted, fontSize: 15, height: 1.75),
        ),
        const SizedBox(height: 32),
        Row(
          children: [
            _PrimaryButton(
              label: 'Get Started Free',
              onTap: onSignup,
              paddingH: 36,
              paddingV: 14,
              fontSize: 15,
            ),
            const SizedBox(width: 16),
            _OutlineButton(label: 'See How It Works', onTap: onFeatures),
          ],
        ),
        const SizedBox(height: 32),
        Wrap(
          spacing: 20,
          runSpacing: 8,
          children: const [
            _CheckItem(label: 'No credit card required'),
            _CheckItem(label: 'Setup in 30 seconds'),
            _CheckItem(label: 'Cancel anytime'),
          ],
        ),
      ],
    );
  }
}

Shader _gradientShader(Rect bounds) {
  return const LinearGradient(colors: [kAcc, kAcc2]).createShader(bounds);
}

class _CheckItem extends StatelessWidget {
  final String label;
  const _CheckItem({required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Text(
          '✓',
          style: TextStyle(
            color: kAcc,
            fontSize: 14,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: kMuted,
          ),
        ),
      ],
    );
  }
}

// ─── Hero Card (animated) ─────────────────────────────────────────────────────
class _HeroCard extends StatefulWidget {
  const _HeroCard();

  @override
  State<_HeroCard> createState() => _HeroCardState();
}

class _HeroCardState extends State<_HeroCard> {
  @override
  Widget build(BuildContext context) {
    return Container(
      width: 440,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: kBorder),
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: kAcc.withOpacity(0.1),
            blurRadius: 32,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'AI Fitness Dashboard',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF111827),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 3,
                ),
                decoration: BoxDecoration(
                  border: Border.all(color: kAcc),
                  borderRadius: BorderRadius.circular(6),
                  color: kAcc.withOpacity(0.12),
                ),
                child: const Text(
                  'LIVE',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: kAcc,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              _StatBox(value: '124', label: 'Workouts', color: kAcc),
              const SizedBox(width: 10),
              _StatBox(value: '1.8K', label: 'Calories', color: kBlue),
              const SizedBox(width: 10),
              _StatBox(value: '87%', label: 'Goal', color: kAmber),
            ],
          ),
          const SizedBox(height: 16),

          _ActivityItem(
            color: kAcc,
            label: 'Morning Run — 5km',
            tag: 'DONE',
            tagBg: kAcc.withOpacity(0.15),
            tagColor: kAcc,
          ),
          _ActivityItem(
            color: kBlue,
            label: 'Protein Intake — 140g',
            tag: 'OK',
            tagBg: kBlue.withOpacity(0.15),
            tagColor: kBlue,
          ),
          _ActivityItem(
            color: kAmber,
            label: 'Calorie surplus warning',
            tag: 'WARN',
            tagBg: kAmber.withOpacity(0.15),
            tagColor: kAmber,
          ),
        ],
      ),
    );
  }
}

class _StatBox extends StatelessWidget {
  final String value, label;
  final Color color;
  const _StatBox({
    required this.value,
    required this.label,
    required this.color,
  });

  @override
  Widget build(BuildContext context) => Expanded(
    child: Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        border: Border.all(color: kBorder),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        children: [
          Text(
            value,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w800,
              color: color,
            ),
          ),
          const SizedBox(height: 3),
          Text(label, style: const TextStyle(fontSize: 9, color: kMuted)),
        ],
      ),
    ),
  );
}

class _ActivityItem extends StatelessWidget {
  final Color color;
  final String label, tag;
  final Color tagBg, tagColor;
  const _ActivityItem({
    required this.color,
    required this.label,
    required this.tag,
    required this.tagBg,
    required this.tagColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 4),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(borderRadius: BorderRadius.circular(5)),
      child: Row(
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              label,
              style: const TextStyle(fontSize: 11, color: kSec),
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            decoration: BoxDecoration(
              color: tagBg,
              borderRadius: BorderRadius.circular(4),
            ),
            child: Text(
              tag,
              style: TextStyle(
                fontSize: 8,
                fontWeight: FontWeight.w700,
                color: tagColor,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Stats Bar ────────────────────────────────────────────────────────────────
class _StatsBar extends StatelessWidget {
  const _StatsBar();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 60, vertical: 40),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border.symmetric(horizontal: BorderSide(color: kBorder)),
      ),
      child: Row(
        children: const [
          _StatItem(num: '50K+', desc: 'Workouts Tracked'),
          _StatItem(num: '99.8%', desc: 'Goal Achievement Rate'),
          _StatItem(num: '30s', desc: 'Average Plan Time'),
          _StatItem(num: '5K+', desc: 'Active Users'),
        ],
      ),
    );
  }
}

class _StatItem extends StatelessWidget {
  final String num, desc;
  const _StatItem({required this.num, required this.desc});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: [
          Text(
            num,
            style: const TextStyle(
              fontSize: 32,
              fontWeight: FontWeight.w800,
              color: Color(0xFF111827),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            desc,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: kMuted,
              letterSpacing: 0.5,
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Features Section ─────────────────────────────────────────────────────────
class _FeaturesSection extends StatelessWidget {
  const _FeaturesSection({super.key});

  static const _features = [
    _FeatureData(
      Icons.fitness_center_rounded,
      'Workout Tracking',
      'Track exercises, reps, and sets. Auto-generate weekly workout programs tailored to your goal.',
      kAcc,
    ),
    _FeatureData(
      Icons.restaurant_menu_rounded,
      'Meal Planning',
      'Get personalized daily meal plans with calculated macros and calorie targets.',
      kGreen,
    ),
    _FeatureData(
      Icons.auto_awesome_rounded,
      'AI Recommendations',
      'AI engine generates smart workout and nutrition suggestions based on your progress.',
      kAmber,
    ),
    _FeatureData(
      Icons.fingerprint_rounded,
      'Body Analysis',
      'Identify BMR, calorie needs, and body composition changes over time.',
      kBlue,
    ),
    _FeatureData(
      Icons.bar_chart_rounded,
      'Calorie Tracking',
      'Compare your intake vs targets. Detect surplus or deficit automatically.',
      Color(0xFFEF4444),
    ),
    _FeatureData(
      Icons.smart_toy_rounded,
      'AI Chat Assistant',
      'Ask questions about your plan in natural language and get instant answers.',
      kAcc2,
    ),
    _FeatureData(
      Icons.trending_up_rounded,
      'Progress Dashboard',
      'Monitor all metrics in a real-time interactive fitness dashboard.',
      kGreen,
    ),
    _FeatureData(
      Icons.settings_suggest_rounded,
      'Auto Suggestions',
      'Get actionable meal swaps and exercise adjustments automatically.',
      kAmber,
    ),
    _FeatureData(
      Icons.track_changes_rounded,
      'Goal Monitoring',
      'Continuous tracking with instant alerts when you drift from your target.',
      kBlue,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      color: kBgAlt,
      padding: const EdgeInsets.symmetric(horizontal: 60, vertical: 80),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
            decoration: BoxDecoration(
              color: kAcc.withOpacity(0.10),
              border: Border.all(color: kAcc.withOpacity(0.3)),
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Text(
              'FEATURES',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: kAcc,
                letterSpacing: 0.8,
              ),
            ),
          ),
          const SizedBox(height: 12),
          const Text(
            'Everything You Need to Stay Fit',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 32,
              fontWeight: FontWeight.w800,
              color: Color(0xFF111827),
            ),
          ),
          const SizedBox(height: 12),
          const Text(
            'Powerful AI tools that plan, track, and optimize your fitness journey automatically.',
            textAlign: TextAlign.center,
            style: TextStyle(color: kMuted, fontSize: 15, height: 1.7),
          ),
          const SizedBox(height: 40),
          LayoutBuilder(
            builder: (ctx, constraints) {
              final crossAxis = constraints.maxWidth > 700 ? 3 : 2;
              return GridView.count(
                crossAxisCount: crossAxis,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisSpacing: 16,
                mainAxisSpacing: 16,
                childAspectRatio: 1.45,
                children: _features.map((f) => _FeatureCard(data: f)).toList(),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _FeatureData {
  final IconData icon;
  final String title, text;
  final Color color;
  const _FeatureData(this.icon, this.title, this.text, this.color);
}

class _FeatureCard extends StatelessWidget {
  final _FeatureData data;
  const _FeatureCard({required this.data});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: kBorder),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── أيقونة بنفس أسلوب Login ──────────────────────────────
          Stack(
            alignment: Alignment.center,
            children: [
              // Glow
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      data.color.withOpacity(0.22),
                      data.color.withOpacity(0.0),
                    ],
                  ),
                ),
              ),
              // Ring
              Container(
                width: 40,
                height: 46,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white,
                  border: Border.all(
                    color: data.color.withOpacity(0.35),
                    width: 1.2,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: data.color.withOpacity(0.18),
                      blurRadius: 12,
                      spreadRadius: -2,
                    ),
                  ],
                ),
              ),
              // Icon با gradient
              Container(
                width: 28,
                height: 32,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [data.color.withOpacity(0.85), data.color],
                  ),
                ),
                child: Icon(data.icon, color: Colors.white, size: 16),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            data.title,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: Color(0xFF111827),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            data.text,
            style: const TextStyle(fontSize: 12, color: kMuted, height: 1.55),
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}

// ─── CTA Section ──────────────────────────────────────────────────────────────
class _CtaSection extends StatelessWidget {
  final VoidCallback onSignup;
  const _CtaSection({required this.onSignup});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 60, vertical: 80),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFF5F3FF), Color(0xFFEEF2FF)],
        ),
      ),
      child: Column(
        children: [
          const Text(
            'Ready to Transform Your Body?',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 36,
              fontWeight: FontWeight.w800,
              color: Color(0xFF111827),
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            'Join thousands of users who trust Finesse to reach their fitness goals faster.',
            textAlign: TextAlign.center,
            style: TextStyle(color: kMuted, fontSize: 15, height: 1.7),
          ),
          const SizedBox(height: 32),
          _PrimaryButton(
            label: 'Start for Free — No Credit Card',
            onTap: onSignup,
            paddingH: 44,
            paddingV: 16,
            fontSize: 16,
          ),
        ],
      ),
    );
  }
}

// ─── Footer ───────────────────────────────────────────────────────────────────
class _Footer extends StatelessWidget {
  const _Footer();

  @override
  Widget build(BuildContext context) {
    return Container(
      color: const Color(0xFF0F0F14),
      padding: const EdgeInsets.fromLTRB(60, 60, 60, 0),
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Expanded(
                flex: 2,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 36,
                          height: 36,
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [kAcc, kAcc2],
                            ),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Icon(
                            Icons.fitness_center_rounded,
                            color: Colors.white,
                            size: 16,
                          ),
                        ),
                        const SizedBox(width: 10),
                        const Text(
                          'Finesse',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
                            color: kAcc,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'AI-powered fitness coaching that builds personalized meal plans and tracks your progress. Reach your goals in seconds.',
                      style: TextStyle(
                        fontSize: 13,
                        color: Color(0xFF4B5880),
                        height: 1.7,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: const [
                        _SocialIcon(Icons.facebook),
                        SizedBox(width: 10),
                        _SocialIcon(Icons.alternate_email),
                        SizedBox(width: 10),
                        _SocialIcon(Icons.business),
                        SizedBox(width: 10),
                        _SocialIcon(Icons.camera_alt),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 40),
              const _FooterCol(
                title: 'Quick Links',
                links: ['Home', 'Features', 'Login', 'Register'],
              ),
              const SizedBox(width: 40),
              const _FooterCol(
                title: 'Features',
                links: [
                  'Workout Tracking',
                  'AI Analysis',
                  'Meal Planning',
                  'Body Analysis',
                ],
              ),
              const SizedBox(width: 40),
              const _FooterCol(
                title: 'Support',
                links: [
                  'Documentation',
                  'API Reference',
                  'Contact',
                  'Privacy Policy',
                ],
              ),
            ],
          ),
          const SizedBox(height: 40),
          const Divider(color: Color(0xFF1A1F2E)),
          const SizedBox(height: 20),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: const [
              Text(
                '© 2026 Finesse. All rights reserved.',
                style: TextStyle(fontSize: 12, color: Color(0xFF3D4660)),
              ),
              Text(
                'Built with ❤️ for Fitness Teams',
                style: TextStyle(fontSize: 12, color: Color(0xFF3D4660)),
              ),
            ],
          ),
          const SizedBox(height: 20),
        ],
      ),
    );
  }
}

class _SocialIcon extends StatelessWidget {
  final IconData icon;
  const _SocialIcon(this.icon);

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 36,
      height: 36,
      decoration: BoxDecoration(
        color: const Color(0xFF1E293B),
        border: Border.all(color: const Color(0xFF334155)),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Icon(icon, color: const Color(0xFF6B7592), size: 14),
    );
  }
}

class _FooterCol extends StatelessWidget {
  final String title;
  final List<String> links;
  const _FooterCol({required this.title, required this.links});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: Color(0xFFE2E8F5),
              letterSpacing: 0.5,
            ),
          ),
          const SizedBox(height: 16),
          ...links.map(
            (l) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Text(
                l,
                style: const TextStyle(fontSize: 13, color: Color(0xFF4B5880)),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Shared Buttons ───────────────────────────────────────────────────────────
class _PrimaryButton extends StatefulWidget {
  final String label;
  final VoidCallback onTap;
  final double paddingH, paddingV, fontSize;
  const _PrimaryButton({
    required this.label,
    required this.onTap,
    this.paddingH = 22,
    this.paddingV = 10,
    this.fontSize = 13,
  });

  @override
  State<_PrimaryButton> createState() => _PrimaryButtonState();
}

class _PrimaryButtonState extends State<_PrimaryButton> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedOpacity(
          duration: const Duration(milliseconds: 150),
          opacity: _hover ? 0.88 : 1.0,
          child: Container(
            padding: EdgeInsets.symmetric(
              horizontal: widget.paddingH,
              vertical: widget.paddingV,
            ),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFFAB9FFB), kAcc, Color(0xFF5B4EE0)],
              ),
              borderRadius: BorderRadius.circular(12),
              boxShadow: [
                BoxShadow(
                  color: kAcc.withOpacity(0.35),
                  blurRadius: 16,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Text(
              widget.label,
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w700,
                fontSize: widget.fontSize,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _OutlineButton extends StatefulWidget {
  final String label;
  final VoidCallback onTap;
  const _OutlineButton({required this.label, required this.onTap});

  @override
  State<_OutlineButton> createState() => _OutlineButtonState();
}

class _OutlineButtonState extends State<_OutlineButton> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          padding: const EdgeInsets.symmetric(horizontal: 36, vertical: 14),
          decoration: BoxDecoration(
            color: _hover ? kBgAlt : Colors.transparent,
            border: Border.all(color: kBorder),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            widget.label,
            style: const TextStyle(
              color: kSec,
              fontWeight: FontWeight.w700,
              fontSize: 15,
            ),
          ),
        ),
      ),
    );
  }
}
