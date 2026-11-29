import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:tomalaga/views/auth/login_view.dart';
import '../controllers/auth_controller.dart';
import '../controllers/care_index_controller.dart';
import '../models/care_index_log_model.dart';
import '../models/user_model.dart';

class UserProfile extends StatefulWidget {
  final AuthController controller;
  final CareIndexController? careController;
  final VoidCallback? onOpenAdminConsole;

  const UserProfile({
    super.key,
    required this.controller,
    this.careController,
    this.onOpenAdminConsole,
  });

  @override
  State<UserProfile> createState() => _UserProfileState();
}

class _UserProfileState extends State<UserProfile> {
  static const Color _yellow = Color(0xFFFEC00F);
  static const Color _black = Color(0xFF111111);
  static const Color _surface = Color(0xFFFAF8F2);

  late final CareIndexController _careController =
      widget.careController ?? CareIndexController();

  String _formatTime(DateTime? time) {
    if (time == null) return 'just now';
    final t = time.toLocal();
    String two(int n) => n.toString().padLeft(2, '0');
    return '${t.year}-${two(t.month)}-${two(t.day)} ${two(t.hour)}:${two(t.minute)}';
  }

  Future<void> _handlePasswordReset(String email) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: _black, width: 1),
        ),
        title: Text(
          'Reset Password',
          style: GoogleFonts.inter(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: _black,
          ),
        ),
        content: Text(
          'Send a password reset link to $email?',
          style: GoogleFonts.inter(fontSize: 14, color: Colors.black87),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(
              'Cancel',
              style: GoogleFonts.inter(
                fontWeight: FontWeight.w600,
                color: Colors.black54,
              ),
            ),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: _primaryButtonStyle(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
            ),
            child: Text(
              'Send Link',
              style: GoogleFonts.inter(
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    try {
      await widget.controller.sendPasswordReset(email);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Password reset email sent to $email')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to send reset email: $e')),
      );
    }
  }

  ButtonStyle _primaryButtonStyle({EdgeInsetsGeometry? padding}) {
    return ElevatedButton.styleFrom(
      backgroundColor: _black,
      foregroundColor: Colors.white,
      elevation: 0,
      padding:
          padding ?? const EdgeInsets.symmetric(vertical: 14, horizontal: 20),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: const BorderSide(color: _black),
      ),
    );
  }

  Widget _sectionCard({
    String? title,
    Widget? trailing,
    required List<Widget> children,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.black, width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (title != null || trailing != null) ...[
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                if (title != null)
                  Expanded(
                    child: Text(
                      title,
                      style: GoogleFonts.inter(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Colors.black,
                      ),
                    ),
                  )
                else
                  const Spacer(),
                if (trailing != null) trailing,
              ],
            ),
            if (title != null)
              const Divider(color: Colors.black26, height: 20)
            else
              const SizedBox(height: 10),
          ],
          ...children,
        ],
      ),
    );
  }

  Widget _button(
    String text, {
    Color color = _yellow,
    Color textColor = Colors.black,
    bool showBorder = true,
    double borderRadius = 50,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(borderRadius),
        border: showBorder ? Border.all(color: Colors.black38) : null,
      ),
      child: Text(
        text,
        style: GoogleFonts.inter(
          fontSize: 11,
          fontWeight: FontWeight.bold,
          color: textColor,
        ),
      ),
    );
  }

  Widget _buildStatColumn({
    required IconData icon,
    required String value,
    required String label,
    required String sublabel,
  }) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: _black, size: 18),
            const SizedBox(width: 5),
            Text(
              value,
              style: GoogleFonts.inter(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: _black,
              ),
            ),
          ],
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: GoogleFonts.inter(
            fontSize: 12,
            fontWeight: FontWeight.bold,
            color: _black,
          ),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 2),
        Text(
          sublabel,
          style: GoogleFonts.inter(
            fontSize: 11,
            color: Colors.black54,
          ),
          textAlign: TextAlign.center,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ],
    );
  }

  // Card 1: Social-Style Profile Overview
  Widget _buildProfileContainer(AppUser user) {
    return _sectionCard(
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            // Large Person Avatar on the Left
            Container(
              width: 76,
              height: 76,
              decoration: BoxDecoration(
                color: _surface,
                shape: BoxShape.circle,
                border: Border.all(color: _black, width: 1.5),
              ),
              child: const Icon(
                Icons.person,
                size: 46,
                color: _black,
              ),
            ),
            const SizedBox(width: 14),
            // Care Index & Quests Completed on the Right
            Expanded(
              child: Row(
                children: [
                  Expanded(
                    child: _buildStatColumn(
                      icon: Icons.favorite_border,
                      value: '${user.careIndex}',
                      label: 'Care Points',
                      sublabel: user.careTier,
                    ),
                  ),
                  Container(
                    height: 44,
                    width: 1,
                    color: Colors.black12,
                  ),
                  Expanded(
                    child: _buildStatColumn(
                      icon: Icons.task_alt,
                      value: '${user.completedQuestsCount}',
                      label: 'Quests Done',
                      sublabel: user.nextTier != null
                          ? '${user.pointsToNextTier} pts to ${user.nextTier}'
                          : 'Highest tier',
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const Divider(color: Colors.black12, height: 24),
        // Email + Reset Password Row
        Row(
          children: [
            Text(
              'You are ${user.role.toLowerCase() == 'admin' ? 'an' : 'a'} ',
              style: GoogleFonts.inter(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: Colors.black,
              ),
            ),
            Text(
              '${user.role.toUpperCase()}',
              style: GoogleFonts.inter(
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: Colors.black,
              ),
            ),
          ],
        ),
        SizedBox(height: 3),
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Account Email',
                    style: GoogleFonts.inter(
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                      color: Colors.black54,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    user.email,
                    style: GoogleFonts.inter(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                      color: _black,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            ElevatedButton.icon(
              onPressed: () => _handlePasswordReset(user.email),
              style: _primaryButtonStyle(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
              ).copyWith(
                minimumSize: const WidgetStatePropertyAll(Size.zero),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              icon: const Icon(
                Icons.lock_reset,
                size: 16,
                color: _yellow,
              ),
              label: Text(
                'Reset',
                style: GoogleFonts.inter(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: Colors.white,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  // Card 2: Unlocked Privileges
  Widget _buildPrivilegesCard(AppUser user) {
    return _sectionCard(
      title: 'Unlocked Privileges',
      children: [
        if (user.unlockedPrivileges.isEmpty)
          Text(
            'No privileges unlocked yet.',
            style: GoogleFonts.inter(fontSize: 13, color: Colors.black12),
          )
        else
          ...user.unlockedPrivileges.map(
            (p) => Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Text(
                '• $p',
                style: GoogleFonts.inter(fontSize: 13, color: _black),
              ),
            ),
          ),
        SizedBox(height: 2),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            _button(
              'Edit Pets: ${user.canEditPetInfo ? 'Yes' : 'No'}',
              color: user.canEditPetInfo
                  ? const Color(0xFFC8E6C9)
                  : Colors.grey.shade100,
            ),
            _button(
              'Add Pets: ${user.canAddPets ? 'Yes' : 'No'}',
              color: user.canAddPets
                  ? const Color(0xFFC8E6C9)
                  : Colors.grey.shade100,
            ),
          ],
        ),
      ],
    );
  }

  IconData _iconForActivity(CareActivityType type) {
    switch (type) {
      case CareActivityType.shift:
        return Icons.calendar_month_rounded;
      case CareActivityType.donation:
        return Icons.volunteer_activism_rounded;
      case CareActivityType.healthCheck:
        return Icons.medical_services_outlined;
      case CareActivityType.feedingRun:
        return Icons.restaurant_rounded;
      case CareActivityType.quest:
        return Icons.task_alt_rounded;
    }
  }

  // Card 3: Recent Activity Logs
  Widget _buildProgression(String uid) {
    return _sectionCard(
      title: 'Care Index Activity',
      children: [
        Text(
          'Recent Logs (Quests, Shifts & Campaigns)',
          style: GoogleFonts.inter(
            fontSize: 12,
            fontWeight: FontWeight.w500,
            color: Colors.black54,
          ),
        ),
        const SizedBox(height: 12),
        StreamBuilder<List<CareIndexLog>>(
          stream: _careController.streamLogs(uid),
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return Text(
                'Failed to load logs: ${snapshot.error}',
                style: GoogleFonts.inter(fontSize: 13, color: Colors.black),
              );
            }
            if (!snapshot.hasData) {
              return const Center(
                child: Padding(
                  padding: EdgeInsets.all(12),
                  child: CircularProgressIndicator(color: _yellow),
                ),
              );
            }
            final logs = snapshot.data!;
            if (logs.isEmpty) {
              return Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: _surface,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.grey.shade300),
                ),
                child: Text(
                  'No activity yet. Complete a quest, shift, or campaign donation to earn Care Index!',
                  style: GoogleFonts.inter(
                    fontSize: 13,
                    color: Colors.black87,
                  ),
                ),
              );
            }
            return ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 240),
              child: ListView.builder(
                shrinkWrap: true,
                itemCount: logs.length,
                itemBuilder: (context, index) {
                  final log = logs[index];
                  final desc = log.description;
                  final isPositive = log.points >= 0;
                  final pointsText =
                      isPositive ? '+${log.points} pts' : '${log.points} pts';

                  return Container(
                    margin: EdgeInsets.only(
                      bottom: index == logs.length - 1 ? 0 : 8,
                    ),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: _surface,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.grey.shade300),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          _iconForActivity(log.activityType),
                          size: 20,
                          color: _black,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                log.activityType.label,
                                style: GoogleFonts.inter(
                                  fontSize: 13,
                                  fontWeight: FontWeight.bold,
                                  color: _black,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '${_formatTime(log.createdAt)}'
                                '${desc != null && desc.isNotEmpty ? ' • $desc' : ''}',
                                style: GoogleFonts.inter(
                                  fontSize: 11,
                                  color: Colors.black54,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        _button(
                          pointsText,
                          color: isPositive
                              ? _yellow
                              : const Color(0xFFFFCDD2),
                          showBorder: false,
                          borderRadius: 12, 
                        ),
                      ],
                    ),
                  );
                },
              ),
            );
          },
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser?.uid ?? '';

    return Scaffold(
      backgroundColor: _surface,
      appBar: AppBar(
        backgroundColor: _black,
        foregroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        title: Text(
          'Profile',
          style: GoogleFonts.inter(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: IconButton(
              icon: const Icon(Icons.logout, size: 19),
              tooltip: 'Sign out',
              onPressed: () async {
                await FirebaseAuth.instance.signOut();
                if (!context.mounted) return;
                Navigator.of(context).pushReplacement(
                  MaterialPageRoute(builder: (_) => const LoginView()),
                );
              },
              style: IconButton.styleFrom(
                backgroundColor: const Color(0xFF1F1D18),
                foregroundColor: _yellow,
                side: BorderSide(
                  color: _yellow.withValues(alpha: 0.45),
                  width: 1,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
          ),
        ],
      ),
      body: uid.isEmpty
          ? const Center(child: Text('Not signed in.'))
          : StreamBuilder<AppUser?>(
              stream: _careController.streamUser(uid),
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return Center(
                    child: Text('Failed to load profile: ${snapshot.error}'),
                  );
                }
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(
                    child: CircularProgressIndicator(color: _yellow),
                  );
                }
                final user = snapshot.data;
                if (user == null) {
                  return const Center(child: Text('User profile not found.'));
                }
                return SingleChildScrollView(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _buildProfileContainer(user),
                      const SizedBox(height: 16),
                      _buildPrivilegesCard(user),
                      if ((user.role == 'coordinator' ||
                              user.role == 'admin') &&
                          !user.isSuspended &&
                          widget.onOpenAdminConsole != null) ...[
                        const SizedBox(height: 16),
                        ElevatedButton.icon(
                          onPressed: widget.onOpenAdminConsole,
                          style: _primaryButtonStyle(
                            padding: const EdgeInsets.symmetric(vertical: 16),
                          ),
                          icon: const Icon(
                            Icons.admin_panel_settings_outlined,
                            color: _yellow,
                          ),
                          label: Text(
                            'Admin Console',
                            style: GoogleFonts.inter(
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ],
                      const SizedBox(height: 16),
                      _buildProgression(uid),
                      const SizedBox(height: 20),
                    ],
                  ),
                );
              },
            ),
    );
  }
}