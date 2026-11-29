import 'package:flutter/material.dart';

import '../../controllers/admin_controller.dart';
import '../../controllers/donation_controller.dart';
import '../../controllers/quest_controller.dart';
import '../../models/admin_user_model.dart';
import '../../models/audit_log_model.dart';
import '../../models/quest_model.dart';
import '../donations/admin_campaign_management_view.dart';
import 'widgets/audit_log_tab.dart';
import 'widgets/quest_custody_tab.dart';
import 'widgets/user_management_tab.dart';

class AdminConsoleView extends StatefulWidget {
  final AdminUserModel currentStaffUser;
  final AdminController? adminController;
  final QuestController? questController;
  final DonationController? donationController;
  final VoidCallback? onClose;

  const AdminConsoleView({
    super.key,
    required this.currentStaffUser,
    this.adminController,
    this.questController,
    this.donationController,
    this.onClose,
  });

  @override
  State<AdminConsoleView> createState() => _AdminConsoleViewState();
}

class _AdminConsoleViewState extends State<AdminConsoleView> {
  static const Color _charcoal = Color(0xFF18181B);
  static const Color _gold = Color(0xFFF59E0B);
  static const Color _background = Color(0xFFF8FAFC);

  late final AdminController _adminController;
  late final QuestController _questController;
  late final DonationController _donationController;
  late final bool _ownsAdminController;
  late final bool _ownsQuestController;
  late final bool _ownsDonationController;

  @override
  void initState() {
    super.initState();
    _ownsAdminController = widget.adminController == null;
    _ownsQuestController = widget.questController == null;
    _adminController = widget.adminController ?? AdminController();
    _questController = widget.questController ?? QuestController();
    _ownsDonationController = widget.donationController == null;
    _donationController = widget.donationController ?? DonationController();
  }

  @override
  void dispose() {
    if (_ownsAdminController) _adminController.dispose();
    if (_ownsQuestController) _questController.dispose();
    if (_ownsDonationController) _donationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.currentStaffUser.isStaff) {
      return Scaffold(
        backgroundColor: _background,
        appBar: AppBar(
          backgroundColor: _charcoal,
          foregroundColor: Colors.white,
          leading: widget.onClose == null
              ? null
              : IconButton(
                  onPressed: widget.onClose,
                  icon: const Icon(Icons.arrow_back),
                  tooltip: 'Back to profile',
                ),
          title: const Text('Admin'),
        ),
        body: const Center(
          child: Padding(
            padding: EdgeInsets.all(24),
            child: Text('You do not have access to this page.'),
          ),
        ),
      );
    }

    final theme = Theme.of(context);
    return Theme(
      data: theme.copyWith(
        colorScheme: theme.colorScheme.copyWith(
          primary: _charcoal,
          secondary: _gold,
        ),
      ),
      child: DefaultTabController(
        length: 4,
        child: Scaffold(
          backgroundColor: _background,
          appBar: AppBar(
            backgroundColor: _charcoal,
            foregroundColor: Colors.white,
            leading: widget.onClose == null
                ? null
                : IconButton(
                    onPressed: widget.onClose,
                    icon: const Icon(Icons.arrow_back),
                    tooltip: 'Back to profile',
                  ),
            title: const Text('Admin'),
            bottom: const TabBar(
              indicatorColor: _gold,
              labelColor: Colors.white,
              unselectedLabelColor: Color(0xFFA1A1AA),
              tabs: [
                Tab(text: 'Quests'),
                Tab(text: 'Donations'),
                Tab(text: 'Users'),
                Tab(text: 'Audit log'),
              ],
            ),
          ),
          body: StreamBuilder<List<QuestModel>>(
            stream: _questController.watchQuests(),
            builder: (context, questSnap) {
              return StreamBuilder<List<AdminUserModel>>(
                stream: _adminController.watchUsers(),
                builder: (context, userSnap) {
                  return StreamBuilder<List<AuditLogModel>>(
                    stream: _adminController.watchAuditLogs(),
                    builder: (context, logSnap) {
                      final quests = questSnap.data ?? const <QuestModel>[];
                      final users = userSnap.data ?? const <AdminUserModel>[];
                      final logs = logSnap.data ?? const <AuditLogModel>[];

                      final userMap = {for (final u in users) u.uid: u};

                      return TabBarView(
                        children: [
                          QuestCustodyTab(
                            currentStaffUser: widget.currentStaffUser,
                            quests: quests,
                            userLookup: userMap,
                            adminController: _adminController,
                            questController: _questController,
                          ),
                          AdminDonationsTab(
                            controller: _donationController,
                            currentStaff: widget.currentStaffUser,
                          ),
                          UserManagementTab(
                            currentStaffUser: widget.currentStaffUser,
                            users: users,
                            adminController: _adminController,
                          ),
                          AuditLogTab(logs: logs, userLookup: userMap),
                        ],
                      );
                    },
                  );
                },
              );
            },
          ),
        ),
      ),
    );
  }
}
