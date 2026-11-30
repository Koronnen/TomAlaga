import 'package:flutter/material.dart';

import '../controllers/auth_controller.dart';
import '../controllers/quest_controller.dart';
import '../controllers/shift_controller.dart';
import '../models/admin_user_model.dart';
import '../models/user_model.dart';
import 'admin/admin_console_view.dart';
import 'home_view.dart';
import 'map/campus_map_view.dart';
import 'pet_registration_view.dart';
import 'quests/quests_view.dart';
import 'user_profile_view.dart';

class MainNavigation extends StatefulWidget {
  final AppUser currentUser;

  const MainNavigation({super.key, required this.currentUser});

  @override
  State<MainNavigation> createState() => _MainNavigationState();
}

class _MainNavigationState extends State<MainNavigation> {
  int _currentIndex = 0;
  bool _showAdminConsole = false;
  final AuthController _authController = AuthController();
  final QuestController _questController = QuestController();
  final ShiftController _shiftController = ShiftController();

  bool get _canOpenAdminConsole =>
      widget.currentUser.isStaff && !widget.currentUser.isSuspended;

  AdminUserModel get _currentStaffUser => AdminUserModel(
    uid: widget.currentUser.uid,
    email: widget.currentUser.email,
    fullName: widget.currentUser.email.split('@').first.replaceAll('.', ' '),
    role: widget.currentUser.role,
    careIndex: widget.currentUser.careIndex,
    completedQuestsCount: widget.currentUser.completedQuestsCount,
    isSuspended: widget.currentUser.isSuspended,
    createdAt: DateTime.now(),
  );

  List<Widget> get _pages => [
    HomeView(
      controller: _authController,
      currentUser: widget.currentUser,
      questController: _questController,
      shiftController: _shiftController,
    ),
    QuestsScreen(
      currentUser: widget.currentUser,
      questController: _questController,
      shiftController: _shiftController,
    ),
    const CampusMapView(),
    PetRegistrationView(currentUser: widget.currentUser),
    UserProfile(
      controller: _authController,
      onOpenAdminConsole: _canOpenAdminConsole
          ? () => setState(() => _showAdminConsole = true)
          : null,
    ),
  ];

  @override
  void dispose() {
    _questController.dispose();
    _shiftController.dispose();
    super.dispose();
  }

  Widget _navBubble(IconData icon, {required bool isActive}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
      decoration: BoxDecoration(
        color: isActive ? const Color(0xFFFEC00F) : Colors.transparent,
        borderRadius: BorderRadius.circular(17),
      ),
      child: Icon(icon, color: isActive ? Colors.black : Colors.black54),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          Offstage(
            offstage: _showAdminConsole && _canOpenAdminConsole,
            child: IndexedStack(index: _currentIndex, children: _pages),
          ),
          if (_showAdminConsole && _canOpenAdminConsole)
            AdminConsoleView(
              currentStaffUser: _currentStaffUser,
              questController: _questController,
              onClose: () => setState(() => _showAdminConsole = false),
            ),
        ],
      ),
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          border: Border(top: BorderSide(color: Colors.black, width: 1.5)),
        ),
        child: BottomNavigationBar(
          type: BottomNavigationBarType.fixed,
          currentIndex: _currentIndex,
          onTap: (index) => setState(() {
            _showAdminConsole = false;
            _currentIndex = index;
          }),
          backgroundColor: Colors.white,
          selectedItemColor: const Color(0xFFFEC00F),
          unselectedItemColor: Colors.black54,
          showSelectedLabels: false,
          showUnselectedLabels: false,
          items: [
            BottomNavigationBarItem(
              icon: _navBubble(Icons.home_outlined, isActive: false),
              activeIcon: _navBubble(Icons.home, isActive: true),
              label: '',
            ),
            BottomNavigationBarItem(
              icon: _navBubble(Icons.star_border_outlined, isActive: false),
              activeIcon: _navBubble(Icons.star, isActive: true),
              label: '',
            ),
            BottomNavigationBarItem(
              icon: _navBubble(Icons.map_outlined, isActive: false),
              activeIcon: _navBubble(Icons.map, isActive: true),
              label: '',
            ),
            BottomNavigationBarItem(
              icon: _navBubble(Icons.pets_outlined, isActive: false),
              activeIcon: _navBubble(Icons.pets, isActive: true),
              label: '',
            ),
            BottomNavigationBarItem(
              icon: _navBubble(Icons.person_outlined, isActive: false),
              activeIcon: _navBubble(Icons.person, isActive: true),
              label: '',
            ),
          ],
        ),
      ),
    );
  }
}
