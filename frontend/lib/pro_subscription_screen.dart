import 'package:flutter/material.dart';

import '../services/subscription_service.dart';

extension _SubscriptionInfoStatusLabel on SubscriptionInfo {
  String get statusLabelEn {
    if (isPro && reason == 'trial') return 'Free Pro trial';
    if (isPro && reason == 'paid') return 'Paid Pro';
    if (isPro && reason == 'admin_grant') return 'Pro granted by admin';
    if (isPro && reason == 'staff') return 'Staff access';
    if (reason == 'trial_expired') return 'Free trial expired';
    if (reason == 'paid_expired') return 'Paid plan expired';
    if (needsUpgrade) return 'Pro required';
    return 'Free';
  }
}

const _accent = Color(0xFF7C6EFA);
const _accentEnd = Color(0xFF9B6EFA);

class ProSubscriptionScreen extends StatefulWidget {
  final String token;
  final SubscriptionInfo? initial;

  const ProSubscriptionScreen({super.key, required this.token, this.initial});

  @override
  State<ProSubscriptionScreen> createState() => _ProSubscriptionScreenState();
}

class _ProSubscriptionScreenState extends State<ProSubscriptionScreen> {
  SubscriptionInfo? _sub;
  bool _stripeEnabled = false;
  bool _demoEnabled = false;
  bool _loading = true;
  bool _busy = false;
  String? _error;
  int _months = 1;

  @override
  void initState() {
    super.initState();
    _sub = widget.initial;
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      SubscriptionInfo? returnedFromStripe;
      try {
        returnedFromStripe = await SubscriptionService.handleReturnFromStripe(
          widget.token,
        );
      } catch (_) {
        returnedFromStripe = null;
      }
      if (!mounted) return;
      if (returnedFromStripe != null) {
        setState(() {
          _sub = returnedFromStripe;
          _stripeEnabled = true;
          _loading = false;
        });
        return;
      }

      final r = await SubscriptionService.fetchStatus(widget.token);
      if (!mounted) return;
      setState(() {
        _sub = r.subscription;
        _stripeEnabled = r.stripeEnabled;
        _demoEnabled = r.paymentDemoEnabled;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  Future<void> _payWithStripe() async {
    setState(() => _busy = true);
    try {
      final checkout = await SubscriptionService.startCheckout(
        widget.token,
        months: _months,
      );
      final opened = await SubscriptionService.openCheckoutUrl(
        checkout.checkoutUrl,
      );
      if (!mounted) return;
      setState(() => _busy = false);
      if (!opened) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not open payment page')),
        );
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _busy = false);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }

  Future<void> _demoSubscribe() async {
    setState(() => _busy = true);
    try {
      final s = await SubscriptionService.subscribe(
        widget.token,
        months: _months,
      );
      if (!mounted) return;
      setState(() {
        _sub = s;
        _busy = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Pro activated (demo mode)')),
      );
      Navigator.pop(context, s);
    } catch (e) {
      if (!mounted) return;
      setState(() => _busy = false);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final sub = _sub;

    return Scaffold(
      backgroundColor: scheme.surface,
      appBar: AppBar(
        title: const Text('Finesse Pro'),
        backgroundColor: scheme.surface,
        centerTitle: true,
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: _accent))
          : _error != null
          ? _ErrorState(message: _error!, onRetry: _load)
          : sub == null
          ? const SizedBox.shrink()
          : ListView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
              children: [
                _HeroBanner(sub: sub),
                const SizedBox(height: 24),
                _FeaturesSection(sub: sub),
                const SizedBox(height: 28),
                if (sub.isPro) ...[
                  _ActivePlanCard(sub: sub),
                  if (sub.reason == 'trial' && sub.daysRemaining != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 16),
                      child: Text(
                        '${sub.daysRemaining} days remaining in free trial',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: scheme.onSurfaceVariant),
                      ),
                    ),
                  if (_stripeEnabled) ...[
                    const SizedBox(height: 24),
                    Text(
                      'You can subscribe early before the trial expires',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: scheme.onSurfaceVariant),
                    ),
                    const SizedBox(height: 16),
                    _PricingCard(
                      sub: sub,
                      months: _months,
                      onMonthsChanged: (m) => setState(() => _months = m),
                    ),
                    const SizedBox(height: 20),
                    _StripePayButton(busy: _busy, onPressed: _payWithStripe),
                  ],
                ] else ...[
                  Text(
                    sub.reason == 'trial_expired' ||
                            sub.reason == 'paid_expired'
                        ? 'Your subscription has expired. Renew to continue.'
                        : 'Choose your plan and pay securely',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: scheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: 20),
                  _PricingCard(
                    sub: sub,
                    months: _months,
                    onMonthsChanged: (m) => setState(() => _months = m),
                  ),
                  const SizedBox(height: 24),
                  if (_stripeEnabled) ...[
                    _StripePayButton(busy: _busy, onPressed: _payWithStripe),
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.lock_rounded,
                          size: 16,
                          color: scheme.outline,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          'دفع آمن عبر Stripe · Visa · Mastercard',
                          style: TextStyle(
                            fontSize: 12,
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ] else if (_demoEnabled) ...[
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton(
                        onPressed: _busy ? null : _demoSubscribe,
                        style: FilledButton.styleFrom(
                          backgroundColor: _accent,
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        child: const Text('Enable Trial (No Payment Required)'),
                      ),
                    ),
                  ] else if (sub.paymentInstructions.isNotEmpty) ...[
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: scheme.surfaceContainerHighest,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Text(
                        sub.paymentInstructions,
                        style: TextStyle(
                          color: scheme.onSurfaceVariant,
                          height: 1.5,
                        ),
                      ),
                    ),
                  ],
                ],
              ],
            ),
    );
  }
}

class _HeroBanner extends StatelessWidget {
  final SubscriptionInfo sub;
  const _HeroBanner({required this.sub});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: const LinearGradient(
          colors: [_accent, _accentEnd],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: [
          BoxShadow(
            color: _accent.withValues(alpha: 0.35),
            blurRadius: 24,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.2),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.workspace_premium_rounded,
              color: Colors.white,
              size: 40,
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            'Finesse Pro',
            style: TextStyle(
              color: Colors.white,
              fontSize: 28,
              fontWeight: FontWeight.w900,
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            sub.statusLabelAr,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.92),
              fontSize: 15,
            ),
          ),
        ],
      ),
    );
  }
}

class _FeaturesSection extends StatelessWidget {
  final SubscriptionInfo sub;
  const _FeaturesSection({required this.sub});

  @override
  Widget build(BuildContext context) {
    final items = sub.proFeaturesLabel
        .split(',')
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();
    final list = items.isEmpty
        ? [
            'Smart AI coach',
            'Custom Exercise Generator',
            'Video Calls with Support',
          ]
        : items;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'What do you get with Pro?',
          style: Theme.of(
            context,
          ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 12),
        ...list.map(
          (t) => Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: _accent.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(
                    Icons.check_rounded,
                    color: _accent,
                    size: 18,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    t,
                    style: const TextStyle(fontSize: 15, height: 1.3),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _PricingCard extends StatelessWidget {
  final SubscriptionInfo sub;
  final int months;
  final ValueChanged<int> onMonthsChanged;

  const _PricingCard({
    required this.sub,
    required this.months,
    required this.onMonthsChanged,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final total = sub.totalForMonths(months);

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _accent.withValues(alpha: 0.25), width: 1.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                sub.priceMonthly,
                style: const TextStyle(
                  fontSize: 36,
                  fontWeight: FontWeight.w900,
                  color: _accent,
                  height: 1,
                ),
              ),
              const SizedBox(width: 4),
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Text(
                  '${sub.currency} / month',
                  style: TextStyle(
                    color: scheme.onSurfaceVariant,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            'Subscription Duration',
            style: TextStyle(
              fontWeight: FontWeight.w700,
              color: scheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            children: [1, 3, 6, 12].map((m) {
              final selected = months == m;
              return ChoiceChip(
                label: Text('$m ${m == 1 ? 'month' : 'months'}'),
                selected: selected,
                onSelected: (_) => onMonthsChanged(m),
                selectedColor: _accent.withValues(alpha: 0.2),
                labelStyle: TextStyle(
                  fontWeight: FontWeight.w700,
                  color: selected ? _accent : scheme.onSurface,
                ),
                side: BorderSide(
                  color: selected ? _accent : scheme.outlineVariant,
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 16),
          Divider(color: scheme.outlineVariant.withValues(alpha: 0.5)),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Total',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
              ),
              Text(
                '$total ${sub.currency}',
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w900,
                  color: _accent,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _StripePayButton extends StatelessWidget {
  final bool busy;
  final VoidCallback onPressed;

  const _StripePayButton({required this.busy, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 54,
      child: FilledButton.icon(
        onPressed: busy ? null : onPressed,
        style: FilledButton.styleFrom(
          backgroundColor: const Color(0xFF635BFF),
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          elevation: 2,
        ),
        icon: busy
            ? const SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Colors.white,
                ),
              )
            : const Icon(Icons.credit_card_rounded),
        label: Text(
          busy ? 'Redirecting...' : 'Pay Now with Stripe',
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
        ),
      ),
    );
  }
}

class _ActivePlanCard extends StatelessWidget {
  final SubscriptionInfo sub;
  const _ActivePlanCard({required this.sub});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: const Color(0xFF10B981).withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: const Color(0xFF10B981).withValues(alpha: 0.35),
        ),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.verified_rounded,
            color: Color(0xFF10B981),
            size: 32,
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  sub.statusLabelEn,
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 16,
                  ),
                ),
                if (sub.daysRemaining != null && sub.isPro)
                  Text(
                    '${sub.daysRemaining} days remaining',
                    style: TextStyle(
                      color: scheme.onSurfaceVariant,
                      fontSize: 13,
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ErrorState extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const _ErrorState({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: 16),
            FilledButton(onPressed: onRetry, child: const Text('Retry')),
          ],
        ),
      ),
    );
  }
}
