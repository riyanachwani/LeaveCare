# LeaveCare

A Flutter employee leave management app built on Firebase. Employees submit leave requests and see their leave history, and supervisors review pending requests and accept or reject them.

## Overview

LeaveCare replaces informal leave emails with a simple workflow. An employee fills in a leave request form (leave type, dates, time off and supervisor). The request is saved to the employee's record in Cloud Firestore and an email to the supervisor is drafted in the device's mail app. Supervisors see requests addressed to them in a Leave Approval tab.

## Features

- **Authentication**: sign up and log in with email and password (Firebase Auth). A user document is created in Firestore on sign-up.
- **Leave request form**:
  - Leave type: Vacation, Sick Leave, Personal Reasons or Other
  - Start and end date pickers
  - Time off: Multiple Days, Full Day, Half Day or Specific Hours
  - Supervisor name and email
- **Email draft**: **Send Email** opens the device's mail app with a pre-filled leave request template (`url_launcher`, `mailto:`), and saves the request to Firestore.
- **Leave history**: lists the user's past requests (type, supervisor, dates, time off).
- **Leave approval** (supervisors): lists pending requests addressed to the logged-in supervisor, with the employee's email and phone, and **Accept** / **Reject** actions.
- **Profile**: shows the user's email, phone number and department, with an **Edit** dialog to update them, and **Logout**.
- Custom bottom navigation, SVG branding and the Lato font (Google Fonts).

## Tech stack

| Area | Details |
| --- | --- |
| Framework | Flutter, Dart SDK `>=3.3.0 <4.0.0` |
| Backend | Firebase Core, Firebase Auth, Cloud Firestore, Firebase Analytics |
| Other packages | `url_launcher`, `shared_preferences`, `flutter_svg`, `google_fonts` |

## Firestore data model

| Collection | Document | Used for |
| --- | --- | --- |
| `users` | user UID | `Email`, `Phone Number`, `Department`, `leave_requests` (array) |
| `supervisor` | supervisor email | `leave_approvals` (array of pending requests) |

## Project structure

```
lib/
├── main.dart              # Firebase init and routes
├── pages/
│   ├── signup.dart        # Registration
│   ├── login.dart         # Login
│   └── home_page.dart     # Leave request, history, approval and profile tabs
├── utils/
│   ├── email.dart         # mailto leave request template
│   ├── fetchData.dart     # Loads profile data from Firestore
│   └── routes.dart        # Route names
└── widget/themes.dart     # App theme
assets/
├── fonts/                 # Font files
└── images/                # Logos and SVG icons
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
3. Set the recipient address for leave request emails in `lib/utils/email.dart`.
4. Install dependencies and run:
   ```bash
   flutter pub get
   flutter run
   ```

### Download

An APK is available on [Google Drive](https://drive.google.com/file/d/11SYL5xIsWbzNGruBm943bc7ZdHPxZ0L1/view?usp=drive_link).

## Author

**Riya Nachwani** - [github.com/riyanachwani](https://github.com/riyanachwani)
