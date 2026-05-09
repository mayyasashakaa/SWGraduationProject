import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../services/meal_intake_service.dart';
import '../theme/finesse_brand.dart';
import '../theme/finesse_theme.dart';

/// Opens bottom sheet to log a custom snack / meal (no [meal_id]).
Future<void> showCustomMealIntakeSheet({
  required BuildContext context,
  required String token,
  required VoidCallback onChanged,
  int defaultCalories = 200,
}) async {
  final calCtrl = TextEditingController(text: "$defaultCalories");
  final noteCtrl = TextEditingController();
  final dark = FinesseTheme.isDark(context);

  final ok = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) {
      final scheme = Theme.of(ctx).colorScheme;
      return Container(
        decoration: BoxDecoration(
          color: dark ? const Color(0xFF1E293B) : Colors.white,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
        ),
        padding: EdgeInsets.fromLTRB(24, 12, 24, MediaQuery.viewInsetsOf(ctx).bottom + 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: scheme.onSurface.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 24),
            Text(
              "LOG REFUEL",
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w900, letterSpacing: 2, color: scheme.primary),
            ),
            const SizedBox(height: 24),
            TextField(
              controller: calCtrl,
              keyboardType: TextInputType.number,
              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 18, color: scheme.onSurface),
              textAlign: TextAlign.center,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: InputDecoration(
                suffixText: "kcal",
                hintText: "Calories",
                filled: true,
                fillColor: scheme.onSurface.withValues(alpha: 0.05),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(20), borderSide: BorderSide.none),
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: noteCtrl,
              style: TextStyle(fontSize: 15, color: scheme.onSurface),
              decoration: InputDecoration(
                hintText: "What did you have? (optional)",
                prefixIcon: const Icon(Icons.edit_note_rounded),
                filled: true,
                fillColor: scheme.onSurface.withValues(alpha: 0.05),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(20), borderSide: BorderSide.none),
              ),
            ),
            const SizedBox(height: 32),
            Container(
              decoration: BoxDecoration(
                gradient: const LinearGradient(colors: [Color(0xFF34D399), Color(0xFF10B981)]),
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(color: const Color(0xFF10B981).withValues(alpha: 0.3), blurRadius: 15, offset: const Offset(0, 5)),
                ],
              ),
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  borderRadius: BorderRadius.circular(20),
                  onTap: () => Navigator.pop(ctx, true),
                  child: const Padding(
                    padding: EdgeInsets.symmetric(vertical: 18),
                    child: Center(
                      child: Text("SAVE LOG", style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, letterSpacing: 1.5, fontSize: 14)),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      );
    },
  );

  if (ok != true || !context.mounted) return;
  final c = int.tryParse(calCtrl.text.trim());
  if (c == null || c < 1) return;
  final success = await MealIntakeService.log(token: token, mealId: null, calories: c, note: noteCtrl.text.trim().isEmpty ? null : noteCtrl.text.trim());
  if (success) onChanged();
}

class MealLogTile extends StatelessWidget {
  final String token;
  final IconData icon;
  final String mealType;
  final String name;
  final int plannedCalories;
  final String? categoryName;
  final int? mealId;
  final bool isSuggested;
  final Map<String, dynamic>? loggedIntake;
  final VoidCallback onChanged;

  const MealLogTile({
    super.key,
    required this.token,
    required this.icon,
    required this.mealType,
    required this.name,
    required this.plannedCalories,
    this.categoryName,
    this.mealId,
    this.isSuggested = false,
    this.loggedIntake,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final dark = FinesseTheme.isDark(context);
    final scheme = Theme.of(context).colorScheme;
    final logged = loggedIntake != null;
    final loggedCal = logged ? (loggedIntake!["calories"] as num).toInt() : 0;

    return Container(
      decoration: BoxDecoration(
        color: dark ? Colors.white.withValues(alpha: 0.05) : Colors.white,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: logged ? const Color(0xFF10B981).withValues(alpha: 0.3) : Colors.white.withValues(alpha: 0.1)),
        boxShadow: [
          BoxShadow(
            color: (logged ? const Color(0xFF10B981) : Colors.black).withValues(alpha: 0.05),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(28),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(20),
              child: Row(
                children: [
                  Container(
                    width: 56,
                    height: 56,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: logged
                            ? [const Color(0xFF34D399), const Color(0xFF10B981)]
                            : [const Color(0xFF6366F1), const Color(0xFF4F46E5)],
                      ),
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: Icon(logged ? Icons.check_rounded : icon, color: Colors.white, size: 28),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          mealType.toUpperCase(),
                          style: TextStyle(fontSize: 10, fontWeight: FontWeight.w900, letterSpacing: 1.2, color: scheme.onSurface.withValues(alpha: 0.4)),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          name,
                          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: scheme.onSurface, height: 1.2),
                        ),
                        if (categoryName != null)
                          Text(categoryName!, style: TextStyle(fontSize: 12, color: scheme.onSurface.withValues(alpha: 0.5))),
                      ],
                    ),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text("$plannedCalories", style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: scheme.onSurface)),
                      const Text("kcal", style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: Colors.grey)),
                    ],
                  ),
                ],
              ),
            ),
            if (logged)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                color: const Color(0xFF10B981).withValues(alpha: 0.1),
                child: Row(
                  children: [
                    const Icon(Icons.bolt_rounded, size: 16, color: Color(0xFF10B981)),
                    const SizedBox(width: 8),
                    Text(
                      "CONSUMED: $loggedCal kcal",
                      style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w900, color: Color(0xFF10B981), letterSpacing: 0.5),
                    ),
                    const Spacer(),
                    GestureDetector(
                      onTap: () => _undo(context),
                      child: Text(
                        "UNDO",
                        style: TextStyle(fontSize: 11, fontWeight: FontWeight.w900, color: scheme.onSurface.withValues(alpha: 0.4), letterSpacing: 1),
                      ),
                    ),
                  ],
                ),
              )
            else
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                child: Row(
                  children: [
                    Expanded(
                      child: _ActionBtn(
                        label: mealId != null && !isSuggested ? "I ATE THIS" : "LOG IT",
                        onPressed: () => _showLogSheet(context, initialCalories: plannedCalories, asPlanned: mealId != null && !isSuggested),
                        primary: true,
                      ),
                    ),
                    if (mealId != null && !isSuggested) ...[
                      const SizedBox(width: 12),
                      Expanded(
                        child: _ActionBtn(
                          label: "CUSTOM",
                          onPressed: () => _showLogSheet(context, initialCalories: plannedCalories, asPlanned: false),
                          primary: false,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _showLogSheet(BuildContext context, {required int initialCalories, bool asPlanned = false}) async {
    final calCtrl = TextEditingController(text: "$initialCalories");
    final noteCtrl = TextEditingController();
    final dark = FinesseTheme.isDark(context);

    final ok = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        final scheme = Theme.of(ctx).colorScheme;
        return Container(
          decoration: BoxDecoration(
            color: dark ? const Color(0xFF1E293B) : Colors.white,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
          ),
          padding: EdgeInsets.fromLTRB(24, 12, 24, MediaQuery.viewInsetsOf(ctx).bottom + 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(child: Container(width: 40, height: 4, decoration: BoxDecoration(color: scheme.onSurface.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(2)))),
              const SizedBox(height: 24),
              Text(asPlanned ? "CONFIRM MEAL" : "CUSTOM LOG", textAlign: TextAlign.center, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w900, letterSpacing: 2, color: scheme.primary)),
              const SizedBox(height: 8),
              Text(name, textAlign: TextAlign.center, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: scheme.onSurface)),
              const SizedBox(height: 24),
              TextField(
                controller: calCtrl,
                keyboardType: TextInputType.number,
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 18, color: scheme.onSurface),
                textAlign: TextAlign.center,
                decoration: InputDecoration(suffixText: "kcal", filled: true, fillColor: scheme.onSurface.withValues(alpha: 0.05), border: OutlineInputBorder(borderRadius: BorderRadius.circular(20), borderSide: BorderSide.none)),
              ),
              TextField(
                controller: noteCtrl,
                style: TextStyle(fontSize: 15, color: scheme.onSurface),
                decoration: InputDecoration(
                  hintText: "Note (optional)",
                  prefixIcon: const Icon(Icons.edit_note_rounded),
                  filled: true,
                  fillColor: scheme.onSurface.withValues(alpha: 0.05),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(20), borderSide: BorderSide.none),
                ),
              ),
              const SizedBox(height: 32),
              Container(
                decoration: BoxDecoration(
                  gradient: const LinearGradient(colors: [Color(0xFF34D399), Color(0xFF10B981)]),
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [BoxShadow(color: const Color(0xFF10B981).withValues(alpha: 0.3), blurRadius: 15, offset: const Offset(0, 5))],
                ),
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(20),
                    onTap: () => Navigator.pop(ctx, true),
                    child: const Padding(padding: EdgeInsets.symmetric(vertical: 18), child: Center(child: Text("SAVE LOG", style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, letterSpacing: 1.5, fontSize: 14)))),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );

    if (ok != true || !context.mounted) return;
    final c = int.tryParse(calCtrl.text.trim()) ?? 0;
    if (c < 1) return;
    final success = await MealIntakeService.log(
      token: token,
      mealId: asPlanned && mealId != null ? mealId : null,
      calories: c,
      note: noteCtrl.text.trim().isEmpty ? null : noteCtrl.text.trim(),
    );
    if (success) onChanged();
  }

  Future<void> _undo(BuildContext context) async {
    final intakeId = (loggedIntake?["intake_id"] as num?)?.toInt();
    if (intakeId == null) return;
    final ok = await MealIntakeService.deleteEntry(token: token, intakeId: intakeId);
    if (ok) onChanged();
  }
}

class _ActionBtn extends StatelessWidget {
  final String label;
  final VoidCallback onPressed;
  final bool primary;

  const _ActionBtn({required this.label, required this.onPressed, required this.primary});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(16),
        child: Ink(
          padding: const EdgeInsets.symmetric(vertical: 14),
          decoration: BoxDecoration(
            color: primary ? scheme.primary.withValues(alpha: 0.1) : Colors.transparent,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: primary ? scheme.primary.withValues(alpha: 0.2) : scheme.onSurface.withValues(alpha: 0.1)),
          ),
          child: Center(
            child: Text(
              label,
              style: TextStyle(fontSize: 11, fontWeight: FontWeight.w900, letterSpacing: 1, color: primary ? scheme.primary : scheme.onSurface.withValues(alpha: 0.6)),
            ),
          ),
        ),
      ),
    );
  }
}
