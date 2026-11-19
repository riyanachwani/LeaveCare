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
    return Container(
      padding: const EdgeInsets.all(15),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(vertical: 15, horizontal: 5),
            child: const Text(
              'Leave Approval',
              style: TextStyle(
                color: Color(0xFF69BF6F),
                fontSize: 30,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          const SizedBox(height: 15),
          FutureBuilder<List<Map<String, dynamic>>>(
            future: _approvalsFuture,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Padding(
                  padding: EdgeInsets.symmetric(vertical: 40),
                  child: Center(child: CircularProgressIndicator()),
                );
              } else if (snapshot.hasError) {
                return const Center(
                    child: Text('Could not load leave approvals. '
                        'Pull down to try again.'));
              } else if (!snapshot.hasData || snapshot.data!.isEmpty) {
                return const Center(child: Text('No leave approvals found.'));
              } else {
                List<Map<String, dynamic>> leaveApprovals = snapshot.data!;
                return ListView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: leaveApprovals.length,
                  itemBuilder: (context, index) {
                    final approval = leaveApprovals[index];
                    return _buildLeaveApprovalCard(context, approval);
                  },
                );
              }
            },
          ),
        ],
      ),
    );
  }

  Widget _buildLeaveApprovalCard(
      BuildContext context, Map<String, dynamic> approval) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Card(
        margin: const EdgeInsets.symmetric(horizontal: 5),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(15),
        ),
        child: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [Color(0xFF69BF6F), Color(0xFF69BF6F)],
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.all(20.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 20),
                Text(
                  'Leave Type: ${approval['leave_type'] ?? ''}',
                  style: const TextStyle(
                    fontSize: 18,
                    color: Colors.black,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  'Start Date: ${approval['start_date'] ?? ''}',
                  style: const TextStyle(
                    fontSize: 18,
                    color: Colors.black,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  'End Date: ${approval['end_date'] ?? ''}',
                  style: const TextStyle(
                    fontSize: 18,
                    color: Colors.black,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  'Time Off: ${approval['time_off'] ?? ''}',
                  style: const TextStyle(
                    fontSize: 18,
                    color: Colors.black,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  'From: ${approval['user_email'] ?? ''}',
                  style: const TextStyle(
                    fontSize: 18,
                    color: Colors.black,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  'Phone: ${approval['user_phone'] ?? ''}',
                  style: const TextStyle(
                    fontSize: 18,
                    color: Colors.black,
                  ),
                ),
                const SizedBox(height: 20),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    Expanded(
                      child: Material(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(8),
                        child: InkWell(
                          onTap: () {
                            _handleLeaveDecision(context, 'accepted', approval);
                          },
                          child: Container(
                            height: 50,
                            alignment: Alignment.center,
                            child: const Text(
                              "Accept",
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 18,
                                color: Color(0xFF69BF6F),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Material(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(8),
                        child: InkWell(
                          onTap: () {
                            _handleLeaveDecision(context, 'rejected', approval);
                          },
                          child: Container(
                            height: 50,
                            alignment: Alignment.center,
                            child: const Text(
                              "Reject",
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 18,
                                color: Color(0xFF69BF6F),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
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
    return Container(
      padding: const EdgeInsets.all(15),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(vertical: 15, horizontal: 5),
            child: const Text(
              'Leave History',
              style: TextStyle(
                color: Color(0xFF69BF6F),
                fontSize: 30,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          const SizedBox(height: 15),
          if (_leaveRequests.isNotEmpty)
            ListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: _leaveRequests.length,
              itemBuilder: (context, index) {
                final request = _leaveRequests[index];
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 5),
                  child: Card(
                    margin: const EdgeInsets.symmetric(horizontal: 5),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(15),
                    ),
                    child: Container(
                      decoration: const BoxDecoration(
                        gradient: LinearGradient(
                          colors: [Color(0xFF69BF6F), Colors.white],
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                        ),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(20.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const SizedBox(height: 20),
                            Text(
                              'Leave Type: ${request['leave_type'] ?? ''}',
                              style: const TextStyle(
                                fontSize: 18,
                                color: Colors.black,
                              ),
                            ),
                            const SizedBox(height: 10),
                            Text(
                              'Supervisor: ${request['supervisor_name'] ?? ''}',
                              style: const TextStyle(
                                fontSize: 18,
                                color: Colors.black,
                              ),
                            ),
                            const SizedBox(height: 10),
                            Text(
                              'Start Date: ${request['start_date'] ?? ''}',
                              style: const TextStyle(
                                fontSize: 18,
                                color: Colors.black,
                              ),
                            ),
                            const SizedBox(height: 10),
                            Text(
                              'End Date: ${request['end_date'] ?? ''}',
                              style: const TextStyle(
                                fontSize: 18,
                                color: Colors.black,
                              ),
                            ),
                            const SizedBox(height: 10),
                            Text(
                              'Time Off: ${request['time_off'] ?? ''}',
                              style: const TextStyle(
                                fontSize: 18,
                                color: Colors.black,
                              ),
                            ),
                            const SizedBox(height: 12),
                            _buildStatusChip(
                                request['status'] as String? ?? 'Pending'),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              },
            )
          else
            const Center(
              child: Text(
                'No leave requests found.',
                style: TextStyle(fontSize: 18, color: Colors.black),
              ),
            ),
        ],
      ),
    );
  }

  /// A small coloured label showing whether a request is pending,
  /// accepted or rejected.
  Widget _buildStatusChip(String status) {
    if (status.isEmpty) status = 'Pending';
    final Color color;
    switch (status.toLowerCase()) {
      case 'accepted':
        color = Colors.green.shade700;
        break;
      case 'rejected':
        color = Colors.red.shade700;
        break;
      default:
        color = Colors.orange.shade800;
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        status[0].toUpperCase() + status.substring(1),
        style: const TextStyle(
          color: Colors.white,
          fontSize: 14,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Widget _buildLeaveRequestForm(BuildContext context) {
    return Card(
      elevation: 5,
      margin: const EdgeInsets.all(15),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(15),
      ),
      child: Container(
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFF69BF6F), Colors.white],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
          borderRadius: BorderRadius.circular(15),
        ),
        child: Padding(
          padding: const EdgeInsets.all(20.0),
          child: Form(
            key: _leaveFormKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Leave Request Form',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 30,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 15),
                Text(
                  'Email: $userEmail',
                  style: const TextStyle(
                    fontSize: 18,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 15),
                Text(
                  'Phone: $userPhone',
                  style: const TextStyle(
                    fontSize: 18,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 15),
                Text(
                  'Department: $userDept',
                  style: const TextStyle(
                    fontSize: 18,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 15),
                DropdownButtonFormField<String>(
                  decoration: const InputDecoration(
                    labelText: 'Leave Type',
                    labelStyle: TextStyle(
                      color: Color(0xFF1f3921),
                      fontSize: 18,
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderSide: BorderSide(color: Color(0xFF1f3921)),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderSide: BorderSide(color: Color(0xFF1f3921)),
                    ),
                  ),
                  items: ['Vacation', 'Sick Leave', 'Personal Reasons', 'Other']
                      .map((String value) {
                    return DropdownMenuItem<String>(
                      value: value,
                      child: Text(
                        value,
                        style:
                            const TextStyle(color: Colors.black, fontSize: 18),
                      ),
                    );
                  }).toList(),
                  onChanged: (String? value) {
                    _leaveType = value ?? '';
                  },
                  validator: (value) =>
                      Validators.required(value, 'Leave type'),
                ),
                const SizedBox(height: 15),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _startDateController,
                        readOnly: true,
                        onTap: () {
                          _selectDate(context, isStart: true);
                        },
                        validator: (value) =>
                            Validators.required(value, 'Start date'),
                        decoration: const InputDecoration(
                          labelText: 'Start Date',
                          labelStyle: TextStyle(color: Color(0xFF1f3921)),
                          focusedBorder: OutlineInputBorder(
                            borderSide: BorderSide(color: Color(0xFF1f3921)),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderSide: BorderSide(color: Color(0xFF1f3921)),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 20),
                    Expanded(
                      child: TextFormField(
                        controller: _endDateController,
                        readOnly: true,
                        onTap: () {
                          _selectDate(context, isStart: false);
                        },
                        validator: (value) =>
                            Validators.required(value, 'End date') ??
                            Validators.dateRange(_startDate, _endDate),
                        decoration: const InputDecoration(
                          labelText: 'End Date',
                          labelStyle: TextStyle(color: Color(0xFF1f3921)),
                          focusedBorder: OutlineInputBorder(
                            borderSide: BorderSide(color: Color(0xFF1f3921)),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderSide: BorderSide(color: Color(0xFF1f3921)),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 15),
                DropdownButtonFormField<String>(
                  decoration: const InputDecoration(
                    labelText: 'Time Off',
                    labelStyle: TextStyle(color: Color(0xFF1f3921)),
                    focusedBorder: OutlineInputBorder(
                      borderSide: BorderSide(color: Color(0xFF1f3921)),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderSide: BorderSide(color: Color(0xFF1f3921)),
                    ),
                  ),
                  items: [
                    'Multiple Days',
                    'Full Day',
                    'Half Day',
                    'Specific Hours'
                  ].map((String value) {
                    return DropdownMenuItem<String>(
                      value: value,
                      child: Text(
                        value,
                        style:
                            const TextStyle(color: Colors.black, fontSize: 18),
                      ),
                    );
                  }).toList(),
                  onChanged: (String? value) {
                    _timeOff = value ?? '';
                  },
                  validator: (value) => Validators.required(value, 'Time off'),
                ),
                const SizedBox(height: 15),
                TextFormField(
                  decoration: const InputDecoration(
                    labelText: 'Supervisor Name',
                    labelStyle: TextStyle(color: Color(0xFF1f3921)),
                    focusedBorder: OutlineInputBorder(
                      borderSide: BorderSide(color: Color(0xFF1f3921)),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderSide: BorderSide(color: Color(0xFF1f3921)),
                    ),
                  ),
                  onChanged: (value) {
                    _supervisorName = value;
                  },
                  validator: (value) =>
                      Validators.required(value, 'Supervisor name'),
                ),
                const SizedBox(height: 15),
                TextFormField(
                  decoration: const InputDecoration(
                    labelText: 'Supervisor Email',
                    labelStyle: TextStyle(color: Color(0xFF1f3921)),
                    focusedBorder: OutlineInputBorder(
                      borderSide: BorderSide(color: Color(0xFF1f3921)),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderSide: BorderSide(color: Color(0xFF1f3921)),
                    ),
                  ),
                  keyboardType: TextInputType.emailAddress,
                  onChanged: (value) {
                    _supervisorEmail = value;
                  },
                  validator: (value) =>
                      Validators.email(value, fieldName: 'Supervisor email'),
                ),
                const SizedBox(height: 15),
                Material(
                  color: const Color(0xFF69BF6F),
                  borderRadius: BorderRadius.circular(8),
                  child: InkWell(
                    onTap: _isSubmitting ? null : _submitLeaveRequest,
                    child: Container(
                      height: 50,
                      alignment: Alignment.center,
                      child: _isSubmitting
                          ? const SizedBox(
                              height: 24,
                              width: 24,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.5,
                                color: Colors.white,
                              ),
                            )
                          : const Text(
                              "Send Email",
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 18,
                                color: Colors.white,
                              ),
                            ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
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
    return Center(
      child: Container(
        child: Card(
          color: const Color(0xFF69BF6F),
          elevation: 5,
          margin: const EdgeInsets.all(20),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 20),
                Text(
                  'Email: $userEmail',
                  style: const TextStyle(fontSize: 18, color: Colors.white),
                ),
                const SizedBox(height: 20),
                Text(
                  'Phone Number: ${_displayValue(userPhone)}',
                  style: const TextStyle(fontSize: 18, color: Colors.white),
                ),
                const SizedBox(height: 10),
                Text(
                  'Department: ${_displayValue(userDept)}',
                  style: const TextStyle(fontSize: 18, color: Colors.white),
                ),
                const SizedBox(height: 20),
                // Edit covers both phone and department, so it sits below
                // them instead of squeezing the phone number's row.
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: () => _showEditDialog(context),
                    icon: const Icon(Icons.edit),
                    label: const Text('Edit Profile'),
                  ),
                ),
                const SizedBox(height: 20),
                Row(
                  children: [
                    Expanded(
                      child: Material(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(8),
                        child: InkWell(
                          onTap: _confirmLogout,
                          child: Container(
                            height: 50,
                            alignment: Alignment.center,
                            child: const Text(
                              "Logout",
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 18,
                                color: Color(0xFF69BF6F),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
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
        title: const Text(
          'Edit Profile',
          style: TextStyle(fontSize: 20), // Increase font size
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextFormField(
              initialValue: _updatedPhoneNumber,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(
                labelText: 'Phone Number',
                labelStyle: TextStyle(fontSize: 18), // Increase font size
              ),
              style: const TextStyle(fontSize: 18), // Increase font size
              onChanged: (value) {
                _updatedPhoneNumber = value;
              },
            ),
            TextFormField(
              initialValue: _updatedDepartment,
              decoration: const InputDecoration(
                labelText: 'Department',
                labelStyle: TextStyle(fontSize: 18), // Increase font size
              ),
              style: const TextStyle(fontSize: 18), // Increase font size
              onChanged: (value) {
                // Update the department when the user types
                _updatedDepartment = value;
              },
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              // Save updated values to Firestore
              Navigator.pop(context);
              _saveUserData();
            },
            child: const Text(
              'Save',
              style: TextStyle(fontSize: 18), // Increase font size
            ),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
            },
            child: const Text(
              'Cancel',
              style: TextStyle(fontSize: 18), // Increase font size
            ),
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
