import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:leavecare/utils/email.dart';
import 'package:leavecare/utils/routes.dart';
import 'package:leavecare/utils/fetch_user_data.dart';
import 'package:leavecare/utils/dates.dart';
import 'package:leavecare/utils/names.dart';
import 'package:leavecare/utils/validators.dart';
import 'package:leavecare/widget/app_colors.dart';
import 'package:leavecare/widget/auth_layout.dart' show LoadingButton;
import 'package:leavecare/widget/leave_ui.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  int _selectedIndex = 0;
  late TextEditingController _startDateController;
  late TextEditingController _endDateController;
  DateTime? _startDate;
  DateTime? _endDate;
  final GlobalKey<FormState> _leaveFormKey = GlobalKey<FormState>();
  bool _isSubmitting = false;
  Future<List<Map<String, dynamic>>>? _approvalsFuture;
  int _approvalCount = 0;
  String _updatedPhoneNumber = '';
  String _updatedDepartment = '';
  String userPhone = '';
  String userDept = '';
  String userEmail = FirebaseAuth.instance.currentUser?.email ?? 'Unknown';
  List<Map<String, dynamic>> _leaveRequests = [];
  String _supervisorName = '';

  String _leaveType = '';

  var _timeOff = '';

  String _supervisorEmail = '';

  @override
  void initState() {
    super.initState();
    fetchData();
    _fetchLeaveRequests();
    _loadApprovals();
    _startDateController = TextEditingController();
    _endDateController = TextEditingController();
  }

  @override
  void dispose() {
    _startDateController.dispose();
    _endDateController.dispose();
    super.dispose();
  }

  Future<void> fetchData() async {
    await fetchUserData((phoneNumber, department) {
      setState(() {
        userPhone = phoneNumber;
        userDept = department;
      });
    }, () => mounted);
  }

  Future<void> _selectDate(BuildContext context,
      {required bool isStart}) async {
    final DateTime today = DateUtils.dateOnly(DateTime.now());
    // The end date can never be earlier than the chosen start date.
    final DateTime firstDate =
        !isStart && _startDate != null ? _startDate! : DateTime(2022);
    DateTime initialDate = (isStart ? _startDate : _endDate) ??
        (!isStart && _startDate != null ? _startDate! : today);
    if (initialDate.isBefore(firstDate)) initialDate = firstDate;

    final DateTime? pickedDate = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: firstDate,
      lastDate: DateTime(2100),
    );
    if (pickedDate != null && mounted) {
      setState(() {
        if (isStart) {
          _startDate = pickedDate;
          _startDateController.text = formatDate(pickedDate);
          // Clear an end date that now falls before the new start date.
          if (_endDate != null && _endDate!.isBefore(pickedDate)) {
            _endDate = null;
            _endDateController.clear();
          }
        } else {
          _endDate = pickedDate;
          _endDateController.text = formatDate(pickedDate);
        }
      });
    }
  }

  /// Asks before signing out, so a stray tap does not log the user out.
  Future<void> _confirmLogout() async {
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Log out?'),
        content: const Text('You will need to log in again to use LeaveCare.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Log out'),
          ),
        ],
      ),
    );
    if (confirmed == true) await _logout();
  }

  Future<void> _logout() async {
    FirebaseAuth auth = FirebaseAuth.instance;
    await auth.signOut();
    if (!mounted) return;
    Navigator.of(context).pushReplacementNamed(MyRoutes.loginRoute);
  }

  static const _tabSubtitles = [
    'Plan some time off',
    'Your requests so far',
    'Requests waiting for you',
    'Your details',
  ];

  void _selectTab(int index) {
    setState(() => _selectedIndex = index);
    // Load the latest queue each time the approval tab is opened
    if (index == 2) _reloadApprovals();
  }

  PreferredSizeWidget _buildHeader(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final name = firstNameFromEmail(userEmail);
    return AppBar(
      toolbarHeight: 84,
      titleSpacing: 20,
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            name.isEmpty ? 'Hello' : 'Hi, $name',
            style: textTheme.headlineSmall
                ?.copyWith(color: AppColors.evergreenDark),
          ),
          const SizedBox(height: 2),
          Text(
            _tabSubtitles[_selectedIndex],
            style: textTheme.bodyMedium?.copyWith(color: AppColors.muted),
          ),
        ],
      ),
      actions: [
        Padding(
          padding: const EdgeInsets.only(right: 20),
          child: Semantics(
            button: true,
            label: 'Open profile',
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: () => _selectTab(3),
              child: CircleAvatar(
                radius: 22,
                backgroundColor: AppColors.evergreen,
                foregroundColor: Colors.white,
                child: Text(
                  initialsFromEmail(userEmail),
                  style: textTheme.titleMedium?.copyWith(color: Colors.white),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildNavigationBar() {
    return Container(
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: AppColors.line)),
      ),
      child: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: _selectTab,
        destinations: [
          const NavigationDestination(
            icon: Icon(Icons.edit_calendar_outlined),
            selectedIcon: Icon(Icons.edit_calendar_rounded),
            label: 'Request',
          ),
          const NavigationDestination(
            icon: Icon(Icons.history_rounded),
            selectedIcon: Icon(Icons.history_rounded),
            label: 'History',
          ),
          NavigationDestination(
            icon: Badge(
              isLabelVisible: _approvalCount > 0,
              label: Text('$_approvalCount'),
              backgroundColor: AppColors.apricot,
              textColor: Colors.white,
              child: const Icon(Icons.fact_check_outlined),
            ),
            selectedIcon: Badge(
              isLabelVisible: _approvalCount > 0,
              label: Text('$_approvalCount'),
              backgroundColor: AppColors.apricot,
              textColor: Colors.white,
              child: const Icon(Icons.fact_check_rounded),
            ),
            label: 'Approvals',
          ),
          const NavigationDestination(
            icon: Icon(Icons.person_outline_rounded),
            selectedIcon: Icon(Icons.person_rounded),
            label: 'Profile',
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: _buildHeader(context),
      body: RefreshIndicator(
        onRefresh: _refreshAll,
        child: SingleChildScrollView(
          // Always scrollable so pull-to-refresh works on short tabs too
          physics: const AlwaysScrollableScrollPhysics(),
          child: Column(
            children: [
              if (_selectedIndex == 0) _buildLeaveRequestForm(context),
              if (_selectedIndex == 1) _buildLeaveHistory(context),
              if (_selectedIndex == 2) _buildLeaveApproval(context),
              if (_selectedIndex == 3) _buildProfileContentCard(context),
            ],
          ),
        ),
      ),
      bottomNavigationBar: _buildNavigationBar(),
    );
  }

  Widget _buildLeaveApproval(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
      child: FutureBuilder<List<Map<String, dynamic>>>(
        future: _approvalsFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Padding(
              padding: EdgeInsets.symmetric(vertical: 40),
              child: Center(child: CircularProgressIndicator()),
            );
          } else if (snapshot.hasError) {
            return const EmptyState(
              icon: Icons.cloud_off_rounded,
              title: 'Could not load approvals',
              message: 'Check your connection, then pull down to try again.',
              color: AppColors.clay,
              background: AppColors.claySoft,
            );
          } else if (!snapshot.hasData || snapshot.data!.isEmpty) {
            return const EmptyState(
              icon: Icons.task_alt_rounded,
              title: "You're all caught up",
              message: 'When someone asks you for leave, their request '
                  'shows up here.',
            );
          }
          final leaveApprovals = snapshot.data!;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _buildApprovalBanner(context, leaveApprovals.length),
              const SizedBox(height: 16),
              for (final approval in leaveApprovals)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: _buildLeaveApprovalCard(context, approval),
                ),
            ],
          );
        },
      ),
    );
  }

  /// Apricot banner that says how many requests are waiting.
  Widget _buildApprovalBanner(BuildContext context, int count) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.apricotSoft,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: const BoxDecoration(
              color: AppColors.apricot,
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.inbox_rounded, color: Colors.white),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              count == 1
                  ? '1 request needs your decision'
                  : '$count requests need your decision',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: AppColors.apricotInk,
                  ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLeaveApprovalCard(
      BuildContext context, Map<String, dynamic> approval) {
    final textTheme = Theme.of(context).textTheme;
    final String email = approval['user_email'] as String? ?? '';
    final String name = firstNameFromEmail(email);
    final String start = approval['start_date'] as String? ?? '';
    final String end = approval['end_date'] as String? ?? '';
    final int days =
        leaveDayCount(DateTime.tryParse(start), DateTime.tryParse(end));
    final String phone = approval['user_phone'] as String? ?? '';
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 23,
                  backgroundColor: AppColors.mint,
                  child: Text(
                    initialsFromEmail(email),
                    style: textTheme.titleMedium
                        ?.copyWith(color: AppColors.evergreen),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(name.isEmpty ? 'Team member' : name,
                          style: textTheme.titleMedium),
                      Text(
                        email,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.bodySmall
                            ?.copyWith(color: AppColors.muted),
                      ),
                    ],
                  ),
                ),
                const StatusChip(status: 'Pending'),
              ],
            ),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.cream,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.line),
              ),
              child: Row(
                children: [
                  LeaveTypeBadge(type: approval['leave_type'] as String?),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          approval['leave_type'] as String? ?? 'Leave',
                          style: textTheme.titleSmall
                              ?.copyWith(fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          formatDateRange(start, end),
                          style: textTheme.bodyMedium,
                        ),
                        Text(
                          [
                            approval['time_off'] as String? ?? '',
                            if (days > 1) '$days days',
                          ].where((t) => t.isNotEmpty).join(' · '),
                          style: textTheme.bodySmall
                              ?.copyWith(color: AppColors.muted),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            if (phone.isNotEmpty) ...[
              const SizedBox(height: 12),
              DetailLine(icon: Icons.phone_outlined, text: phone),
            ],
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () =>
                        _handleLeaveDecision(context, 'rejected', approval),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.clay,
                      side: const BorderSide(
                          color: AppColors.claySoft, width: 1.6),
                    ),
                    icon: const Icon(Icons.close_rounded),
                    label: const Text('Decline'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: FilledButton.icon(
                    onPressed: () =>
                        _handleLeaveDecision(context, 'accepted', approval),
                    style: FilledButton.styleFrom(
                        minimumSize: const Size.fromHeight(50)),
                    icon: const Icon(Icons.check_rounded),
                    label: const Text('Approve'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  /// Reloads the profile, leave history and approval queue.
  Future<void> _refreshAll() async {
    await Future.wait([
      fetchData(),
      _fetchLeaveRequests(),
      _loadApprovals(),
    ]);
  }

  /// Starts loading the approval queue and keeps the count shown on the
  /// Approvals tab's badge in step with it.
  Future<List<Map<String, dynamic>>> _loadApprovals() {
    final approvals = _fetchLeaveApprovals();
    _approvalsFuture = approvals;
    approvals.then((list) {
      if (mounted) setState(() => _approvalCount = list.length);
    }).catchError((_) {});
    return approvals;
  }

  void _reloadApprovals() {
    setState(() {
      _loadApprovals();
    });
  }

  /// Removes the request from the supervisor's queue and records the
  /// decision on the employee's own copy of the request.
  Future<void> _handleLeaveDecision(BuildContext context, String decision,
      Map<String, dynamic> approval) async {
    final String supervisorEmail =
        (FirebaseAuth.instance.currentUser?.email ?? '').toLowerCase();
    try {
      // Remove this exact entry rather than whatever sits at a list index,
      // which could be a different request if the queue changed meanwhile.
      await FirebaseFirestore.instance
          .collection('supervisor')
          .doc(supervisorEmail)
          .update({
        'leave_approvals': FieldValue.arrayRemove([approval])
      });

      String message = 'The leave has been $decision.';
      final String? userId = approval['user_id'] as String?;
      final String? requestId = approval['request_id'] as String?;
      if (userId != null && requestId != null) {
        try {
          await _updateRequestStatus(userId, requestId, decision);
        } catch (e) {
          debugPrint('Error updating the employee\'s request status: $e');
          message += " The employee's history could not be updated.";
        }
      }

      if (!mounted) return;
      _reloadApprovals();
      _showDialog(this.context, 'Leave $decision', message);
    } catch (e) {
      if (!mounted) return;
      _showDialog(this.context, 'Error',
          'An error occurred while updating the leave status: $e');
    }
  }

  /// Sets the status of one request in the employee's leave_requests array.
  Future<void> _updateRequestStatus(
      String userId, String requestId, String decision) async {
    final DocumentReference userDocRef =
        FirebaseFirestore.instance.collection('users').doc(userId);
    final String status = decision[0].toUpperCase() + decision.substring(1);
    await FirebaseFirestore.instance.runTransaction((transaction) async {
      final DocumentSnapshot userDoc = await transaction.get(userDocRef);
      if (!userDoc.exists) return;
      final List<dynamic> requests =
          (userDoc.data() as Map<String, dynamic>)['leave_requests'] ?? [];
      final List<dynamic> updated = requests.map((request) {
        if (request is Map && request['id'] == requestId) {
          return {...request, 'status': status};
        }
        return request;
      }).toList();
      transaction.update(userDocRef, {'leave_requests': updated});
    });
  }

  void _showDialog(BuildContext context, String title, String content) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Text(title),
          content: Text(content),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
              },
              child: const Text('OK'),
            ),
          ],
        );
      },
    );
  }

  Future<List<Map<String, dynamic>>> _fetchLeaveApprovals() async {
    String userEmail = FirebaseAuth.instance.currentUser?.email ?? '';

    if (userEmail.isNotEmpty) {
      try {
        DocumentSnapshot supervisorDoc = await FirebaseFirestore.instance
            .collection('supervisor')
            .doc(userEmail)
            .get();
        if (supervisorDoc.exists) {
          List<dynamic> leaveApprovals = supervisorDoc['leave_approvals'] ?? [];
          return leaveApprovals.cast<Map<String, dynamic>>();
        } else {
          debugPrint('Supervisor document does not exist');
        }
      } catch (e) {
        debugPrint('Error fetching leave approvals: $e');
      }
    } else {
      debugPrint('User email is empty');
    }
    return []; // Return an empty list if no data is found
  }

  Widget _buildLeaveHistory(BuildContext context) {
    int count(String status) => _leaveRequests
        .where((r) =>
            StatusStyle.of(r['status'] as String?).label ==
            StatusStyle.of(status).label)
        .length;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (_leaveRequests.isNotEmpty)
            Row(
              children: [
                _buildStatTile(context, 'Pending', count('Pending')),
                const SizedBox(width: 10),
                _buildStatTile(context, 'Accepted', count('Accepted')),
                const SizedBox(width: 10),
                _buildStatTile(context, 'Rejected', count('Rejected')),
              ],
            ),
          const SizedBox(height: 16),
          if (_leaveRequests.isNotEmpty)
            for (final request in _leaveRequests)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: _buildHistoryCard(context, request),
              )
          else
            EmptyState(
              icon: Icons.beach_access_rounded,
              title: 'No leave requests yet',
              message: 'Requests you send show up here, with whether they '
                  'were approved.',
              actionLabel: 'Request leave',
              onAction: () => _selectTab(0),
            ),
        ],
      ),
    );
  }

  /// One of the three counters at the top of the history tab.
  Widget _buildStatTile(BuildContext context, String status, int value) {
    final style = StatusStyle.of(status);
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        decoration: BoxDecoration(
          color: style.background,
          borderRadius: BorderRadius.circular(18),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(style.icon, color: style.foreground, size: 20),
            const SizedBox(height: 8),
            Text(
              '$value',
              style: Theme.of(context)
                  .textTheme
                  .headlineSmall
                  ?.copyWith(color: style.foreground),
            ),
            Text(
              style.label,
              style: TextStyle(
                  color: style.foreground, fontWeight: FontWeight.w600),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHistoryCard(BuildContext context, Map<String, dynamic> request) {
    final textTheme = Theme.of(context).textTheme;
    final String status = request['status'] as String? ?? 'Pending';
    final String start = request['start_date'] as String? ?? '';
    final String end = request['end_date'] as String? ?? '';
    final int days =
        leaveDayCount(DateTime.tryParse(start), DateTime.tryParse(end));
    final String supervisor = request['supervisor_name'] as String? ?? '';
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                LeaveTypeBadge(
                    type: request['leave_type'] as String?, status: status),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        request['leave_type'] as String? ?? 'Leave',
                        style: textTheme.titleMedium,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        formatDateRange(start, end),
                        style: textTheme.bodyMedium
                            ?.copyWith(color: AppColors.muted),
                      ),
                    ],
                  ),
                ),
                StatusChip(status: status),
              ],
            ),
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 12),
              child: Divider(height: 1, color: AppColors.line),
            ),
            Row(
              children: [
                Expanded(
                  child: DetailLine(
                    icon: Icons.timelapse_rounded,
                    text: [
                      request['time_off'] as String? ?? '',
                      if (days > 1) '$days days',
                    ].where((t) => t.isNotEmpty).join(' · '),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: DetailLine(
                    icon: Icons.person_outline_rounded,
                    text: supervisor.isEmpty ? 'No supervisor' : supervisor,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLeaveRequestForm(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final int days = leaveDayCount(_startDate, _endDate);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
      child: Form(
        key: _leaveFormKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildRequesterCard(context),
            const SizedBox(height: 16),
            SectionCard(
              title: 'What kind of leave?',
              child: ChoiceChipsField(
                options: leaveTypes,
                iconFor: leaveTypeIcon,
                onChanged: (value) => _leaveType = value,
                validator: (value) => Validators.required(value, 'Leave type'),
              ),
            ),
            const SizedBox(height: 12),
            SectionCard(
              title: 'When?',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: _startDateController,
                          readOnly: true,
                          onTap: () => _selectDate(context, isStart: true),
                          validator: (value) =>
                              Validators.required(value, 'Start date'),
                          decoration: const InputDecoration(
                            labelText: 'From',
                            prefixIcon: Icon(Icons.event_rounded),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: TextFormField(
                          controller: _endDateController,
                          readOnly: true,
                          onTap: () => _selectDate(context, isStart: false),
                          validator: (value) =>
                              Validators.required(value, 'End date') ??
                              Validators.dateRange(_startDate, _endDate),
                          decoration: const InputDecoration(
                            labelText: 'To',
                            prefixIcon: Icon(Icons.event_available_rounded),
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (days > 0) ...[
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 10),
                      decoration: BoxDecoration(
                        color: AppColors.mint,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.wb_sunny_outlined,
                              size: 18, color: AppColors.evergreen),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              '${days == 1 ? '1 day' : '$days days'} · '
                              '${formatDateRange(_startDateController.text, _endDateController.text)}',
                              style: textTheme.bodyMedium?.copyWith(
                                color: AppColors.evergreenDark,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 16),
                  Text('How much time off?',
                      style: textTheme.bodyMedium
                          ?.copyWith(color: AppColors.muted)),
                  const SizedBox(height: 10),
                  ChoiceChipsField(
                    options: timeOffOptions,
                    onChanged: (value) => _timeOff = value,
                    validator: (value) =>
                        Validators.required(value, 'Time off'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            SectionCard(
              title: 'Who approves it?',
              child: Column(
                children: [
                  TextFormField(
                    decoration: const InputDecoration(
                      labelText: 'Supervisor name',
                      prefixIcon: Icon(Icons.badge_outlined),
                    ),
                    textCapitalization: TextCapitalization.words,
                    textInputAction: TextInputAction.next,
                    onChanged: (value) => _supervisorName = value,
                    validator: (value) =>
                        Validators.required(value, 'Supervisor name'),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    decoration: const InputDecoration(
                      labelText: 'Supervisor email',
                      prefixIcon: Icon(Icons.alternate_email_rounded),
                    ),
                    keyboardType: TextInputType.emailAddress,
                    onChanged: (value) => _supervisorEmail = value,
                    validator: (value) =>
                        Validators.email(value, fieldName: 'Supervisor email'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            LoadingButton(
              label: 'Send request',
              icon: Icons.send_rounded,
              isLoading: _isSubmitting,
              onPressed: _submitLeaveRequest,
            ),
            const SizedBox(height: 10),
            Text(
              'Your mail app opens with the request written for your '
              'supervisor, and it is saved to your history.',
              textAlign: TextAlign.center,
              style: textTheme.bodySmall?.copyWith(color: AppColors.muted),
            ),
          ],
        ),
      ),
    );
  }

  /// Evergreen card at the top of the form showing who is asking.
  Widget _buildRequesterCard(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    Widget detail(IconData icon, String text) => Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.14),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 16, color: Colors.white),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  text,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.bodySmall?.copyWith(color: Colors.white),
                ),
              ),
            ],
          ),
        );
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: AppColors.heroGradient,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'New leave request',
                  style: textTheme.titleLarge?.copyWith(color: Colors.white),
                ),
              ),
              const Icon(Icons.flight_takeoff_rounded,
                  color: AppColors.apricot, size: 28),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            userEmail,
            style: textTheme.bodyMedium
                ?.copyWith(color: Colors.white.withOpacity(0.85)),
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              detail(Icons.apartment_rounded, _displayValue(userDept)),
              detail(Icons.phone_rounded, _displayValue(userPhone)),
            ],
          ),
        ],
      ),
    );
  }

  /// Validates the form, opens the email to the supervisor, saves the
  /// request and tells the user how it went.
  Future<void> _submitLeaveRequest() async {
    if (!_leaveFormKey.currentState!.validate()) return;
    setState(() => _isSubmitting = true);

    final bool emailOpened = await sendLeaveRequestEmail(LeaveEmailDetails(
      employeeEmail: userEmail,
      supervisorName: _supervisorName.trim(),
      supervisorEmail: _supervisorEmail.trim(),
      leaveType: _leaveType,
      startDate: _startDateController.text,
      endDate: _endDateController.text,
      timeOff: _timeOff,
    ));
    final bool saved = await _saveLeaveRequestData();
    if (!mounted) return;
    setState(() => _isSubmitting = false);

    final messenger = ScaffoldMessenger.of(context);
    if (!saved) {
      messenger.showSnackBar(const SnackBar(
          content:
              Text('Could not save your leave request. Please try again.')));
      return;
    }
    messenger.showSnackBar(SnackBar(
        content: Text(emailOpened
            ? 'Leave request saved and email opened for your supervisor.'
            : 'Leave request saved, but no mail app could be opened.')));
    _resetLeaveForm();
    _fetchLeaveRequests();
  }

  void _resetLeaveForm() {
    _leaveFormKey.currentState?.reset();
    _startDateController.clear();
    _endDateController.clear();
    setState(() {
      _startDate = null;
      _endDate = null;
      _leaveType = '';
      _timeOff = '';
      _supervisorName = '';
      _supervisorEmail = '';
    });
  }

  /// Saves the request to the user's record and queues it for the supervisor.
  /// Returns false if the request could not be saved.
  Future<bool> _saveLeaveRequestData() async {
    String userId = FirebaseAuth.instance.currentUser?.uid ?? '';
    // Firebase Auth stores emails in lower case, and the approval tab looks
    // the supervisor's document up by that email, so normalise it here.
    String supervisorEmail = _supervisorEmail.trim().toLowerCase();
    if (userId.isEmpty) return false;

    // A shared id links the employee's request to the supervisor's queue
    // entry, so a decision can update the right request later.
    final String requestId =
        '${userId}_${DateTime.now().millisecondsSinceEpoch}';

    // Create a new leave request entry
    Map<String, dynamic> newLeaveRequest = {
      'id': requestId,
      'status': 'Pending',
      'created_at': DateTime.now().toIso8601String(),
      'leave_type': _leaveType,
      'start_date': _startDateController.text,
      'end_date': _endDateController.text,
      'time_off': _timeOff,
      'supervisor_name': _supervisorName.trim(),
      'supervisor_email': supervisorEmail,
    };

    // Create the matching entry for the supervisor's approval queue
    Map<String, dynamic> newLeaveApproval = {
      'request_id': requestId,
      'user_id': userId,
      'leave_type': _leaveType,
      'start_date': _startDateController.text,
      'end_date': _endDateController.text,
      'time_off': _timeOff,
      'user_email': userEmail, // Add user's email
      'user_phone': userPhone, // Add user's phone number
    };

    try {
      // Add the new entry to the 'leave_requests' array
      await FirebaseFirestore.instance.collection('users').doc(userId).update({
        'leave_requests': FieldValue.arrayUnion([newLeaveRequest])
      });

      // Add the new entry to the 'leave_approvals' array in the supervisor's
      // document. This is the collection the Leave Approval tab reads, and
      // merge creates the document the first time a supervisor is used.
      await FirebaseFirestore.instance
          .collection('supervisor')
          .doc(supervisorEmail)
          .set({
        'leave_approvals': FieldValue.arrayUnion([newLeaveApproval])
      }, SetOptions(merge: true));
      return true;
    } catch (e) {
      debugPrint('Error saving leave request: $e');
      return false;
    }
  }

  /// Shows 'Not set' for profile fields the user has not filled in yet.
  String _displayValue(String value) =>
      value.trim().isEmpty || value == 'Unknown' ? 'Not set' : value;

  Widget _buildProfileContentCard(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final name = firstNameFromEmail(userEmail);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 20),
            decoration: BoxDecoration(
              gradient: AppColors.heroGradient,
              borderRadius: BorderRadius.circular(24),
            ),
            child: Column(
              children: [
                Container(
                  padding: const EdgeInsets.all(4),
                  decoration: const BoxDecoration(
                    color: AppColors.apricot,
                    shape: BoxShape.circle,
                  ),
                  child: CircleAvatar(
                    radius: 40,
                    backgroundColor: Colors.white,
                    child: Text(
                      initialsFromEmail(userEmail),
                      style: textTheme.headlineSmall
                          ?.copyWith(color: AppColors.evergreen),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  name.isEmpty ? 'Your profile' : name,
                  style: textTheme.titleLarge?.copyWith(color: Colors.white),
                ),
                const SizedBox(height: 2),
                Text(
                  userEmail,
                  textAlign: TextAlign.center,
                  style: textTheme.bodyMedium
                      ?.copyWith(color: Colors.white.withOpacity(0.85)),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          SectionCard(
            title: 'Details',
            child: Column(
              children: [
                _buildProfileTile(context, Icons.mail_outline_rounded, 'Email',
                    _displayValue(userEmail)),
                const Divider(height: 24, color: AppColors.line),
                _buildProfileTile(context, Icons.phone_outlined, 'Phone',
                    _displayValue(userPhone)),
                const Divider(height: 24, color: AppColors.line),
                _buildProfileTile(context, Icons.apartment_rounded,
                    'Department', _displayValue(userDept)),
              ],
            ),
          ),
          const SizedBox(height: 16),
          OutlinedButton.icon(
            onPressed: () => _showEditDialog(context),
            icon: const Icon(Icons.edit_outlined),
            label: const Text('Edit profile'),
          ),
          const SizedBox(height: 8),
          TextButton.icon(
            onPressed: _confirmLogout,
            style: TextButton.styleFrom(
              foregroundColor: AppColors.clay,
              minimumSize: const Size.fromHeight(48),
            ),
            icon: const Icon(Icons.logout_rounded),
            label: const Text('Log out'),
          ),
        ],
      ),
    );
  }

  Widget _buildProfileTile(
      BuildContext context, IconData icon, String label, String value) {
    final textTheme = Theme.of(context).textTheme;
    final bool missing = value == 'Not set';
    return Row(
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: AppColors.mint,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, color: AppColors.evergreen, size: 20),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label,
                  style: textTheme.bodySmall?.copyWith(color: AppColors.muted)),
              const SizedBox(height: 2),
              Text(
                value,
                style: textTheme.bodyLarge?.copyWith(
                  color: missing ? AppColors.muted : AppColors.ink,
                  fontStyle: missing ? FontStyle.italic : FontStyle.normal,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  void _showEditDialog(BuildContext context) {
    // Start from the saved values so a field the user does not touch keeps
    // its value instead of being saved as an empty string.
    _updatedPhoneNumber = userPhone == 'Unknown' ? '' : userPhone;
    _updatedDepartment = userDept == 'Unknown' ? '' : userDept;
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Edit profile'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextFormField(
              initialValue: _updatedPhoneNumber,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(
                labelText: 'Phone',
                prefixIcon: Icon(Icons.phone_outlined),
              ),
              onChanged: (value) => _updatedPhoneNumber = value,
            ),
            const SizedBox(height: 12),
            TextFormField(
              initialValue: _updatedDepartment,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(
                labelText: 'Department',
                prefixIcon: Icon(Icons.apartment_rounded),
              ),
              onChanged: (value) => _updatedDepartment = value,
            ),
          ],
        ),
        actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              Navigator.pop(context);
              _saveUserData();
            },
            style: FilledButton.styleFrom(minimumSize: const Size(96, 44)),
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  Future<void> _fetchLeaveRequests() async {
    String userId = FirebaseAuth.instance.currentUser?.uid ?? '';
    if (userId.isNotEmpty) {
      try {
        DocumentSnapshot userDoc = await FirebaseFirestore.instance
            .collection('users')
            .doc(userId)
            .get();
        if (userDoc.exists) {
          List<dynamic> leaveRequests = userDoc['leave_requests'] ?? [];
          if (mounted) {
            setState(() {
              // arrayUnion appends, so the stored order is oldest first.
              // Show the newest request at the top.
              _leaveRequests =
                  leaveRequests.cast<Map<String, dynamic>>().reversed.toList();
            });
          }
        }
      } catch (e) {
        // Handle error here
        debugPrint('Error fetching leave requests: $e');
        if (mounted) {
          setState(() {
            _leaveRequests = []; // Clear leave requests
          });
        }
      }
    }
  }

  // Saves the edited profile to Firestore and shows the new values
  Future<void> _saveUserData() async {
    String userId = FirebaseAuth.instance.currentUser?.uid ?? '';
    if (userId.isEmpty) return;
    final String phone = _updatedPhoneNumber.trim();
    final String department = _updatedDepartment.trim();
    try {
      await FirebaseFirestore.instance.collection('users').doc(userId).update({
        'Phone Number': phone,
        'Department': department,
      });
      if (!mounted) return;
      setState(() {
        userPhone = phone;
        userDept = department;
      });
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Profile updated.')));
    } catch (e) {
      debugPrint('Error updating profile: $e');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Could not update your profile. Please try again.')));
    }
  }
}
