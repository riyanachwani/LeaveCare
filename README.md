# LeaveCare

A Flutter employee leave management app built on Firebase. Employees submit leave requests and see their leave history, and supervisors review pending requests and accept or reject them.

## Overview

LeaveCare replaces informal leave emails with a simple workflow. An employee fills in a leave request form (leave type, dates, time off and supervisor). The request is saved to the employee's record in Cloud Firestore, added to the supervisor's approval queue, and an email to the supervisor is drafted in the device's mail app. Supervisors see requests addressed to them in the Approvals tab, and their decision shows up as Accepted or Rejected in the employee's leave history.

## Features

- **Authentication**: sign up and log in with email and password (Firebase Auth). Signup checks the email format, needs a password of at least 6 characters and a matching confirmation, and creates the user's Firestore document. Login and signup errors explain what went wrong (wrong password, no connection, email already in use and so on). The app opens on the login screen unless Firebase still has a signed-in user.
- **Leave request form**:
  - Leave type: Vacation, Sick Leave, Personal Reasons or Other
  - Start and end date pickers (the end date cannot be before the start date)
  - Time off: Multiple Days, Full Day, Half Day or Specific Hours
  - Supervisor name and email
  - Every field is validated before anything is sent or saved
- **Email draft**: **Send Email** opens the device's mail app with an email to the supervisor that states the leave type, dates and time off (`url_launcher`, `mailto:`). A message confirms whether the request was saved and whether a mail app opened.
- **Leave history**: lists the user's requests, newest first, with leave type, supervisor, dates, time off and a Pending, Accepted or Rejected status.
- **Leave approval** (supervisors): lists pending requests addressed to the logged-in supervisor, with the employee's email and phone. **Accept** and **Reject** remove the request from the queue and update its status in the employee's history.
- **Profile**: shows the user's email, phone number and department, with an **Edit Profile** dialog to update them, and **Logout** with a confirmation.
- Pull down on any tab to reload it, and a labelled bottom navigation bar (Request, History, Approvals, Profile).
- Custom SVG branding and the Lato font (Google Fonts).

## Tech stack

| Area | Details |
| --- | --- |
| Framework | Flutter, Dart SDK `>=3.3.0 <4.0.0` |
| Backend | Firebase Core, Firebase Auth, Cloud Firestore, Firebase Analytics |
| Other packages | `url_launcher`, `flutter_svg`, `google_fonts` |

## Firestore data model

| Collection | Document | Used for |
| --- | --- | --- |
| `users` | user UID | `Email`, `Phone Number`, `Department`, `leave_requests` (array) |
| `supervisor` | supervisor email, in lower case | `leave_approvals` (array of pending requests) |

Each entry in `leave_requests` holds `id`, `status` (`Pending`, `Accepted` or `Rejected`), `created_at`, `leave_type`, `start_date`, `end_date` (both `yyyy-MM-dd`), `time_off`, `supervisor_name` and `supervisor_email`. The matching entry in the supervisor's `leave_approvals` carries the same id as `request_id`, plus `user_id`, `user_email` and `user_phone`, so a decision can be written back to the right request.

Accepting or rejecting a request updates the employee's `users` document from the supervisor's account, so your Firestore security rules need to allow that write.

## Project structure

```
lib/
├── main.dart                  # Firebase init, first screen and routes
├── pages/
│   ├── signup.dart            # Registration
│   ├── login.dart             # Login
│   └── home_page.dart         # Leave request, history, approval and profile tabs
├── utils/
│   ├── auth_errors.dart       # Plain messages for Firebase Auth errors
│   ├── dates.dart             # yyyy-MM-dd date formatting
│   ├── email.dart             # Leave request email to the supervisor
│   ├── fetch_user_data.dart   # Loads profile data from Firestore
│   ├── routes.dart            # Route names
│   └── validators.dart        # Form field validation
└── widget/themes.dart         # App theme
test/                          # Unit tests for validators, dates, email and auth errors
assets/
├── fonts/                     # Font files
└── images/                    # Logos and SVG icons
```

## Getting started

### Prerequisites

- Flutter SDK (Dart 3.3 or newer)
- A Firebase project with **Email/Password authentication** and **Cloud Firestore** enabled

### Setup

1. Clone the repository:
   ```bash
   git clone https://github.com/riyanachwani/LeaveCare.git
   cd LeaveCare
   ```
2. Connect your own Firebase project: replace `android/app/google-services.json` and `ios/Runner/GoogleService-Info.plist`, and update the web `FirebaseOptions` in `lib/main.dart` if you run on the web.
3. Install dependencies and run:
   ```bash
   flutter pub get
   flutter run
   ```

### Running tests

```bash
flutter test
```

The tests cover the parts of the app that run without Firebase: form validation, date formatting, the leave email and the login and signup error messages.

### Download

An APK is available on [Google Drive](https://drive.google.com/file/d/11SYL5xIsWbzNGruBm943bc7ZdHPxZ0L1/view?usp=drive_link).

## Author

**Riya Nachwani** - [github.com/riyanachwani](https://github.com/riyanachwani)
