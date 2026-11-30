# LeaveCare

A Flutter employee leave management app built on Firebase. Employees submit leave requests and see their leave history, and supervisors review pending requests and accept or reject them.

## Overview

LeaveCare replaces informal leave emails with a simple workflow. An employee fills in a leave request form (leave type, dates, time off and supervisor). The request is saved to the employee's record in Cloud Firestore, added to the supervisor's approval queue, and an email to the supervisor is drafted in the device's mail app. Supervisors see requests addressed to them in the Approvals tab, and their decision shows up as Approved or Declined in the employee's leave history.

## Screenshots

| Log in | Sign up | Request leave |
| --- | --- | --- |
| <img src="docs/screenshots/login.png" width="240" alt="Login screen"> | <img src="docs/screenshots/signup.png" width="240" alt="Signup screen"> | <img src="docs/screenshots/request.png" width="240" alt="Leave request form"> |

| Leave history | Approvals | Profile |
| --- | --- | --- |
| <img src="docs/screenshots/history.png" width="240" alt="Leave history"> | <img src="docs/screenshots/approvals.png" width="240" alt="Leave approvals"> | <img src="docs/screenshots/profile.png" width="240" alt="Profile"> |

The screenshots use sample data.

## Design

LeaveCare has its own look, built around the green of its logo and kept calm so leave feels easy to ask for.

| Role | Colour | Used for |
| --- | --- | --- |
| Evergreen | `#1E5B45` | Main buttons, headers, selected tab |
| Leaf | `#4DB455` | The logo and approved items |
| Mint | `#E3F2E6` | Selected chips, highlights, the login hero |
| Cream | `#FAF8F3` | Page background |
| Apricot | `#F2994A` | Pending requests and the approvals badge |
| Clay | `#C8553D` | Declined requests, errors and Log out |

- **Type**: Nunito for headings and buttons, Lato for body text (Google Fonts).
- **Shapes**: rounded cards with a fine border instead of heavy shadows, rounded inputs with icons, and pill-shaped status labels.
- **Status**: every request shows the same soft pill everywhere: apricot for Pending, green for Approved and clay for Declined.
- The colours and component styles live in `lib/widget/app_colors.dart` and `lib/widget/themes.dart` (Material 3), so a change there applies across every screen.

## Features

- **Authentication**: sign up and log in with email and password (Firebase Auth). Signup checks the email format, needs a password of at least 6 characters and a matching confirmation, and creates the user's Firestore document. Login and signup errors explain what went wrong (wrong password, no connection, email already in use and so on). The app opens on the login screen unless Firebase still has a signed-in user.
- **Home header**: a greeting with the user's first name, a line saying what the current tab is for, and an initials avatar that opens the profile.
- **Leave request form**:
  - A card at the top showing who is asking, with their department and phone
  - Leave type as chips: Vacation, Sick Leave, Personal Reasons or Other
  - From and To date pickers (the end date cannot be before the start date), with a summary such as "5 days · 22 – 26 Dec 2026"
  - Time off as chips: Multiple Days, Full Day, Half Day or Specific Hours
  - Supervisor name and email
  - Every field is validated before anything is sent or saved
- **Email draft**: **Send request** opens the device's mail app with an email to the supervisor that states the leave type, dates and time off (`url_launcher`, `mailto:`). A message confirms whether the request was saved and whether a mail app opened.
- **Leave history**: counters for pending, approved and declined requests, then a card per request, newest first, with the leave type, a readable date range, the time off and day count, the supervisor and a status pill.
- **Leave approval** (supervisors): a banner with how many requests need a decision, and a card per request with the employee's name, email, phone, leave type and dates. **Approve** and **Decline** remove the request from the queue and update its status in the employee's history. The Approvals tab shows a badge with the number waiting.
- **Profile**: the user's email, phone number and department, an **Edit profile** dialog to update them, and **Log out** with a confirmation.
- Friendly empty and error states, pull down on any tab to reload it, and a Material 3 bottom navigation bar (Request, History, Approvals, Profile).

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

Each entry in `leave_requests` holds `id`, `status` (`Pending`, `Accepted` or `Rejected`, shown in the app as Pending, Approved or Declined), `created_at`, `leave_type`, `start_date`, `end_date` (both `yyyy-MM-dd`), `time_off`, `supervisor_name` and `supervisor_email`. The matching entry in the supervisor's `leave_approvals` carries the same id as `request_id`, plus `user_id`, `user_email` and `user_phone`, so a decision can be written back to the right request.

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
│   ├── dates.dart             # Date formatting, readable ranges and day counts
│   ├── email.dart             # Leave request email to the supervisor
│   ├── fetch_user_data.dart   # Loads profile data from Firestore
│   ├── names.dart             # First name and initials from an email
│   ├── routes.dart            # Route names
│   └── validators.dart        # Form field validation
└── widget/
    ├── app_colors.dart        # The LeaveCare palette
    ├── themes.dart            # Material 3 theme built on the palette
    ├── auth_layout.dart       # Shared login and signup layout, loading button
    └── leave_ui.dart          # Cards, chips, status pills and empty states
test/                          # Unit tests for validators, dates, names, email and auth errors
assets/
├── fonts/                     # Font files
└── images/                    # Logos and SVG icons
docs/screenshots/              # Screenshots used in this README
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

The tests cover the parts of the app that run without Firebase: form validation, date formatting, date ranges and day counts, names and initials, the leave email and the login and signup error messages.

### Download

An APK is available on [Google Drive](https://drive.google.com/file/d/11SYL5xIsWbzNGruBm943bc7ZdHPxZ0L1/view?usp=drive_link).

## Author

**Riya Nachwani** - [github.com/riyanachwani](https://github.com/riyanachwani)
