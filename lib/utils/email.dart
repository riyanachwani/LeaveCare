import 'package:flutter/foundation.dart';
import 'package:url_launcher/url_launcher.dart';

/// The details of a leave request that go into the email to the supervisor.
class LeaveEmailDetails {
  const LeaveEmailDetails({
    required this.employeeEmail,
    required this.supervisorName,
    required this.supervisorEmail,
    required this.leaveType,
    required this.startDate,
    required this.endDate,
    required this.timeOff,
  });

  final String employeeEmail;
  final String supervisorName;
  final String supervisorEmail;
  final String leaveType;
  final String startDate;
  final String endDate;
  final String timeOff;
}

/// Builds the mailto link for a leave request addressed to the supervisor.
///
/// The query is encoded by hand because [Uri.queryParameters] turns spaces
/// into `+`, which most mail apps show literally in the subject and body.
Uri buildLeaveEmailUri(LeaveEmailDetails details) {
  final params = {
    'subject': 'Leave Request: ${details.leaveType} '
        '(${details.startDate} to ${details.endDate})',
    'body': composeLeaveEmailBody(details),
  };
  final query = params.entries
      .map((e) =>
          '${Uri.encodeComponent(e.key)}=${Uri.encodeComponent(e.value)}')
      .join('&');
  return Uri(scheme: 'mailto', path: details.supervisorEmail, query: query);
}

/// Writes the leave request email with the details the employee entered.
String composeLeaveEmailBody(LeaveEmailDetails details) {
  final greeting = details.supervisorName.trim().isEmpty
      ? 'Hello,'
      : 'Dear ${details.supervisorName.trim()},';
  final dates = details.startDate == details.endDate
      ? 'on ${details.startDate}'
      : 'from ${details.startDate} to ${details.endDate}';
  return '''
$greeting

I would like to request leave $dates (${details.timeOff.toLowerCase()}).
Leave type: ${details.leaveType}

Please let me know if you need any more information. Thank you for your consideration.

Sincerely,
${details.employeeEmail}
''';
}

/// Opens the device's mail app with the leave request filled in.
/// Returns false when no mail app could be opened.
Future<bool> sendLeaveRequestEmail(LeaveEmailDetails details) async {
  final Uri emailLaunchUri = buildLeaveEmailUri(details);
  if (await canLaunchUrl(emailLaunchUri)) {
    return launchUrl(emailLaunchUri);
  }
  debugPrint(
      "Could not launch email app. Please check your email configuration.");
  return false;
}
