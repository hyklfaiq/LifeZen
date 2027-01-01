# LifeZen
<p align="center">
  <img src="assets/images/lifezen-icon.png" width="120" alt="LifeZen Icon">
</p>
<p align="center">
  <img src="https://img.shields.io/badge/Flutter-3.x-blue?logo=flutter" alt="Flutter">
  <img src="https://img.shields.io/badge/Dart-3.x-blue?logo=dart" alt="Dart">
  <img src="https://img.shields.io/badge/Android-API%2024%2B-green?logo=android" alt="Android">
  <img src="https://img.shields.io/github/v/release/hyklfaiq/LifeZen" alt="Latest Release">
</p>

<p align="center">
  <strong>A student-focused mobile application for managing daily activities, schedules, well-being, and finances.</strong>
</p>

<p align="center">
  <a href="https://github.com/hyklfaiq/LifeZen/releases">Download</a>
  ·
  <a href="https://github.com/hyklfaiq/LifeZen/issues">Issues</a>
  ·
  <a href="https://github.com/hyklfaiq/LifeZen/releases">Releases</a>
</p>

---

## Table of Contents

* [About](#about)
* [Features](#features)
* [Getting Started](#getting-started)
* [Installation](#installation)
* [Development Setup](#development-setup)
* [Building the APK](#building-the-apk)
* [Project Structure](#project-structure)
* [Technology](#technology)
* [Data Storage](#data-storage)
* [Notifications](#notifications)
* [i-Ma'luum Integration](#i-maluum-integration)
* [Schedule export](#schedule-export)
* [Feedback](#feedback)
* [Releases](#releases)
* [Current Version](#current-version)
* [License](#license)
* [Purpose](#purpose)
* [Author](#author)

---

## About

LifeZen is a Flutter mobile application designed to help students manage their daily activities, schedules, personal well-being, and finances in one place.

The application combines task planning, exams, timetable management, habits, sleep tracking, expense tracking, savings, reminders, and i-Ma'luum timetable and final exam import into a single mobile application.

---

# Features

### 📋 Task Planner

* Add tasks with a due date, a planned time, both, or neither.
* Break tasks into steps, set a priority, and add notes.
* Repeat tasks daily, on weekdays, weekly, or monthly.
* See overdue tasks until they are done.
* Swipe left to delete, with undo.

### 🎓 Exams

* Add exams with a date, venue, seat number, and notes.
* See a days-left countdown on the Home screen.
* Get a reminder before each exam.
* Import final exams from i-Ma'luum, with venue and seat number.

### 📅 Schedule

* Create and manage weekly recurring schedules.
* View schedules in a weekly timetable.
* Fit the whole week on screen, or switch to a detailed view with pinch zoom.
* Show overlapping classes side by side.
* Tell subjects apart by color.
* See a live current-time indicator.
* Add, edit, and delete scheduled activities.
* Add classes without fixed days or times.
* Receive notifications for upcoming scheduled activities.
* Export schedules as ICS, CSV, or PNG files.

### 🕌 i-Ma'luum Integration

- Import timetable information from i-Ma'luum.
- Import the final exam schedule from i-Ma'luum, with exact times from the examination slip. Import again to pick up changes.
- Go straight to your class timetable after signing in.
- Automatically read and parse timetable data during import.
- Handle different time formats, including three-digit times such as `830`.
- Retain subjects without recognized days or times.
- Support multiple lecturers for a single class.
- Preserve course details such as course code, course name, lecturer, venue, section, and semester.
- Display imported classes with shorter, cleaner titles.
- Manage imported schedules alongside manually created classes.
- Edit imported class details without losing changes.

> i-Ma'luum integration is available in the current version of LifeZen.

### 🌱 Habits

* Track habits on the days you choose.
* Mark any of the last seven days.
* Build streaks that skip your days off.

### 😴 Sleep

* Record sleep and wake times.
* Set a sleep goal between 5 and 10 hours.
* Compare the last seven days with your goal.

### 💰 Money

* Record and categorize expenses.
* Set a budget per month or per day.
* See how much is left to spend each day.
* Set spending limits per category.
* Save towards goals, with an optional photo.

### 🔔 Reminders

* Receive notifications for upcoming tasks.
* Receive reminders for scheduled activities.
* Configure reminder timing.

### 🌙 Themes

* Light, dark, or follow the system setting.

### 🗂️ Backup and Restore

* Save your data to a file and restore it on any device.
* Backup files are not encrypted and do not include savings goal photos.

### 💾 Local Storage

User data is stored locally on the device using Shared Preferences.

No account or online database is required for the core application.

---



# Getting Started

## Requirements

Before installing or developing LifeZen, make sure you have the following.

### For Android Users

* Android device
* Android 7.0 (API 24) or higher
* APK file from the GitHub Releases page

### For Development

* Flutter SDK
* Dart SDK
* Android Studio or another Flutter-compatible IDE
* Android device or emulator

---

# Installation

LifeZen is currently distributed as an Android APK.

## Install from GitHub Releases

1. Go to the [GitHub Releases](https://github.com/hyklfaiq/LifeZen/releases) page.
2. Download the latest `.apk` file.
3. Transfer or download the APK to your Android device.
4. Open the APK.
5. If Android asks for permission, allow installation from unknown sources for your browser or file manager.
6. Follow the installation instructions.
7. Launch LifeZen.

> Only download APK files from trusted LifeZen releases.

---

# Development Setup

If you want to build and run LifeZen from source, follow the steps below.

## Clone the Repository

```bash
git clone https://github.com/hyklfaiq/LifeZen.git
```

Open the project folder:

```bash
cd LifeZen
```

## Check Flutter Environment

Run:

```bash
flutter doctor
```

Make sure your Flutter environment is properly configured before continuing.

## Install Dependencies

```bash
flutter pub get
```

## Run the Application

Connect an Android device or start an Android emulator.

Then run:

```bash
flutter run
```

---

# Building the APK

To build a release APK:

```bash
flutter build apk --release
```

The generated APK can be found at:

```text
build/app/outputs/flutter-apk/app-release.apk
```

You can then install the APK on a compatible Android device.

---

# Project Structure

```text
LifeZen/
├── android/
├── ios/
├── lib/
│   ├── main.dart            # App shell and navigation
│   ├── app/                 # Theme and tabs
│   ├── state/               # AppController: all data and actions
│   ├── models/
│   ├── pages/               # One file per tab, with a folder for its parts
│   ├── widgets/             # Shared UI
│   ├── services/            # Reminders, backup, export, i-Ma'luum
│   ├── storage/             # Local persistence
│   ├── utils/
│   └── notification_service.dart
│
├── test/
├── pubspec.yaml
├── analysis_options.yaml
└── README.md
```

---

# Technology

LifeZen is built using:

* [Flutter](https://flutter.dev/)
* [Dart](https://dart.dev/)
* [Shared Preferences](https://pub.dev/packages/shared_preferences)
* [Flutter Local Notifications](https://pub.dev/packages/flutter_local_notifications)
* [Flutter Timezone](https://pub.dev/packages/flutter_timezone)
* [Image Picker](https://pub.dev/packages/image_picker)
* [WebView Flutter](https://pub.dev/packages/webview_flutter)
* [Share Plus](https://pub.dev/packages/share_plus)

---

# Data Storage

LifeZen uses local storage to save application data on the user's device.

Stored data includes:

* Tasks and exams
* Schedules
* Habits and sleep records
* Expenses
* Monthly budgets and category limits
* Savings goals
* Theme preferences
* Reminder settings

The core application does not require an online account or cloud database.

---

# Notifications

LifeZen uses local notifications to remind users about upcoming activities.

Notifications can be used for:

* Upcoming tasks
* Scheduled activities
* Exams

Reminder timing can be set on each task, class, and exam.

---

# i-Ma'luum Integration

The current version of LifeZen includes i-Ma'luum timetable and final exam integration.

Users can import timetable information and add it to their LifeZen schedule, reducing the need to manually create recurring academic schedules.

Imported schedules can be managed alongside regular LifeZen schedules.

Final exams can be imported from the Planner page. LifeZen reads the exact times from the examination slip on your device and saves only the exams. If the slip is unavailable, it uses the final exam page, which shows only AM or PM. The exact time can then be set by hand.

---

> **Disclaimer:** LifeZen is an independent student project and is **not affiliated with, endorsed by, sponsored by, or officially connected to the International Islamic University Malaysia (IIUM) or i-Ma'luum.** The i-Ma'luum integration is provided solely as a convenience for users and does not represent an official IIUM service.

# Schedule Export

LifeZen supports exporting schedule information for use outside the application.

Supported export formats include:

ICS for calendar applications and timetable imports.
CSV for spreadsheet and data processing applications.
PNG for sharing or saving a visual copy of the timetable.

Exported schedules contain the relevant timetable information available in LifeZen.

# Feedback

- Report bugs directly through the app.
- Suggest new features and improvements.
- Share feedback to help improve LifeZen.

Users can access the feedback form through the application settings.

# Releases

Stable versions of LifeZen are available through the [GitHub Releases](https://github.com/hyklfaiq/LifeZen/releases) page.

Each release may include:

* Android APK
* Release notes
* New features
* Bug fixes
* Improvements

For detailed information about changes in a specific version, see the release notes for that version.

---

# Current Version

**v3.1.0**

* Import final exams from i-Ma'luum, with exact times, venue, and seat number.
* New lotus app icon and notification icon.

---

# License

LifeZen is publicly available for portfolio and educational purposes.
All rights reserved. No permission is granted to copy, modify,
distribute, or use this software commercially without prior written
permission.

---

# Purpose

LifeZen was developed as a student-focused mobile application to provide a simple way to organize everyday activities in one place.

The application brings together:

* Daily tasks
* Exams
* Academic schedules
* Habits
* Sleep tracking
* Expenses
* Budgeting
* Savings
* Reminders

The goal is to provide students with a simple and practical tool for managing their daily routines and personal well-being.

---

# Author

**hyklfaiq**

GitHub: [@hyklfaiq](https://github.com/hyklfaiq)

---

<p align="center">
  Made with Flutter and Dart
</p>
