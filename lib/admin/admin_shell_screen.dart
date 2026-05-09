import 'package:flutter/material.dart';

import '../../services/admin_api_service.dart';
import '../../theme/finesse_brand.dart';
import 'admin_ui_shared.dart';
import 'admin_user_detail_screen.dart';

/// Staff hub: [viewerRole] `admin` = overview + members + full catalog; `coach` = members + exercises;
/// `nutritionist` = members + meals & food categories.
class AdminShellScreen extends StatefulWidget {
  final String token;
  final String viewerRole;

  const AdminShellScreen({
    super.key,
    required this.token,
    this.viewerRole = 'admin',
  });

  @override
  State<AdminShellScreen> createState() => _AdminShellScreenState();
}

class _AdminShellScreenState extends State<AdminShellScreen> {
  int _index = 0;

  String get _vr => widget.viewerRole.trim().toLowerCase();
  bool get _isAdmin => _vr == 'admin';
  bool get _isCoach => _vr == 'coach';

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final stackChildren = _isAdmin
        ? <Widget>[
            _OverviewPane(token: widget.token),
            _MembersPane(token: widget.token, viewerRole: _vr),
            _LibraryPane(token: widget.token),
          ]
        : _isCoach
        ? <Widget>[
            _MembersPane(token: widget.token, viewerRole: _vr),
            _CoachCatalogPane(token: widget.token),
          ]
        : <Widget>[
            _MembersPane(token: widget.token, viewerRole: _vr),
            _NutritionCatalogPane(token: widget.token),
          ];

    final destinations = _isAdmin
        ? const [
            NavigationDestination(
              icon: Icon(Icons.insights_outlined),
              selectedIcon: Icon(Icons.insights_rounded),
              label: "Overview",
            ),
            NavigationDestination(
              icon: Icon(Icons.people_outline_rounded),
              selectedIcon: Icon(Icons.people_rounded),
              label: "Members",
            ),
            NavigationDestination(
              icon: Icon(Icons.inventory_2_outlined),
              selectedIcon: Icon(Icons.inventory_2_rounded),
              label: "Catalog",
            ),
          ]
        : _isCoach
        ? const [
            NavigationDestination(
              icon: Icon(Icons.people_outline_rounded),
              selectedIcon: Icon(Icons.people_rounded),
              label: "Members",
            ),
            NavigationDestination(
              icon: Icon(Icons.fitness_center_outlined),
              selectedIcon: Icon(Icons.fitness_center_rounded),
              label: "Training",
            ),
          ]
        : const [
            NavigationDestination(
              icon: Icon(Icons.people_outline_rounded),
              selectedIcon: Icon(Icons.people_rounded),
              label: "Members",
            ),
            NavigationDestination(
              icon: Icon(Icons.restaurant_menu_outlined),
              selectedIcon: Icon(Icons.restaurant_menu_rounded),
              label: "Nutrition",
            ),
          ];

    return Scaffold(
      backgroundColor: adminScaffoldBg(context),
      body: IndexedStack(
        index: _index.clamp(0, stackChildren.length - 1),
        children: stackChildren,
      ),
      bottomNavigationBar: NavigationBarTheme(
        data: NavigationBarThemeData(
          height: 68,
          indicatorColor: FinesseBrand.accent.withValues(alpha: 0.28),
          labelTextStyle: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.selected)) {
              return const TextStyle(fontWeight: FontWeight.w800, fontSize: 12);
            }
            return TextStyle(
              fontWeight: FontWeight.w600,
              fontSize: 12,
              color: scheme.onSurfaceVariant,
            );
          }),
        ),
        child: NavigationBar(
          selectedIndex: _index.clamp(0, destinations.length - 1),
          onDestinationSelected: (i) => setState(() => _index = i),
          backgroundColor: scheme.surfaceContainerHigh,
          surfaceTintColor: Colors.transparent,
          destinations: destinations,
        ),
      ),
    );
  }
}

/// Coach-only catalog: exercises.
class _CoachCatalogPane extends StatelessWidget {
  final String token;
  const _CoachCatalogPane({required this.token});

  @override
  Widget build(BuildContext context) {
    return CustomScrollView(
      slivers: [
        SliverAppBar(
          pinned: true,
          title: const Text(
            "Exercises",
            style: TextStyle(fontWeight: FontWeight.w800),
          ),
          flexibleSpace: Container(
            decoration: const BoxDecoration(
              gradient: FinesseBrand.gradientHero,
            ),
          ),
          foregroundColor: Colors.white,
          backgroundColor: FinesseBrand.slate,
        ),
        SliverFillRemaining(child: _ExercisesListTab(token: token)),
      ],
    );
  }
}

/// Nutritionist catalog: meals + food categories.
class _NutritionCatalogPane extends StatefulWidget {
  final String token;
  const _NutritionCatalogPane({required this.token});

  @override
  State<_NutritionCatalogPane> createState() => _NutritionCatalogPaneState();
}

class _NutritionCatalogPaneState extends State<_NutritionCatalogPane>
    with SingleTickerProviderStateMixin {
  late TabController _tab;

  @override
  void initState() {
    super.initState();
    _tab = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tab.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Material(
          elevation: 0,
          color: FinesseBrand.slate,
          child: TabBar(
            controller: _tab,
            labelStyle: const TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: 13,
            ),
            unselectedLabelStyle: const TextStyle(
              fontWeight: FontWeight.w600,
              fontSize: 13,
            ),
            labelColor: Colors.white,
            unselectedLabelColor: Colors.white60,
            indicatorColor: FinesseBrand.accent,
            indicatorWeight: 3,
            tabs: const [
              Tab(text: "Meals"),
              Tab(text: "Food cats"),
            ],
          ),
        ),
        Expanded(
          child: TabBarView(
            controller: _tab,
            children: [
              _MealsListTab(token: widget.token),
              _FoodCatTab(token: widget.token),
            ],
          ),
        ),
      ],
    );
  }
}

class _OverviewPane extends StatefulWidget {
  final String token;
  const _OverviewPane({required this.token});

  @override
  State<_OverviewPane> createState() => _OverviewPaneState();
}

class _OverviewPaneState extends State<_OverviewPane> {
  Map<String, dynamic>? _stats;
  String? _err;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _err = null;
    });
    try {
      final s = await AdminApiService.fetchStats(widget.token);
      if (!mounted) return;
      setState(() {
        _stats = s;
        _loading = false;
      });
    } on AdminApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _err = e.message;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _err = e.toString();
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return CustomScrollView(
      slivers: [
        SliverAppBar(
          pinned: true,
          title: const Text(
            "Overview",
            style: TextStyle(fontWeight: FontWeight.w800),
          ),
          flexibleSpace: Container(
            decoration: const BoxDecoration(
              gradient: FinesseBrand.gradientHero,
            ),
          ),
          foregroundColor: Colors.white,
          backgroundColor: FinesseBrand.slate,
          actions: [
            IconButton(
              onPressed: _load,
              icon: const Icon(Icons.refresh_rounded),
            ),
          ],
        ),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
          sliver: SliverList(
            delegate: SliverChildListDelegate([
              if (_err != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: scheme.errorContainer.withValues(alpha: 0.35),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Text(
                        _err!,
                        style: TextStyle(
                          color: scheme.error,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ),
              if (_loading)
                const Center(
                  child: Padding(
                    padding: EdgeInsets.all(40),
                    child: CircularProgressIndicator(),
                  ),
                )
              else if (_stats != null) ...[
                adminSectionHeader(
                  context,
                  title: "Key metrics",
                  subtitle:
                      "Totals from the live database · last 7 days for activity rows",
                  icon: Icons.speed_rounded,
                ),
                LayoutBuilder(
                  builder: (context, c) {
                    final w = c.maxWidth;
                    final cols = w >= 520 ? 2 : 2;
                    final tileW = (w - 12) / cols;
                    return Wrap(
                      spacing: 12,
                      runSpacing: 12,
                      children: [
                        SizedBox(
                          width: tileW,
                          child: adminKpiCard(
                            context,
                            icon: Icons.people_alt_rounded,
                            value: "${_stats!["users"]}",
                            title: "Registered users",
                            hint: "All accounts in users",
                          ),
                        ),
                        SizedBox(
                          width: tileW,
                          child: adminKpiCard(
                            context,
                            icon: Icons.verified_user_rounded,
                            value: "${_stats!["admins"]}",
                            title: "Admin seats",
                            hint: "Users linked to an admin role",
                          ),
                        ),
                        SizedBox(
                          width: tileW,
                          child: adminKpiCard(
                            context,
                            icon: Icons.restaurant_menu_rounded,
                            value: "${_stats!["mealIntakeRowsLast7Days"]}",
                            title: "Meal logs (7d)",
                            hint: "Rows in meal_intake",
                          ),
                        ),
                        SizedBox(
                          width: tileW,
                          child: adminKpiCard(
                            context,
                            icon: Icons.directions_walk_rounded,
                            value: "${_stats!["dailyStepsRowsLast7Days"]}",
                            title: "Steps rows (7d)",
                            hint: "Rows in daily_steps",
                          ),
                        ),
                      ],
                    );
                  },
                ),
                const SizedBox(height: 8),
                adminSectionHeader(
                  context,
                  title: "Table inventory",
                  subtitle:
                      "Row counts per table · em dash (—) if the table is missing in this database",
                  icon: Icons.table_chart_rounded,
                ),
                Material(
                  color: scheme.surfaceContainerLow,
                  borderRadius: BorderRadius.circular(20),
                  child: Theme(
                    data: Theme.of(
                      context,
                    ).copyWith(dividerColor: Colors.transparent),
                    child: ExpansionTile(
                      initiallyExpanded: false,
                      shape: const RoundedRectangleBorder(),
                      collapsedShape: const RoundedRectangleBorder(),
                      tilePadding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 4,
                      ),
                      title: Text(
                        "Show ${_tableCountEntries(_stats!["tableCounts"]).length} tables",
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 14,
                        ),
                      ),
                      childrenPadding: const EdgeInsets.fromLTRB(8, 0, 8, 12),
                      children: _tableCountRows(
                        context,
                        _stats!["tableCounts"],
                      ),
                    ),
                  ),
                ),
              ],
            ]),
          ),
        ),
      ],
    );
  }

  List<MapEntry<dynamic, dynamic>> _tableCountEntries(dynamic raw) {
    if (raw is! Map) return [];
    final entries = raw.entries.toList()
      ..sort((a, b) => a.key.toString().compareTo(b.key.toString()));
    return entries;
  }

  List<Widget> _tableCountRows(BuildContext context, dynamic raw) {
    final scheme = Theme.of(context).colorScheme;
    return _tableCountEntries(raw).map((e) {
      final key = e.key.toString();
      final v = e.value;
      final s = v == null ? "—" : v.toString();
      return ListTile(
        dense: true,
        contentPadding: const EdgeInsets.symmetric(horizontal: 12),
        title: Text(
          prettyTableLabel(key),
          style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13.5),
        ),
        subtitle: Text(
          key,
          style: TextStyle(
            fontSize: 11,
            color: scheme.onSurfaceVariant.withValues(alpha: 0.85),
          ),
        ),
        trailing: Text(
          s,
          style: TextStyle(
            fontWeight: FontWeight.w800,
            fontFeatures: const [FontFeature.tabularFigures()],
            color: v == null ? scheme.error : scheme.onSurface,
          ),
        ),
      );
    }).toList();
  }
}

class _MembersPane extends StatefulWidget {
  final String token;
  final String viewerRole;
  const _MembersPane({required this.token, this.viewerRole = 'admin'});

  @override
  State<_MembersPane> createState() => _MembersPaneState();
}

class _MembersPaneState extends State<_MembersPane> {
  List<dynamic> _users = [];
  bool _loading = true;
  String? _err;
  final _search = TextEditingController();

  @override
  void initState() {
    super.initState();
    _load();
    _search.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _err = null;
    });
    try {
      final u = await AdminApiService.fetchUsers(widget.token, limit: 100);
      if (!mounted) return;
      setState(() {
        _users = (u["users"] as List?) ?? [];
        _loading = false;
      });
    } on AdminApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _err = e.message;
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final q = _search.text.trim().toLowerCase();
    final filtered = q.isEmpty
        ? _users
        : _users.where((u) {
            final row = Map<String, dynamic>.from(u as Map);
            final blob = [
              row["name"],
              row["email"],
              row["goal"],
              "${row["user_id"]}",
              row["role"],
            ].whereType<String>().join(" ").toLowerCase();
            return blob.contains(q);
          }).toList();

    return CustomScrollView(
      slivers: [
        SliverAppBar(
          pinned: true,
          title: const Text(
            "Members",
            style: TextStyle(fontWeight: FontWeight.w800),
          ),
          flexibleSpace: Container(
            decoration: const BoxDecoration(
              gradient: FinesseBrand.gradientHero,
            ),
          ),
          foregroundColor: Colors.white,
          backgroundColor: FinesseBrand.slate,
          actions: [
            IconButton(
              onPressed: _load,
              icon: const Icon(Icons.refresh_rounded),
            ),
          ],
        ),
        if (_loading)
          const SliverFillRemaining(
            child: Center(child: CircularProgressIndicator()),
          )
        else if (_err != null)
          SliverFillRemaining(child: Center(child: Text(_err!)))
        else ...[
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
            sliver: SliverToBoxAdapter(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  adminSectionHeader(
                    context,
                    title: "Directory",
                    subtitle:
                        "Search by name, email, id, goal, or role · tap a row for full profile & resets",
                    icon: Icons.manage_search_rounded,
                  ),
                  TextField(
                    controller: _search,
                    decoration: InputDecoration(
                      isDense: true,
                      hintText: "Search members…",
                      prefixIcon: const Icon(Icons.search_rounded),
                      suffixIcon: q.isEmpty
                          ? null
                          : IconButton(
                              tooltip: "Clear",
                              icon: const Icon(Icons.close_rounded),
                              onPressed: () {
                                _search.clear();
                              },
                            ),
                      filled: true,
                      fillColor: scheme.surfaceContainerHighest.withValues(
                        alpha: 0.45,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: BorderSide(
                          color: scheme.outlineVariant.withValues(alpha: 0.5),
                        ),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: BorderSide(
                          color: scheme.outlineVariant.withValues(alpha: 0.45),
                        ),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: BorderSide(
                          color: FinesseBrand.accent.withValues(alpha: 0.85),
                          width: 1.5,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    "${filtered.length} of ${_users.length} shown",
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
            sliver: SliverList(
              delegate: SliverChildBuilderDelegate((context, i) {
                final row = Map<String, dynamic>.from(filtered[i] as Map);
                final id = (row["user_id"] as num?)?.toInt() ?? 0;
                final name = row["name"]?.toString() ?? "?";
                final email = row["email"]?.toString() ?? "";
                final role = (row["role"]?.toString() ?? "user").toLowerCase();
                final isAdmin = role == "admin";
                final isStaffChip =
                    isAdmin || role == "coach" || role == "nutritionist";
                final initial = name.trim().isNotEmpty
                    ? name.trim()[0].toUpperCase()
                    : "?";
                return Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Material(
                    color: scheme.surfaceContainerLow,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(18),
                      side: BorderSide(
                        color: scheme.outlineVariant.withValues(alpha: 0.4),
                      ),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(
                      onTap: () async {
                        await Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => AdminUserDetailScreen(
                              token: widget.token,
                              userId: id,
                              viewerRole: widget.viewerRole,
                            ),
                          ),
                        );
                        _load();
                      },
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                        child: Row(
                          children: [
                            CircleAvatar(
                              radius: 26,
                              backgroundColor: FinesseBrand.accent.withValues(
                                alpha: 0.22,
                              ),
                              foregroundColor: FinesseBrand.accent,
                              child: Text(
                                initial,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w900,
                                  fontSize: 18,
                                ),
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    name,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w800,
                                      fontSize: 15,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    email,
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      color: scheme.onSurfaceVariant,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  const SizedBox(height: 6),
                                  Wrap(
                                    spacing: 6,
                                    runSpacing: 4,
                                    children: [
                                      Chip(
                                        visualDensity: VisualDensity.compact,
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 4,
                                        ),
                                        label: Text(
                                          "ID $id",
                                          style: const TextStyle(
                                            fontSize: 11,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                        backgroundColor: scheme
                                            .surfaceContainerHighest
                                            .withValues(alpha: 0.6),
                                        side: BorderSide.none,
                                      ),
                                      Chip(
                                        visualDensity: VisualDensity.compact,
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 4,
                                        ),
                                        avatar: Icon(
                                          isStaffChip
                                              ? (isAdmin
                                                    ? Icons.shield_rounded
                                                    : role == "coach"
                                                    ? Icons
                                                          .fitness_center_rounded
                                                    : Icons
                                                          .restaurant_menu_rounded)
                                              : Icons.person_rounded,
                                          size: 16,
                                          color: isStaffChip
                                              ? scheme.primary
                                              : scheme.onSurfaceVariant,
                                        ),
                                        label: Text(
                                          finesseStaffRoleLabel(role),
                                          style: TextStyle(
                                            fontSize: 11,
                                            fontWeight: FontWeight.w800,
                                            color: isStaffChip
                                                ? scheme.primary
                                                : scheme.onSurface,
                                          ),
                                        ),
                                        backgroundColor: isStaffChip
                                            ? scheme.primaryContainer
                                                  .withValues(alpha: 0.55)
                                            : scheme.surfaceContainerHighest
                                                  .withValues(alpha: 0.5),
                                        side: BorderSide.none,
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                            Icon(
                              Icons.chevron_right_rounded,
                              color: scheme.onSurfaceVariant,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              }, childCount: filtered.length),
            ),
          ),
        ],
      ],
    );
  }
}

class _LibraryPane extends StatefulWidget {
  final String token;
  const _LibraryPane({required this.token});

  @override
  State<_LibraryPane> createState() => _LibraryPaneState();
}

class _LibraryPaneState extends State<_LibraryPane>
    with SingleTickerProviderStateMixin {
  late TabController _tab;

  @override
  void initState() {
    super.initState();
    _tab = TabController(length: 5, vsync: this);
  }

  @override
  void dispose() {
    _tab.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: adminScaffoldBg(context),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Material(
            elevation: 0,
            color: FinesseBrand.slate,
            child: TabBar(
              controller: _tab,
              isScrollable: true,
              tabAlignment: TabAlignment.start,
              labelStyle: const TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: 13,
              ),
              unselectedLabelStyle: const TextStyle(
                fontWeight: FontWeight.w600,
                fontSize: 13,
              ),
              labelColor: Colors.white,
              unselectedLabelColor: Colors.white60,
              indicatorColor: FinesseBrand.accent,
              indicatorWeight: 3,
              splashBorderRadius: BorderRadius.circular(12),
              tabs: const [
                Tab(text: "Meals"),
                Tab(text: "Exercises"),
                Tab(text: "Challenges"),
                Tab(text: "Food cats"),
                Tab(text: "Assign"),
              ],
            ),
          ),
          Expanded(
            child: TabBarView(
              controller: _tab,
              children: [
                _MealsListTab(token: widget.token),
                _ExercisesListTab(token: widget.token),
                _ChallengesListTab(token: widget.token),
                _FoodCatTab(token: widget.token),
                _AssignTab(token: widget.token),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MealsListTab extends StatefulWidget {
  final String token;
  const _MealsListTab({required this.token});

  @override
  State<_MealsListTab> createState() => _MealsListTabState();
}

class _MealsListTabState extends State<_MealsListTab> {
  List<dynamic> _rows = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final r = await AdminApiService.fetchMeals(widget.token);
      if (!mounted) return;
      setState(() {
        _rows = (r["meals"] as List?) ?? [];
        _loading = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _add() async {
    final nameCtrl = TextEditingController();
    final calCtrl = TextEditingController(text: "300");
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text("New meal"),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameCtrl,
              decoration: const InputDecoration(labelText: "Name"),
            ),
            TextField(
              controller: calCtrl,
              decoration: const InputDecoration(labelText: "Calories"),
              keyboardType: TextInputType.number,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text("Cancel"),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text("Create"),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    try {
      await AdminApiService.createMeal(widget.token, {
        "name": nameCtrl.text.trim(),
        "calories": int.tryParse(calCtrl.text) ?? 0,
      });
      _load();
    } on AdminApiException catch (e) {
      if (!mounted) return;
      messenger.showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Center(child: CircularProgressIndicator());
    return Scaffold(
      backgroundColor: adminScaffoldBg(context),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _add,
        icon: const Icon(Icons.add),
        label: const Text("Meal"),
      ),
      body: RefreshIndicator(
        onRefresh: _load,
        child: ListView.builder(
          padding: const EdgeInsets.all(12),
          itemCount: _rows.length,
          itemBuilder: (_, i) {
            final m = Map<String, dynamic>.from(_rows[i] as Map);
            final id = (m["meal_id"] as num?)?.toInt() ?? 0;
            final name = m["name"]?.toString() ?? "?";
            final cal = m["calories"]?.toString() ?? "";
            return ListTile(
              title: Text(name),
              subtitle: Text("id $id · $cal kcal"),
              trailing: IconButton(
                icon: const Icon(Icons.delete_outline),
                onPressed: () async {
                  final messenger = ScaffoldMessenger.of(context);
                  final c = await showDialog<bool>(
                    context: context,
                    builder: (ctx) => AlertDialog(
                      title: const Text("Delete meal?"),
                      content: Text(name),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.pop(ctx, false),
                          child: const Text("Cancel"),
                        ),
                        FilledButton(
                          onPressed: () => Navigator.pop(ctx, true),
                          child: const Text("Delete"),
                        ),
                      ],
                    ),
                  );
                  if (c == true) {
                    try {
                      await AdminApiService.deleteMeal(widget.token, id);
                      _load();
                    } on AdminApiException catch (e) {
                      if (!mounted) return;
                      messenger.showSnackBar(
                        SnackBar(content: Text(e.message)),
                      );
                    }
                  }
                },
              ),
            );
          },
        ),
      ),
    );
  }
}

class _ExercisesListTab extends StatefulWidget {
  final String token;
  const _ExercisesListTab({required this.token});

  @override
  State<_ExercisesListTab> createState() => _ExercisesListTabState();
}

class _ExercisesListTabState extends State<_ExercisesListTab> {
  List<dynamic> _rows = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final r = await AdminApiService.fetchExercises(widget.token);
      if (!mounted) return;
      setState(() {
        _rows = (r["exercises"] as List?) ?? [];
        _loading = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _add() async {
    final nameCtrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text("New exercise"),
        content: TextField(
          controller: nameCtrl,
          decoration: const InputDecoration(labelText: "Name"),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text("Cancel"),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text("Create"),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    try {
      await AdminApiService.createExercise(widget.token, {
        "name": nameCtrl.text.trim(),
      });
      _load();
    } on AdminApiException catch (e) {
      if (!mounted) return;
      messenger.showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Center(child: CircularProgressIndicator());
    return Scaffold(
      backgroundColor: adminScaffoldBg(context),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _add,
        icon: const Icon(Icons.add),
        label: const Text("Exercise"),
      ),
      body: RefreshIndicator(
        onRefresh: _load,
        child: ListView.builder(
          padding: const EdgeInsets.all(12),
          itemCount: _rows.length,
          itemBuilder: (_, i) {
            final m = Map<String, dynamic>.from(_rows[i] as Map);
            final id = (m["exercise_id"] as num?)?.toInt() ?? 0;
            final name =
                m["name"]?.toString() ?? m["exercise_name"]?.toString() ?? "?";
            return ListTile(
              title: Text(name),
              subtitle: Text("id $id"),
              trailing: IconButton(
                icon: const Icon(Icons.delete_outline),
                onPressed: () async {
                  final messenger = ScaffoldMessenger.of(context);
                  final c = await showDialog<bool>(
                    context: context,
                    builder: (ctx) => AlertDialog(
                      title: const Text("Delete exercise?"),
                      content: Text(name),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.pop(ctx, false),
                          child: const Text("Cancel"),
                        ),
                        FilledButton(
                          onPressed: () => Navigator.pop(ctx, true),
                          child: const Text("Delete"),
                        ),
                      ],
                    ),
                  );
                  if (c == true) {
                    try {
                      await AdminApiService.deleteExercise(widget.token, id);
                      _load();
                    } on AdminApiException catch (e) {
                      if (!mounted) return;
                      messenger.showSnackBar(
                        SnackBar(content: Text(e.message)),
                      );
                    }
                  }
                },
              ),
            );
          },
        ),
      ),
    );
  }
}

class _ChallengesListTab extends StatefulWidget {
  final String token;
  const _ChallengesListTab({required this.token});

  @override
  State<_ChallengesListTab> createState() => _ChallengesListTabState();
}

class _ChallengesListTabState extends State<_ChallengesListTab> {
  List<dynamic> _rows = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final r = await AdminApiService.fetchChallenges(widget.token);
      if (!mounted) return;
      setState(() {
        _rows = (r["challenges"] as List?) ?? [];
        _loading = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _add() async {
    final tCtrl = TextEditingController();
    final dCtrl = TextEditingController(text: "30");
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text("New challenge"),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: tCtrl,
              decoration: const InputDecoration(labelText: "Title"),
            ),
            TextField(
              controller: dCtrl,
              decoration: const InputDecoration(labelText: "Duration days"),
              keyboardType: TextInputType.number,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text("Cancel"),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text("Create"),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    try {
      await AdminApiService.createChallenge(widget.token, {
        "title": tCtrl.text.trim(),
        "duration_days": int.tryParse(dCtrl.text) ?? 30,
      });
      _load();
    } on AdminApiException catch (e) {
      if (!mounted) return;
      messenger.showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Center(child: CircularProgressIndicator());
    return Scaffold(
      backgroundColor: adminScaffoldBg(context),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _add,
        icon: const Icon(Icons.add),
        label: const Text("Challenge"),
      ),
      body: RefreshIndicator(
        onRefresh: _load,
        child: ListView.builder(
          padding: const EdgeInsets.all(12),
          itemCount: _rows.length,
          itemBuilder: (_, i) {
            final m = Map<String, dynamic>.from(_rows[i] as Map);
            final id = (m["challenge_id"] as num?)?.toInt() ?? 0;
            final title = m["title"]?.toString() ?? "?";
            return ListTile(
              title: Text(title),
              subtitle: Text("id $id"),
              trailing: IconButton(
                icon: const Icon(Icons.delete_outline),
                onPressed: () async {
                  final messenger = ScaffoldMessenger.of(context);
                  final c = await showDialog<bool>(
                    context: context,
                    builder: (ctx) => AlertDialog(
                      title: const Text("Delete challenge?"),
                      content: Text(title),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.pop(ctx, false),
                          child: const Text("Cancel"),
                        ),
                        FilledButton(
                          onPressed: () => Navigator.pop(ctx, true),
                          child: const Text("Delete"),
                        ),
                      ],
                    ),
                  );
                  if (c == true) {
                    try {
                      await AdminApiService.deleteChallenge(widget.token, id);
                      _load();
                    } on AdminApiException catch (e) {
                      if (!mounted) return;
                      messenger.showSnackBar(
                        SnackBar(content: Text(e.message)),
                      );
                    }
                  }
                },
              ),
            );
          },
        ),
      ),
    );
  }
}

class _FoodCatTab extends StatefulWidget {
  final String token;
  const _FoodCatTab({required this.token});

  @override
  State<_FoodCatTab> createState() => _FoodCatTabState();
}

class _FoodCatTabState extends State<_FoodCatTab> {
  List<dynamic> _rows = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final r = await AdminApiService.fetchFoodCategories(widget.token);
      if (!mounted) return;
      setState(() {
        _rows = (r["categories"] as List?) ?? [];
        _loading = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _add() async {
    final c = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text("New category"),
        content: TextField(
          controller: c,
          decoration: const InputDecoration(labelText: "Name"),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text("Cancel"),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text("Create"),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    try {
      await AdminApiService.createFoodCategory(widget.token, c.text.trim());
      _load();
    } on AdminApiException catch (e) {
      if (!mounted) return;
      messenger.showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Center(child: CircularProgressIndicator());
    return Scaffold(
      backgroundColor: adminScaffoldBg(context),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _add,
        icon: const Icon(Icons.add),
        label: const Text("Category"),
      ),
      body: RefreshIndicator(
        onRefresh: _load,
        child: ListView.builder(
          padding: const EdgeInsets.all(12),
          itemCount: _rows.length,
          itemBuilder: (_, i) {
            final m = Map<String, dynamic>.from(_rows[i] as Map);
            final id = (m["category_id"] as num?)?.toInt() ?? 0;
            final name = m["category_name"]?.toString() ?? "?";
            return ListTile(
              title: Text(name),
              subtitle: Text("id $id"),
              trailing: IconButton(
                icon: const Icon(Icons.delete_outline),
                onPressed: () async {
                  final messenger = ScaffoldMessenger.of(context);
                  final ok = await showDialog<bool>(
                    context: context,
                    builder: (ctx) => AlertDialog(
                      title: const Text("Delete category?"),
                      content: Text(name),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.pop(ctx, false),
                          child: const Text("Cancel"),
                        ),
                        FilledButton(
                          onPressed: () => Navigator.pop(ctx, true),
                          child: const Text("Delete"),
                        ),
                      ],
                    ),
                  );
                  if (ok == true) {
                    try {
                      await AdminApiService.deleteFoodCategory(
                        widget.token,
                        id,
                      );
                      _load();
                    } on AdminApiException catch (e) {
                      if (!mounted) return;
                      messenger.showSnackBar(
                        SnackBar(content: Text(e.message)),
                      );
                    }
                  }
                },
              ),
            );
          },
        ),
      ),
    );
  }
}

class _AssignTab extends StatefulWidget {
  final String token;
  const _AssignTab({required this.token});

  @override
  State<_AssignTab> createState() => _AssignTabState();
}

class _AssignTabState extends State<_AssignTab> {
  List<dynamic> _assign = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final r = await AdminApiService.fetchUserChallenges(widget.token);
      if (!mounted) return;
      setState(() {
        _assign = (r["assignments"] as List?) ?? [];
        _loading = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _assignNew() async {
    final uCtrl = TextEditingController();
    final cCtrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text("Assign challenge"),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: uCtrl,
              decoration: const InputDecoration(labelText: "User id"),
              keyboardType: TextInputType.number,
            ),
            TextField(
              controller: cCtrl,
              decoration: const InputDecoration(labelText: "Challenge id"),
              keyboardType: TextInputType.number,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text("Cancel"),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text("Assign"),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    final uid = int.tryParse(uCtrl.text);
    final cid = int.tryParse(cCtrl.text);
    if (uid == null || cid == null) return;
    final messenger = ScaffoldMessenger.of(context);
    try {
      await AdminApiService.assignChallenge(
        widget.token,
        userId: uid,
        challengeId: cid,
      );
      _load();
    } on AdminApiException catch (e) {
      if (!mounted) return;
      messenger.showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Center(child: CircularProgressIndicator());
    return Scaffold(
      backgroundColor: adminScaffoldBg(context),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _assignNew,
        icon: const Icon(Icons.link),
        label: const Text("Link"),
      ),
      body: RefreshIndicator(
        onRefresh: _load,
        child: ListView.builder(
          padding: const EdgeInsets.all(12),
          itemCount: _assign.length,
          itemBuilder: (_, i) {
            final m = Map<String, dynamic>.from(_assign[i] as Map);
            final uid = (m["user_id"] as num?)?.toInt() ?? 0;
            final cid = (m["challenge_id"] as num?)?.toInt() ?? 0;
            final title = m["title"]?.toString() ?? "";
            return ListTile(
              title: Text("User $uid → $title"),
              subtitle: Text("challenge $cid · ${m["status"]}"),
              trailing: IconButton(
                icon: const Icon(Icons.link_off),
                onPressed: () async {
                  final messenger = ScaffoldMessenger.of(context);
                  try {
                    await AdminApiService.removeUserChallenge(
                      widget.token,
                      uid,
                      cid,
                    );
                    _load();
                  } on AdminApiException catch (e) {
                    if (!mounted) return;
                    messenger.showSnackBar(SnackBar(content: Text(e.message)));
                  }
                },
              ),
            );
          },
        ),
      ),
    );
  }
}
