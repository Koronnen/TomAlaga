import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:tomalaga/views/auth/login_view.dart';

import '../controllers/auth_controller.dart';
import '../controllers/campaign_controller.dart';
import '../controllers/quest_controller.dart';
import '../controllers/shift_controller.dart';
import '../models/campaign_model.dart';
import '../models/quest_model.dart';
import '../models/shift_model.dart';
import '../models/user_model.dart';
import '../views/test_campaign_view.dart';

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

  final CampaignController _homeController = CampaignController();
  late final TabController _tabController;
  late final Stream<List<QuestModel>> _questsStream;
  late final Stream<List<ShiftModel>> _shiftsStream;

  final Map<String, TextEditingController> _amountControllers = {};
  final Map<String, TextEditingController> _noteControllers = {};
  CampaignModel? _selectedAdoptionPet;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _questsStream = widget.questController.watchQuests();
    _shiftsStream = widget.shiftController.watchVisibleShifts();
  }

  TextEditingController _amountCtrlFor(String key) {
    return _amountControllers.putIfAbsent(key, () => TextEditingController());
  }

  TextEditingController _noteCtrlFor(String key) {
    return _noteControllers.putIfAbsent(key, () => TextEditingController());
  }

  @override
  void dispose() {
    _tabController.dispose();
    for (final c in _amountControllers.values) {
      c.dispose();
    }
    for (final c in _noteControllers.values) {
      c.dispose();
    }
    _homeController.dispose();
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

  ButtonStyle _buttonStyle({
    Color backgroundColor = _black,
    Color foregroundColor = Colors.white,
    EdgeInsetsGeometry padding = const EdgeInsets.symmetric(
      horizontal: 16,
      vertical: 10,
    ),
  }) {
    return ElevatedButton.styleFrom(
      backgroundColor: backgroundColor,
      foregroundColor: foregroundColor,
      elevation: 0,
      padding: padding,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(50),
        side: BorderSide.none,
      ),
      textStyle: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.bold),
    );
  }

  InputDecoration _inputDecoration({required String label, String? hint}) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      labelStyle: GoogleFonts.inter(
        color: _black,
        fontSize: 13,
        fontWeight: FontWeight.w500,
      ),
      hintStyle: GoogleFonts.inter(color: _black, fontSize: 12),
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.zero,
        borderSide: BorderSide(color: _black.withValues(alpha: 0.28)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.zero,
        borderSide: const BorderSide(color: _yellow, width: 2),
      ),
    );
  }

  void _showMessage(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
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
                  Icons.warning_amber_rounded,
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
        badgeText: isMine ? 'In Progress' : '+${quest.rewardPoints} pts',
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
            indicator: UnderlineTabIndicator(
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

  Future<void> _handleDonate(CampaignModel campaign) async {
    final amountCtrl = _amountCtrlFor(campaign.id);
    final noteCtrl = _noteCtrlFor(campaign.id);
    final amount = double.tryParse(amountCtrl.text.trim()) ?? 0;

    try {
      await _homeController.submitDonation(
        campaign: campaign,
        amount: amount,
        note: noteCtrl.text,
      );
      amountCtrl.clear();
      noteCtrl.clear();
      _showMessage(
        'Thank you! Recorded PHP ${amount.toStringAsFixed(0)} donation.',
      );
    } catch (e) {
      _showMessage(e.toString().replaceFirst('Exception: ', ''));
    }
  }

  Future<void> _openAdoptDialog(CampaignModel campaign) async {
    final contactCtrl = TextEditingController();
    final reasonCtrl = TextEditingController();

    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.zero,
          side: BorderSide(color: _black.withValues(alpha: 0.28)),
        ),
        title: Text(
          campaign.title,
          style: GoogleFonts.inter(
            fontWeight: FontWeight.bold,
            fontSize: 17,
            color: _black,
          ),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: contactCtrl,
              decoration: _inputDecoration(
                label: 'Contact Number / Messenger',
                hint: 'e.g. 0917-XXX-XXXX',
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: reasonCtrl,
              minLines: 2,
              maxLines: 3,
              decoration: _inputDecoration(
                label: 'Home Environment & Experience',
                hint: 'Tell us briefly about your home & pet experience...',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text('Cancel', style: GoogleFonts.inter(color: _black)),
          ),
          ElevatedButton(
            style: _buttonStyle(
              backgroundColor: _yellow,
              foregroundColor: _black,
            ),
            onPressed: () async {
              try {
                await _homeController.submitAdoptionInquiry(
                  campaign: campaign,
                  contact: contactCtrl.text,
                  reason: reasonCtrl.text,
                );
                if (ctx.mounted) Navigator.pop(ctx);
                _showMessage('Adoption inquiry submitted! We will reach out.');
              } catch (e) {
                _showMessage(e.toString().replaceFirst('Exception: ', ''));
              }
            },
            child: const Text('Submit Inquiry'),
          ),
        ],
      ),
    );
  }

  Widget _buildCampaignCard(CampaignModel campaign) {
    final isDonation = campaign.isDonation;
    final progress = (isDonation && campaign.goalAmount > 0)
        ? (campaign.raisedAmount / campaign.goalAmount).clamp(0.0, 1.0)
        : 0.0;
    final isSubmitting = _homeController.submittingCampaignIds.contains(
      campaign.id,
    );

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.zero,
        border: Border.all(color: _black.withValues(alpha: 0.28)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Text(
                  campaign.title,
                  style: GoogleFonts.inter(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: _black,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: _yellow,
                  borderRadius: BorderRadius.circular(50),
                ),
                child: Text(
                  isDonation ? 'DONATION' : 'ADOPTION',
                  style: GoogleFonts.inter(
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    color: _black,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            campaign.description,
            style: GoogleFonts.inter(fontSize: 12, color: _black),
          ),
          if (isDonation) ...[
            if (campaign.goalAmount > 0) ...[
              const SizedBox(height: 10),
              ClipRRect(
                borderRadius: BorderRadius.circular(50),
                child: LinearProgressIndicator(
                  value: progress,
                  minHeight: 8,
                  backgroundColor: _black.withValues(alpha: 0.28),
                  valueColor: const AlwaysStoppedAnimation<Color>(_yellow),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'PHP ${campaign.raisedAmount.toStringAsFixed(0)} raised of PHP ${campaign.goalAmount.toStringAsFixed(0)} goal',
                style: GoogleFonts.inter(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: _black,
                ),
              ),
            ],
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  flex: 2,
                  child: TextField(
                    controller: _amountCtrlFor(campaign.id),
                    keyboardType: TextInputType.number,
                    style: GoogleFonts.inter(fontSize: 13),
                    decoration: _inputDecoration(
                      label: 'Amount (PHP)',
                      hint: '100',
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  flex: 3,
                  child: TextField(
                    controller: _noteCtrlFor(campaign.id),
                    style: GoogleFonts.inter(fontSize: 13),
                    decoration: _inputDecoration(
                      label: 'Ref # / Note',
                      hint: 'Optional',
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                style: _buttonStyle(
                  backgroundColor: _yellow,
                  foregroundColor: _black,
                  padding: const EdgeInsets.symmetric(vertical: 11),
                ),
                onPressed: isSubmitting ? null : () => _handleDonate(campaign),
                child: Text(isSubmitting ? 'Submitting...' : 'Donate'),
              ),
            ),
          ] else ...[
            const SizedBox(height: 10),
            Align(
              alignment: Alignment.centerRight,
              child: ElevatedButton(
                style: _buttonStyle(
                  backgroundColor: _yellow,
                  foregroundColor: _black,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                ),
                onPressed: () => _openAdoptDialog(campaign),
                child: const Text('Inquire / Adopt'),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildAdoptionDropdownCard(List<CampaignModel> adoptionPets) {
    if (adoptionPets.isEmpty) return const SizedBox.shrink();

    final currentSelection =
        adoptionPets.any((p) => p.id == _selectedAdoptionPet?.id)
        ? adoptionPets.firstWhere((p) => p.id == _selectedAdoptionPet?.id)
        : adoptionPets.first;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.zero,
        border: Border.all(color: _black.withValues(alpha: 0.28)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Adopt a Campus Pet',
                style: GoogleFonts.inter(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: _black,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: _yellow,
                  borderRadius: BorderRadius.circular(50),
                ),
                child: Text(
                  'ADOPTION',
                  style: GoogleFonts.inter(
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    color: _black,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          DropdownButtonFormField<CampaignModel>(
            value: currentSelection,
            isExpanded: true,
            decoration: _inputDecoration(label: 'Select Pet for Adoption'),
            items: adoptionPets.map((pet) {
              return DropdownMenuItem<CampaignModel>(
                value: pet,
                child: Text(
                  pet.title,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.inter(fontSize: 13, color: _black),
                ),
              );
            }).toList(),
            onChanged: (val) {
              if (val != null) {
                setState(() => _selectedAdoptionPet = val);
              }
            },
          ),
          if (currentSelection.description.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              currentSelection.description,
              style: GoogleFonts.inter(fontSize: 12, color: _black),
            ),
          ],
          const SizedBox(height: 10),
          Align(
            alignment: Alignment.centerRight,
            child: ElevatedButton(
              style: _buttonStyle(
                backgroundColor: _yellow,
                foregroundColor: _black,
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
              ),
              onPressed: () => _openAdoptDialog(currentSelection),
              child: const Text('Inquire / Adopt'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCampaignsContainer() {
    return ListenableBuilder(
      listenable: _homeController,
      builder: (context, _) {
        return _sectionContainer(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      'Donation & Adoption Campaigns',
                      style: GoogleFonts.inter(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: _black,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              StreamBuilder<List<CampaignModel>>(
                stream: _homeController.watchActiveCampaigns(),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(
                      child: Padding(
                        padding: EdgeInsets.symmetric(vertical: 16),
                        child: CircularProgressIndicator(color: _yellow),
                      ),
                    );
                  }

                  if (snapshot.hasError) {
                    return Text(
                      'Could not load campaigns: ${snapshot.error}',
                      style: GoogleFonts.inter(fontSize: 12, color: _black),
                    );
                  }

                  final campaigns = snapshot.data ?? [];
                  final donationCampaigns = campaigns
                      .where((c) => c.isDonation)
                      .toList();
                  final adoptionPets = campaigns
                      .where((c) => c.isAdoption)
                      .toList();

                  if (donationCampaigns.isEmpty && adoptionPets.isEmpty) {
                    return Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.zero,
                        border: Border.all(
                          color: _black.withValues(alpha: 0.28),
                        ),
                      ),
                      child: Text(
                        'No active donation or adoption campaigns right now.',
                        style: GoogleFonts.inter(fontSize: 13, color: _black),
                      ),
                    );
                  }

                  return Column(
                    children: [
                      ...donationCampaigns.map(_buildCampaignCard),
                      _buildAdoptionDropdownCard(adoptionPets),
                    ],
                  );
                },
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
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
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: IconButton(
              icon: const Icon(Icons.logout),
              onPressed: () async {
                await FirebaseAuth.instance.signOut();
                if (!context.mounted) return;
                Navigator.of(context, rootNavigator: true).pushAndRemoveUntil(
                  MaterialPageRoute(builder: (_) => const LoginView()),
                  (route) => false,
                );
              },
              style: IconButton.styleFrom(
                backgroundColor: _yellow,
                foregroundColor: _black,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.zero),
              ),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.build_circle_outlined),
            tooltip: 'Test Campaigns',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const CampaignTestView()),
              );
            },
            style: IconButton.styleFrom(
              backgroundColor: _yellow,
              foregroundColor: _black,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.zero),
            ),
          ),
        ],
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
            _buildCampaignsContainer(),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }
}
