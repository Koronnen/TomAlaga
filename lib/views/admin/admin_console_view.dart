import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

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
  static const Color _black = Color(0xFF18181B);
  static const Color _ustGold = Color(0xFFFEC00F);
  static const Color _surface = Color(0xFFFAF8F2);

  late final AdminController _adminController;
  late final QuestController _questController;
  late final DonationController _donationController;
  late final bool _ownsAdminController;
  late final bool _ownsQuestController;
  late final bool _ownsDonationController;

  int _selectedSegment = 0; // 0 = Quests, 1 = Donations, 2 = Users, 3 = Audit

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

  Widget _segmentLabel(String text) {
    return FittedBox(
      fit: BoxFit.scaleDown,
      child: Text(
        text,
        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.currentStaffUser.isStaff) {
      return Scaffold(
        backgroundColor: _surface,
        appBar: AppBar(
          backgroundColor: _black,
          foregroundColor: Colors.white,
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          leading: widget.onClose == null
              ? null
              : IconButton(
                  onPressed: widget.onClose,
                  icon: const Icon(Icons.arrow_back),
                  tooltip: 'Back to profile',
                ),
          title: Text(
            'Admin',
            style: GoogleFonts.inter(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
        ),
        body: const Center(
          child: Padding(
            padding: EdgeInsets.all(24),
            child: Text(
              'You do not have access to this page.',
              style: TextStyle(color: Color(0xFF64748B)),
            ),
          ),
        ),
      );
    }

    final theme = Theme.of(context);
    return Theme(
      data: theme.copyWith(
        colorScheme: theme.colorScheme.copyWith(
          primary: _black,
          secondary: _ustGold,
        ),
      ),
      child: Scaffold(
        backgroundColor: _surface,
        appBar: AppBar(
          backgroundColor: _black,
          foregroundColor: Colors.white,
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          leading: widget.onClose == null
              ? null
              : IconButton(
                  onPressed: widget.onClose,
                  icon: const Icon(Icons.arrow_back),
                  tooltip: 'Back to profile',
                ),
          title: Text(
            'Admin',
            style: GoogleFonts.inter(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
        ),
        body: Column(
          children: [
            Container(
              color: _surface,
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: SizedBox(
                width: double.infinity,
                child: SegmentedButton<int>(
                  showSelectedIcon: false,
                  segments: [
                    ButtonSegment<int>(
                      value: 0,
                      label: _segmentLabel('Quests'),
                    ),
                    ButtonSegment<int>(
                      value: 1,
                      label: _segmentLabel('Donations'),
                    ),
                    ButtonSegment<int>(
                      value: 2,
                      label: _segmentLabel('Users'),
                    ),
                    ButtonSegment<int>(
                      value: 3,
                      label: _segmentLabel('Audit'),
                    ),
                  ],
                  selected: {_selectedSegment},
                  onSelectionChanged: (set) {
                    setState(() => _selectedSegment = set.first);
                  },
                  style: ButtonStyle(
                    padding: const WidgetStatePropertyAll(
                      EdgeInsets.symmetric(horizontal: 6, vertical: 10),
                    ),
                    visualDensity: VisualDensity.compact,
                    backgroundColor: WidgetStateProperty.resolveWith((states) {
                      if (states.contains(WidgetState.selected)) {
                        return _black;
                      }
                      return const Color(0xFFF1F5F9);
                    }),
                    foregroundColor: WidgetStateProperty.resolveWith((states) {
                      if (states.contains(WidgetState.selected)) {
                        return _ustGold;
                      }
                      return _black;
                    }),
                    side: const WidgetStatePropertyAll(
                      BorderSide(color: Color(0xFFCBD5E1)),
                    ),
                  ),
                ),
              ),
            ),
            Expanded(
              child: StreamBuilder<List<QuestModel>>(
                stream: _questController.watchQuests(),
                builder: (context, questSnap) {
                  return StreamBuilder<List<AdminUserModel>>(
                    stream: _adminController.watchUsers(),
                    builder: (context, userSnap) {
                      return StreamBuilder<List<AuditLogModel>>(
                        stream: _adminController.watchAuditLogs(),
                        builder: (context, logSnap) {
                          final quests = questSnap.data ?? const <QuestModel>[];
                          final users =
                              userSnap.data ?? const <AdminUserModel>[];
                          final logs = logSnap.data ?? const <AuditLogModel>[];

                          final userMap = {for (final u in users) u.uid: u};

                          return IndexedStack(
                            index: _selectedSegment,
                            children: [
                              QuestCustodyTab(
                                currentStaffUser: widget.currentStaffUser,
                                quests: quests,
                                userLookup: userMap,
                                adminController: _adminController,
                                questController: _questController,
                              ),
                              ColoredBox(
                                color: _surface,
                                child: AdminDonationsTab(
                                  controller: _donationController,
                                  currentStaff: widget.currentStaffUser,
                                ),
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
          ],
        ),
      ),
    );
  }
}