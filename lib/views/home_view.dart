import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../controllers/auth_controller.dart';
import '../controllers/donation_controller.dart';
import '../controllers/quest_controller.dart';
import '../controllers/shift_controller.dart';
import '../models/quest_model.dart';
import '../models/shift_model.dart';
import '../models/user_model.dart';
import 'donations/homepage_donation_section.dart';

class HomeView extends StatefulWidget {
  final AuthController controller;
  final AppUser currentUser;
  final QuestController questController;
  final ShiftController shiftController;

  const HomeView({
    super.key,
    required this.controller,
    required this.currentUser,
    required this.questController,
    required this.shiftController,
  });

  @override
  State<HomeView> createState() => _HomeViewState();
}

class _PreviewRecord {
  final String title;
  final String subtitle;
  final String badgeText;

  const _PreviewRecord({
    required this.title,
    required this.subtitle,
    required this.badgeText,
  });
}

class _HomeViewState extends State<HomeView>
    with SingleTickerProviderStateMixin {
  static const Color _yellow = Color(0xFFFEC00F);
  static const Color _black = Color(0xFF111111);
  static const Color _surface = Color(0xFFFAF8F2);

  final DonationController _donationController = DonationController();
  late final TabController _tabController;
  late final Stream<List<QuestModel>> _questsStream;
  late final Stream<List<ShiftModel>> _shiftsStream;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _questsStream = widget.questController.watchQuests();
    _shiftsStream = widget.shiftController.watchVisibleShifts();
  }

  @override
  void dispose() {
    _tabController.dispose();
    _donationController.dispose();
    super.dispose();
  }

  Widget _sectionContainer({
    required Widget child,
    Color color = Colors.white,
    EdgeInsetsGeometry padding = const EdgeInsets.all(16),
  }) {
    return Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.zero,
        boxShadow: [
          BoxShadow(
            color: _black.withValues(alpha: 0.28),
            blurRadius: 16,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: child,
    );
  }

  Widget _buildQuickStatusContainer(
    AsyncSnapshot<List<QuestModel>> questSnapshot,
    AsyncSnapshot<List<ShiftModel>> shiftSnapshot,
  ) {
    final quests = questSnapshot.data ?? const <QuestModel>[];
    final feedingCountLabel = questSnapshot.hasData
        ? quests
              .where((quest) => !quest.isHealthcare && quest.status == 'open')
              .length
              .toString()
        : '—';
    final healthCheckCountLabel = questSnapshot.hasData && shiftSnapshot.hasData
        ? (quests
                      .where(
                        (quest) => quest.isHealthcare && quest.status == 'open',
                      )
                      .length +
                  (shiftSnapshot.data ?? const <ShiftModel>[])
                      .where((shift) => shift.isHealthcare && !shift.hasEnded)
                      .length)
              .toString()
        : '—';

    return _sectionContainer(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Quick Status',
                style: GoogleFonts.inter(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: _black,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: _yellow,
                  borderRadius: BorderRadius.circular(50),
                ),
                child: Text(
                  'URGENT',
                  style: GoogleFonts.inter(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: _black,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.zero,
              border: Border.all(color: _black.withValues(alpha: 0.28)),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.priority_high_rounded,
                  color: _yellow,
                  size: 22,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Open quests and upcoming schedules are listed below.',
                    style: GoogleFonts.inter(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: _black,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.zero,
                    border: Border.all(color: _black.withValues(alpha: 0.28)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(
                        Icons.restaurant_outlined,
                        color: _yellow,
                        size: 20,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        feedingCountLabel,
                        style: GoogleFonts.inter(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                          color: _black,
                        ),
                      ),
                      Text(
                        'Unclaimed Feeding Quests',
                        style: GoogleFonts.inter(fontSize: 12, color: _black),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.zero,
                    border: Border.all(color: _black.withValues(alpha: 0.28)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(
                        Icons.medical_services_outlined,
                        color: _yellow,
                        size: 20,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        healthCheckCountLabel,
                        style: GoogleFonts.inter(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                          color: _black,
                        ),
                      ),
                      Text(
                        'Healthcare Tasks',
                        style: GoogleFonts.inter(fontSize: 12, color: _black),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _previewTile({
    required String title,
    required String subtitle,
    required String badgeText,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.zero,
        border: Border.all(color: _black.withValues(alpha: 0.28)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: GoogleFonts.inter(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: _black,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: GoogleFonts.inter(fontSize: 12, color: _black),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: _yellow,
              borderRadius: BorderRadius.circular(50),
            ),
            child: Text(
              badgeText,
              style: GoogleFonts.inter(
                fontSize: 11,
                fontWeight: FontWeight.bold,
                color: _black,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPreviewList({
    required Key key,
    required List<_PreviewRecord> records,
    required String emptyMessage,
  }) {
    if (records.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Text(
            emptyMessage,
            textAlign: TextAlign.center,
            style: GoogleFonts.inter(fontSize: 12, color: _black),
          ),
        ),
      );
    }

    return ListView.builder(
      key: key,
      padding: EdgeInsets.zero,
      itemCount: records.length,
      itemBuilder: (context, index) {
        final record = records[index];
        return _previewTile(
          title: record.title,
          subtitle: record.subtitle,
          badgeText: record.badgeText,
        );
      },
    );
  }

  Widget _buildPreviewStatus(String message, {bool isLoading = false}) {
    if (isLoading) {
      return const Center(child: CircularProgressIndicator(color: _yellow));
    }

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Text(
          message,
          textAlign: TextAlign.center,
          style: GoogleFonts.inter(fontSize: 12, color: _black),
        ),
      ),
    );
  }

  Widget _buildQuestPreview(AsyncSnapshot<List<QuestModel>> snapshot) {
    if (snapshot.hasError) {
      return _buildPreviewStatus('Could not load quests: ${snapshot.error}');
    }
    if (snapshot.connectionState == ConnectionState.waiting &&
        !snapshot.hasData) {
      return _buildPreviewStatus('Loading quests...', isLoading: true);
    }

    final visibleQuests = (snapshot.data ?? []).where((quest) {
      final isMine =
          quest.status == 'claimed' &&
          quest.claimedByUid == widget.currentUser.uid;
      return !quest.isHealthcare && (quest.status == 'open' || isMine);
    }).toList();

    final records = visibleQuests.map((quest) {
      final time = quest.scheduledStart ?? quest.deadlineAt;
      final timing = _formatDateTime(context, time);
      final location = [
        if (quest.zoneName.isNotEmpty) quest.zoneName,
        if (quest.petName?.isNotEmpty == true) quest.petName!,
      ].join(' • ');
      final isMine = quest.status == 'claimed';

      return _PreviewRecord(
        title: quest.title,
        subtitle: [
          if (location.isNotEmpty) location,
          quest.scheduledStart == null ? 'Until $timing' : timing,
        ].join(' • '),
        badgeText: isMine ? 'In Progress' : '${quest.rewardPoints} pts',
      );
    }).toList();

    return _buildPreviewList(
      key: const PageStorageKey('active-quests'),
      records: records,
      emptyMessage: 'No active quests right now.',
    );
  }

  Widget _buildHealthCheckPreview(
    AsyncSnapshot<List<QuestModel>> questSnapshot,
    AsyncSnapshot<List<ShiftModel>> shiftSnapshot,
  ) {
    if (questSnapshot.hasError) {
      return _buildPreviewStatus(
        'Could not load quests: ${questSnapshot.error}',
      );
    }
    if (shiftSnapshot.hasError) {
      return _buildPreviewStatus(
        'Could not load schedules: ${shiftSnapshot.error}',
      );
    }
    if ((questSnapshot.connectionState == ConnectionState.waiting &&
            !questSnapshot.hasData) ||
        (shiftSnapshot.connectionState == ConnectionState.waiting &&
            !shiftSnapshot.hasData)) {
      return _buildPreviewStatus(
        'Loading healthcare tasks...',
        isLoading: true,
      );
    }

    final healthQuests = (questSnapshot.data ?? const <QuestModel>[])
        .where((quest) => quest.isHealthcare && quest.status == 'open')
        .map((quest) {
          final time = quest.scheduledStart ?? quest.deadlineAt;
          final location = [
            if (quest.zoneName.isNotEmpty) quest.zoneName,
            if (quest.petName?.isNotEmpty == true) quest.petName!,
          ].join(' • ');
          return _PreviewRecord(
            title: quest.title,
            subtitle: [
              if (location.isNotEmpty) location,
              quest.scheduledStart == null
                  ? 'Until ${_formatDateTime(context, time)}'
                  : _formatDateTime(context, time),
            ].join(' • '),
            badgeText: 'Open',
          );
        });

    final healthShifts = (shiftSnapshot.data ?? const <ShiftModel>[])
        .where((shift) => shift.isHealthcare && !shift.hasEnded)
        .map((shift) {
          final start = _formatDateTime(context, shift.startTime);
          final end = TimeOfDay.fromDateTime(shift.endTime).format(context);
          final spots = shift.spotsRemaining;
          return _PreviewRecord(
            title: shift.title,
            subtitle: [
              '$start - $end',
              if (shift.zoneName.isNotEmpty) shift.zoneName,
              '$spots spot${spots == 1 ? '' : 's'} left',
            ].join(' • '),
            badgeText: shift.isFull ? 'Full' : 'Open',
          );
        });

    return _buildPreviewList(
      key: const PageStorageKey('health-checks'),
      records: [...healthQuests, ...healthShifts],
      emptyMessage: 'No upcoming healthcare tasks right now.',
    );
  }

  Widget _buildShiftPreview(AsyncSnapshot<List<ShiftModel>> snapshot) {
    if (snapshot.hasError) {
      return _buildPreviewStatus('Could not load schedules: ${snapshot.error}');
    }
    if (snapshot.connectionState == ConnectionState.waiting &&
        !snapshot.hasData) {
      return _buildPreviewStatus('Loading schedules...', isLoading: true);
    }

    final upcomingShifts =
        (snapshot.data ?? []).where((shift) => !shift.hasEnded).toList()
          ..sort((a, b) => a.startTime.compareTo(b.startTime));

    final records = upcomingShifts.map((shift) {
      final start = _formatDateTime(context, shift.startTime);
      final end = TimeOfDay.fromDateTime(shift.endTime).format(context);
      final spots = shift.spotsRemaining;

      return _PreviewRecord(
        title: shift.title,
        subtitle: [
          '$start - $end',
          if (shift.zoneName.isNotEmpty) shift.zoneName,
          '$spots spot${spots == 1 ? '' : 's'} left',
        ].join(' • '),
        badgeText: shift.isFull ? 'Full' : 'Open',
      );
    }).toList();

    return _buildPreviewList(
      key: const PageStorageKey('upcoming-shifts'),
      records: records,
      emptyMessage: 'No upcoming schedules right now.',
    );
  }

  String _formatDateTime(BuildContext context, DateTime value) {
    final date = MaterialLocalizations.of(context).formatShortDate(value);
    final time = TimeOfDay.fromDateTime(value).format(context);
    return '$date • $time';
  }

  Widget _buildQuestsAndShiftsContainer(
    AsyncSnapshot<List<QuestModel>> questSnapshot,
    AsyncSnapshot<List<ShiftModel>> shiftSnapshot,
  ) {
    return _sectionContainer(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TabBar(
            controller: _tabController,
            indicator: const UnderlineTabIndicator(
              borderSide: BorderSide(color: _yellow, width: 3),
            ),
            indicatorSize: TabBarIndicatorSize.label,
            dividerColor: const Color(0xFFE2E8F0),
            dividerHeight: 1,
            overlayColor: WidgetStateProperty.all(Colors.transparent),
            labelColor: _black,
            unselectedLabelColor: const Color(0xFF737373),
            labelStyle: GoogleFonts.inter(
              fontSize: 11,
              fontWeight: FontWeight.bold,
            ),
            labelPadding: const EdgeInsets.symmetric(horizontal: 2),
            tabs: const [
              Tab(text: 'Active Quests'),
              Tab(text: 'Upcoming Shifts'),
              Tab(text: 'Health Check'),
            ],
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 220,
            child: TabBarView(
              controller: _tabController,
              children: [
                _buildQuestPreview(questSnapshot),
                _buildShiftPreview(shiftSnapshot),
                _buildHealthCheckPreview(questSnapshot, shiftSnapshot),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDonationsContainer() {
    return _sectionContainer(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.start,
            children: [
              Icon(Icons.volunteer_activism_rounded, color: _yellow),
              SizedBox(width: 12),
              Text(
                'Donation Campaigns',
                style: GoogleFonts.inter(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: _black,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          HomepageDonationSection(
            controller: _donationController,
            currentUserUid: widget.currentUser.uid,
            currentUserEmail: widget.currentUser.email,
            currentUserName: widget.currentUser.email.split('@').first,
            horizontalPadding: 0,
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _surface,
      appBar: AppBar(
        title: Text(
          "TomAlaga",
          style: GoogleFonts.inter(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
        backgroundColor: _black,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            StreamBuilder<List<QuestModel>>(
              stream: _questsStream,
              builder: (context, questSnapshot) =>
                  StreamBuilder<List<ShiftModel>>(
                    stream: _shiftsStream,
                    builder: (context, shiftSnapshot) => Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _buildQuickStatusContainer(
                          questSnapshot,
                          shiftSnapshot,
                        ),
                        const SizedBox(height: 16),
                        _buildQuestsAndShiftsContainer(
                          questSnapshot,
                          shiftSnapshot,
                        ),
                      ],
                    ),
                  ),
            ),
            const SizedBox(height: 16),
            _buildDonationsContainer(),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }
}