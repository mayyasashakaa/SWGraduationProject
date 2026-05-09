import 'admin_shell_screen.dart';

/// Staff hub (overview / members / catalog) scoped by [viewerRole] from login.
class AdminDashboardScreen extends AdminShellScreen {
  const AdminDashboardScreen({
    super.key,
    required super.token,
    super.viewerRole = 'admin',
  });
}
