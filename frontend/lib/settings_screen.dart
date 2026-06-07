import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../app_theme.dart';
import '../theme/finesse_brand.dart';
import '../services/profile_api.dart';
import 'login_screen.dart';
import 'reminders_screen.dart';
import 'profile_screen.dart';
import 'admin/admin_shell_screen.dart';
import 'admin/staff_support_inbox_screen.dart';
import 'admin/admin_ui_shared.dart';
import '../services/auth_prefs.dart';
import 'support_chat_screen.dart';
import 'pro_subscription_screen.dart';
import '../services/subscription_service.dart';

// ─── Accent ───────────────────────────────────────────────────────────────────
const _accentStart = Color(0xFF7C6EFA);
const _accentEnd = Color(0xFF9B6EFA);

// ─── Palette ──────────────────────────────────────────────────────────────────
class _Palette {
  final Color scaffold;
  final Color appBar;
  final Color card;
  final Color divider;
  final Color iconBg;
  final Color textPrimary;
  final Color textSecondary;
  final Color textCaption;
  final Color destructive;
  final bool isDark;

  const _Palette({
    required this.scaffold,
    required this.appBar,
    required this.card,
    required this.divider,
    required this.iconBg,
    required this.textPrimary,
    required this.textSecondary,
    required this.textCaption,
    required this.destructive,
    required this.isDark,
  });

  factory _Palette.of(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return dark ? _Palette._dark() : _Palette._light();
  }

  factory _Palette._dark() => const _Palette(
    scaffold: Color(0xFF0F0F14),
    appBar: Color(0xFF0F0F14),
    card: Color(0xFF1E1E2E),
    divider: Color(0x0FFFFFFF),
    iconBg: Color(0xFF252535),
    textPrimary: Color(0xDEFFFFFF),
    textSecondary: Color(0x99FFFFFF),
    textCaption: Color(0x55FFFFFF),
    destructive: Color(0xFFFF6B6B),
    isDark: true,
  );

  factory _Palette._light() => const _Palette(
    scaffold: Color(0xFFF5F5F7),
    appBar: Color(0xFFFFFFFF),
    card: Color(0xFFFFFFFF),
    divider: Color(0x14000000),
    iconBg: Color(0xFFF0F0F5),
    textPrimary: Color(0xFF111111),
    textSecondary: Color(0x99000000),
    textCaption: Color(0x55000000),
    destructive: Color(0xFFD93025),
    isDark: false,
  );
}

// ─── Screen ───────────────────────────────────────────────────────────────────
class SettingsScreen extends StatefulWidget {
  final String token;
  final String email;
  final String userName;
  final String? userRole;

  const SettingsScreen({
    super.key,
    required this.token,
    required this.email,
    required this.userName,
    this.userRole,
  });

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool? _darkOverride;
  String _languageCode = 'en';
  String _resolvedRole = 'user';
  String? _profileImage; // ← الصورة المحفوظة كـ base64 data-url

  @override
  void initState() {
    super.initState();
    _loadPrefs();
  }

  Future<void> _loadPrefs() async {
    final prefs = await SharedPreferences.getInstance();
    final dark = await AppThemeController.isDarkOverride();
    final lang = prefs.getString('finesse_language') ?? 'en';
    final cached = prefs.getString(AuthPrefs.userRoleKey);
    final role = (widget.userRole ?? cached ?? 'user').toString().toLowerCase();

    // ── جيب الصورة من السيرفر ──────────────────────────────────────────────
    final user = await ProfileApi.fetchUser(widget.token);
    final photo = user?['profile_image']?.toString();

    if (mounted) {
      setState(() {
        _darkOverride = dark;
        _languageCode = lang;
        _resolvedRole = role;
        _profileImage = (photo?.isNotEmpty ?? false) ? photo : null;
      });
    }
  }

  Future<void> _setLanguage(String code) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('finesse_language', code);
    setState(() => _languageCode = code);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Language preference saved.')),
      );
    }
  }

  Future<void> _logout() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) {
        final p = _Palette.of(ctx);
        return Dialog(
          backgroundColor: p.card,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
          insetPadding: EdgeInsets.symmetric(
            horizontal: MediaQuery.sizeOf(ctx).width > 900 ? 400 : 24,
            vertical: 24,
          ),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    color: p.destructive.withValues(alpha: 0.10),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Icon(
                    Icons.logout_rounded,
                    color: p.destructive,
                    size: 26,
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  'Log out?',
                  style: TextStyle(
                    color: p.textPrimary,
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  "You'll need to sign in again to use Finesse.",
                  textAlign: TextAlign.center,
                  style: TextStyle(color: p.textSecondary, fontSize: 13),
                ),
                const SizedBox(height: 24),
                Row(
                  children: [
                    Expanded(
                      child: GestureDetector(
                        onTap: () => Navigator.pop(ctx, false),
                        child: Container(
                          height: 46,
                          decoration: BoxDecoration(
                            color: p.iconBg,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: p.divider),
                          ),
                          child: Center(
                            child: Text(
                              'Cancel',
                              style: TextStyle(
                                color: p.textPrimary,
                                fontWeight: FontWeight.w600,
                                fontSize: 14,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: GestureDetector(
                        onTap: () => Navigator.pop(ctx, true),
                        child: Container(
                          height: 46,
                          decoration: BoxDecoration(
                            color: p.destructive.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: p.destructive.withValues(alpha: 0.30),
                            ),
                          ),
                          child: Center(
                            child: Text(
                              'Log out',
                              style: TextStyle(
                                color: p.destructive,
                                fontWeight: FontWeight.w700,
                                fontSize: 14,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
    if (ok != true || !mounted) return;
    await AuthPrefs.clearSession();
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (_) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = _Palette.of(context);
    final useDark = Theme.of(context).brightness == Brightness.dark;
    final screenW = MediaQuery.sizeOf(context).width;
    final isWide = screenW > 640;
    final hPad = isWide ? (screenW - 600) / 2 : 20.0;

    return Scaffold(
      backgroundColor: p.scaffold,
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            // ── AppBar ──────────────────────────────────────────────────────
            SliverPersistentHeader(
              pinned: true,
              delegate: _SliverAppBarDelegate(
                palette: p,
                onBack: () => Navigator.maybePop(context),
              ),
            ),

            SliverPadding(
              padding: EdgeInsets.fromLTRB(hPad, 20, hPad, 48),
              sliver: SliverList(
                delegate: SliverChildListDelegate([
                  // ── Profile card ─────────────────────────────────────────
                  _ProfileCard(
                    palette: p,
                    name: widget.userName,
                    email: widget.email,
                    role: _resolvedRole,
                    profileImage: _profileImage, // ← مرّر الصورة
                  ),
                  const SizedBox(height: 28),

                  // ── Appearance ───────────────────────────────────────────
                  _SectionLabel(label: 'Appearance', palette: p),
                  const SizedBox(height: 10),
                  _SettingsCard(
                    palette: p,
                    children: [
                      _SwitchRow(
                        palette: p,
                        icon: Icons.dark_mode_rounded,
                        iconColor: const Color(0xFF7C6EFA),
                        title: 'Dark mode',
                        subtitle: _darkOverride == null
                            ? 'Using system default'
                            : (useDark ? 'Enabled' : 'Disabled'),
                        value: useDark,
                        onChanged: (v) async {
                          await AppThemeController.setDarkMode(v);
                          setState(() => _darkOverride = v);
                        },
                      ),
                      _Divider(palette: p),
                      _TileRow(
                        palette: p,
                        icon: Icons.brightness_auto_rounded,
                        iconColor: const Color(0xFF06B6D4),
                        title: 'Use system theme',
                        subtitle: 'Follow OS light / dark setting',
                        onTap: () async {
                          await AppThemeController.useSystemTheme();
                          setState(() => _darkOverride = null);
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),

                  // ── Language ─────────────────────────────────────────────
                  _SectionLabel(label: 'Language', palette: p),
                  const SizedBox(height: 10),
                  _SettingsCard(
                    palette: p,
                    children: [
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 4,
                        ),
                        child: Row(
                          children: [
                            _IconChip(
                              icon: Icons.language_rounded,
                              color: const Color(0xFF10B981),
                              palette: p,
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'App language',
                                    style: TextStyle(
                                      color: p.textPrimary,
                                      fontSize: 14,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    'Stored for future localization',
                                    style: TextStyle(
                                      color: p.textSecondary,
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            _LanguageDropdown(
                              palette: p,
                              value: _languageCode,
                              onChanged: _setLanguage,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),

                  // ── App ──────────────────────────────────────────────────
                  _SectionLabel(label: 'App', palette: p),
                  const SizedBox(height: 10),
                  _SettingsCard(
                    palette: p,
                    children: [
                      if (!finesseStaffHubEligible(_resolvedRole)) ...[
                        _TileRow(
                          palette: p,
                          icon: Icons.workspace_premium_rounded,
                          iconColor: const Color(0xFF7C6EFA),
                          title: 'Finesse Pro',
                          subtitle: 'Free trial, then monthly subscription',
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) =>
                                  ProSubscriptionScreen(token: widget.token),
                            ),
                          ),
                        ),
                        _Divider(palette: p),
                      ],
                      if (finesseStaffHubEligible(_resolvedRole)) ...[
                        _TileRow(
                          palette: p,
                          icon: Icons.admin_panel_settings_rounded,
                          iconColor: const Color(0xFFF59E0B),
                          title: _resolvedRole == 'admin'
                              ? 'Admin dashboard'
                              : _resolvedRole == 'coach'
                              ? 'Coach workspace'
                              : 'Nutrition workspace',
                          subtitle: _resolvedRole == 'admin'
                              ? 'Usage stats & member roles'
                              : _resolvedRole == 'coach'
                              ? 'Members & exercise catalog'
                              : 'Members & meals / categories',
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => AdminShellScreen(
                                token: widget.token,
                                viewerRole: _resolvedRole,
                              ),
                            ),
                          ),
                        ),
                        _Divider(palette: p),
                      ],
                      _TileRow(
                        palette: p,
                        icon: Icons.notifications_active_outlined,
                        iconColor: const Color(0xFFEF4444),
                        title: 'Notifications & reminders',
                        subtitle: 'Manage your alerts',
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => RemindersScreen(
                              token: widget.token,
                              userEmail: widget.email,
                            ),
                          ),
                        ),
                      ),
                      _Divider(palette: p),
                      _TileRow(
                        palette: p,
                        icon: Icons.person_outline_rounded,
                        iconColor: const Color(0xFF7C6EFA),
                        title: 'My profile',
                        subtitle: 'Photo, stats & goal',
                        onTap: () async {
                          await Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) =>
                                  ProfileScreen(token: widget.token),
                            ),
                          );
                          // ← أعد تحميل الصورة لما يرجع من Profile
                          _loadPrefs();
                        },
                      ),
                      _Divider(palette: p),
                      _TileRow(
                        palette: p,
                        icon: Icons.support_agent_rounded,
                        iconColor: const Color(0xFF06B6D4),
                        title: 'Chat with support',
                        subtitle: _resolvedRole == 'user'
                            ? 'Also on Home — message Coach, Nutritionist, or Admin'
                            : 'Also on Home — staff support inbox',
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) =>
                                finesseStaffHubEligible(_resolvedRole)
                                ? StaffSupportInboxScreen(
                                    token: widget.token,
                                    viewerRole: _resolvedRole,
                                  )
                                : SupportChatScreen(token: widget.token),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 32),

                  // ── Logout ───────────────────────────────────────────────
                  _LogoutButton(palette: p, onTap: _logout),
                  const SizedBox(height: 8),
                  Center(
                    child: Text(
                      'Finesse · v1.0',
                      style: TextStyle(color: p.textCaption, fontSize: 11),
                    ),
                  ),
                ]),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Sliver AppBar ────────────────────────────────────────────────────────────
class _SliverAppBarDelegate extends SliverPersistentHeaderDelegate {
  final _Palette palette;
  final VoidCallback onBack;

  const _SliverAppBarDelegate({required this.palette, required this.onBack});

  @override
  double get minExtent => 64;
  @override
  double get maxExtent => 64;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    final p = palette;
    return Container(
      height: 64,
      decoration: BoxDecoration(
        color: p.appBar,
        border: Border(bottom: BorderSide(color: p.divider, width: 0.5)),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: [
          GestureDetector(
            onTap: onBack,
            child: Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: p.iconBg,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                Icons.arrow_back_ios_new_rounded,
                color: p.textSecondary,
                size: 16,
              ),
            ),
          ),
          const SizedBox(width: 14),
          Text(
            'Settings',
            style: TextStyle(
              color: p.textPrimary,
              fontSize: 18,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.4,
            ),
          ),
        ],
      ),
    );
  }

  @override
  bool shouldRebuild(_SliverAppBarDelegate old) =>
      old.palette.isDark != palette.isDark;
}

// ─── Profile card ─────────────────────────────────────────────────────────────
class _ProfileCard extends StatelessWidget {
  final _Palette palette;
  final String name;
  final String email;
  final String role;
  final String? profileImage; // base64 data-url أو null

  const _ProfileCard({
    required this.palette,
    required this.name,
    required this.email,
    required this.role,
    this.profileImage,
  });

  /// يحوّل data-url إلى Uint8List بأمان
  static Uint8List? _decode(String? raw) {
    if (raw == null || raw.isEmpty) return null;
    try {
      final comma = raw.indexOf(',');
      final b64 = comma >= 0 ? raw.substring(comma + 1) : raw;
      return base64Decode(b64);
    } catch (_) {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = palette;
    final initials = name.isNotEmpty ? name[0].toUpperCase() : '?';
    final roleLabel = switch (role) {
      'admin' => 'Administrator',
      'coach' => 'Coach',
      'nutritionist' => 'Nutritionist',
      _ => 'Member',
    };
    final imgBytes = _decode(profileImage);

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: p.card,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: p.divider, width: 0.5),
        boxShadow: p.isDark
            ? null
            : [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.05),
                  blurRadius: 12,
                  offset: const Offset(0, 2),
                ),
              ],
      ),
      child: Row(
        children: [
          // ── Avatar ──────────────────────────────────────────────────────
          Container(
            width: 58,
            height: 58,
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [_accentStart, _accentEnd],
              ),
            ),
            child: ClipOval(
              child: imgBytes != null
                  // ✅ عرض الصورة الحقيقية
                  ? Image.memory(
                      imgBytes,
                      fit: BoxFit.cover,
                      width: 58,
                      height: 58,
                    )
                  // ✅ fallback: الحرف الأول
                  : Center(
                      child: Text(
                        initials,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 22,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
            ),
          ),
          const SizedBox(width: 14),

          // ── Info ────────────────────────────────────────────────────────
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  style: TextStyle(
                    color: p.textPrimary,
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  email,
                  style: TextStyle(color: p.textSecondary, fontSize: 12),
                ),
                const SizedBox(height: 6),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: _accentStart.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    roleLabel,
                    style: TextStyle(
                      color: _accentEnd.withValues(alpha: 0.9),
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Icon(Icons.chevron_right_rounded, color: p.textCaption, size: 20),
        ],
      ),
    );
  }
}

// ─── Section label ────────────────────────────────────────────────────────────
class _SectionLabel extends StatelessWidget {
  final String label;
  final _Palette palette;

  const _SectionLabel({required this.label, required this.palette});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 4),
      child: Text(
        label.toUpperCase(),
        style: TextStyle(
          color: palette.textCaption,
          fontSize: 11,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.8,
        ),
      ),
    );
  }
}

// ─── Settings card ────────────────────────────────────────────────────────────
class _SettingsCard extends StatelessWidget {
  final _Palette palette;
  final List<Widget> children;

  const _SettingsCard({required this.palette, required this.children});

  @override
  Widget build(BuildContext context) {
    final p = palette;
    return Container(
      decoration: BoxDecoration(
        color: p.card,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: p.divider, width: 0.5),
        boxShadow: p.isDark
            ? null
            : [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.05),
                  blurRadius: 12,
                  offset: const Offset(0, 2),
                ),
              ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: Column(mainAxisSize: MainAxisSize.min, children: children),
      ),
    );
  }
}

// ─── Icon chip ────────────────────────────────────────────────────────────────
class _IconChip extends StatelessWidget {
  final IconData icon;
  final Color color;
  final _Palette palette;

  const _IconChip({
    required this.icon,
    required this.color,
    required this.palette,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 38,
      height: 38,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(11),
      ),
      child: Icon(icon, color: color, size: 20),
    );
  }
}

// ─── Tile row ─────────────────────────────────────────────────────────────────
class _TileRow extends StatelessWidget {
  final _Palette palette;
  final IconData icon;
  final Color iconColor;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _TileRow({
    required this.palette,
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final p = palette;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
          child: Row(
            children: [
              _IconChip(icon: icon, color: iconColor, palette: p),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        color: p.textPrimary,
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: TextStyle(color: p.textSecondary, fontSize: 12),
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right_rounded, color: p.textCaption, size: 20),
            ],
          ),
        ),
      ),
    );
  }
}

// ─── Switch row ───────────────────────────────────────────────────────────────
class _SwitchRow extends StatelessWidget {
  final _Palette palette;
  final IconData icon;
  final Color iconColor;
  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  const _SwitchRow({
    required this.palette,
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final p = palette;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(
        children: [
          _IconChip(icon: icon, color: iconColor, palette: p),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    color: p.textPrimary,
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: TextStyle(color: p.textSecondary, fontSize: 12),
                ),
              ],
            ),
          ),
          Switch(
            value: value,
            onChanged: onChanged,
            activeColor: _accentStart,
            activeTrackColor: _accentStart.withValues(alpha: 0.3),
          ),
        ],
      ),
    );
  }
}

// ─── Divider ──────────────────────────────────────────────────────────────────
class _Divider extends StatelessWidget {
  final _Palette palette;
  const _Divider({required this.palette});

  @override
  Widget build(BuildContext context) {
    return Divider(
      height: 0.5,
      thickness: 0.5,
      color: palette.divider,
      indent: 68,
    );
  }
}

// ─── Language dropdown ────────────────────────────────────────────────────────
class _LanguageDropdown extends StatelessWidget {
  final _Palette palette;
  final String value;
  final ValueChanged<String> onChanged;

  const _LanguageDropdown({
    required this.palette,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final p = palette;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: p.iconBg,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: p.divider, width: 0.5),
      ),
      child: DropdownButton<String>(
        value: value,
        underline: const SizedBox.shrink(),
        isDense: true,
        dropdownColor: p.card,
        style: TextStyle(color: p.textPrimary, fontSize: 13),
        icon: Icon(Icons.expand_more_rounded, color: p.textSecondary, size: 16),
        items: [
          DropdownMenuItem(
            value: 'en',
            child: Text('English', style: TextStyle(color: p.textPrimary)),
          ),
          DropdownMenuItem(
            value: 'ar',
            child: Text('العربية', style: TextStyle(color: p.textPrimary)),
          ),
        ],
        onChanged: (v) {
          if (v != null) onChanged(v);
        },
      ),
    );
  }
}

// ─── Logout button ────────────────────────────────────────────────────────────
class _LogoutButton extends StatelessWidget {
  final _Palette palette;
  final VoidCallback onTap;

  const _LogoutButton({required this.palette, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final p = palette;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        height: 52,
        decoration: BoxDecoration(
          color: p.destructive.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: p.destructive.withValues(alpha: 0.25),
            width: 0.5,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.logout_rounded, color: p.destructive, size: 18),
            const SizedBox(width: 8),
            Text(
              'Log out',
              style: TextStyle(
                color: p.destructive,
                fontSize: 15,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
