import 'package:flutter_test/flutter_test.dart';
import 'package:leavecare/utils/email.dart';

void main() {
  const details = LeaveEmailDetails(
    employeeEmail: 'employee@company.com',
    supervisorName: 'Anita Rao',
    supervisorEmail: 'anita@company.com',
    leaveType: 'Vacation',
    startDate: '2026-12-21',
    endDate: '2026-12-24',
    timeOff: 'Multiple Days',
  );

  test('the email goes to the supervisor', () {
    final uri = buildLeaveEmailUri(details);
    expect(uri.scheme, 'mailto');
    expect(uri.path, 'anita@company.com');
  });

  test('spaces are encoded as %20, not +', () {
    final uri = buildLeaveEmailUri(details);
    expect(uri.query, isNot(contains('+')));
    expect(uri.query, contains('Leave%20Request'));
  });

  test('the body is filled in with the request details', () {
    final body = composeLeaveEmailBody(details);
    expect(body, startsWith('Dear Anita Rao,'));
    expect(body, contains('leave from 2026-12-21 to 2026-12-24'));
    expect(body, contains('(multiple days)'));
    expect(body, contains('Leave type: Vacation'));
    expect(body.trim(), endsWith('employee@company.com'));
    expect(body, isNot(contains('[')));
  });

  test('a single-day request without a supervisor name reads naturally', () {
    const oneDay = LeaveEmailDetails(
      employeeEmail: 'employee@company.com',
      supervisorName: '',
      supervisorEmail: 'anita@company.com',
      leaveType: 'Sick Leave',
      startDate: '2026-12-21',
      endDate: '2026-12-21',
      timeOff: 'Half Day',
    );
    final body = composeLeaveEmailBody(oneDay);
    expect(body, startsWith('Hello,'));
    expect(body, contains('request leave on 2026-12-21 (half day)'));
    expect(body, contains('Leave type: Sick Leave'));
  });
}
