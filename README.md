# LifeFlow – Personal Lifestyle and Entertainment Planner

LifeFlow is an Android mobile application developed using Flutter and Dart. It helps users organise daily activities, manage habits, plan entertainment, track expenses, set personal goals and view scheduled events in a calendar.

The application provides a simple and user-friendly way to manage everyday lifestyle activities in one place.

## Features

### 1. Dashboard
- View a summary of lifestyle activities.
- Check upcoming activities.
- View upcoming entertainment plans.
- Access important application features.

### 2. Daily Planner
- Add, view, edit and delete daily activities.
- Set activity dates and times.
- Track pending and completed activities.
- View activities using a weekly and monthly calendar.

### 3. Habit Tracker
- Create and manage daily habits.
- Track daily habit completion.
- View daily and weekly progress.
- Keep separate completion records for each date.

### 4. Entertainment Planner
- Organise movies, gaming and hobbies.
- Add and manage entertainment plans.
- View upcoming and completed plans.

### 5. Lifestyle Expense Tracker
- Record daily expenses.
- Manage expense categories.
- View weekly spending summaries.
- Display spending by category.

### 6. Personal Goals
- Create and manage personal goals.
- Set target values and deadlines.
- Update current progress.
- Track goal completion.

### 7. Calendar
- View scheduled activities and entertainment plans.
- Navigate between months and dates.
- View activities for selected dates.
- Display indicators for scheduled events.

## Technology Stack

| Technology | Purpose |
|---|---|
| Flutter | Mobile application development |
| Dart | Application programming language |
| Provider | State management |
| MVVM | Application architecture |
| SQLite (sqflite) | Local offline database |
| Firebase Cloud Firestore | Cloud database |
| Firestore REST API | Cloud data communication |
| HTTP | API requests and responses |
| Firebase Anonymous Authentication | Automatic user authentication |
| connectivity_plus | Network connectivity monitoring |
| Flutter widgets | Calendar interface |
| fl_chart | Data visualisation |

## Application Architecture

LifeFlow follows the Model-View-ViewModel (MVVM) architecture.

The project separates application responsibilities into the following components:

- **Models:** Store application data and handle JSON conversion.
- **Views:** Display the user interface and receive user input.
- **ViewModels:** Manage application state and screen logic using Provider and ChangeNotifier.
- **Repositories:** Provide read, save and delete methods for local records.
- **Services:** Manage Firebase authentication, Firestore API requests, connectivity and synchronisation.
- **Database:** Manage SQLite tables and pending synchronisation operations.
- **Widgets:** Provide reusable interface components.

## Offline Functionality and Synchronisation

LifeFlow uses Firebase Cloud Firestore as its backend database. SQLite stores a local copy and keeps changes made offline.

- **Online:** The app saves the change and its queue entry in SQLite and updates the screens. It then sends the queued changes to Firestore in the background.
- **Offline:** The app saves the change and its queue entry together. Activities, habits and dated habit completions, entertainment plans, expenses and goals are available locally.
- **Synchronisation:** The app sends queued changes in order and removes confirmed entries. A temporary failure stays queued for retry. A rejected entry stays on the device without blocking later changes. The sync panel reports rejected changes and lets users retry them. After sending the active queue, the app fetches cloud records and refreshes the SQLite copy.

## Project Setup

### Requirements

- Flutter SDK 3.50.2
- Dart SDK 3.14.2
- Android SDK
- Visual Studio Code or Android Studio
- Android emulator or physical Android device

### Flutter SDK Location

The project uses the existing Flutter SDK:

`D:\Mobile Application Course Work-2\.lifeflow-tools\flutter`

### Run the Application

Open the existing LifeFlow project folder:

```powershell
cd "D:\Mobile Application Course Work-2\LifeFlow"
```

Get the required packages:

```powershell
flutter pub get
```

Run the application:

```powershell
flutter run
```

If Flutter is not recognised in the terminal, use the existing SDK directly:

```powershell
& "..\.lifeflow-tools\flutter\bin\flutter.bat" pub get
```

```powershell
& "..\.lifeflow-tools\flutter\bin\flutter.bat" run
```

## Firebase Configuration

LifeFlow uses Firebase Anonymous Authentication and Cloud Firestore through the Firestore REST API.

Before running the application, ensure that:

1. A Firebase project is available.
2. An Android application is registered with the correct application ID.
3. `android/app/google-services.json` contains the matching Android Firebase configuration.
4. `lib/firebase_options.dart` contains the matching Flutter Firebase configuration.
5. Anonymous Authentication is enabled in Firebase Authentication.
6. A Cloud Firestore database is created.
7. Firestore security rules allow authenticated users to access only their own records.

The application uses the authenticated user's Firebase ID token as a Bearer token for Firestore REST API requests.

The `firestore.rules` file contains the security rules used by the application.

## Testing and Code Analysis

Run the following commands from the project root.

Run Flutter tests:

```powershell
flutter test
```

Check code quality:

```powershell
flutter analyze
```

Build the Android debug APK:

```powershell
flutter build apk --debug
```

Build the Android release APK:

```powershell
flutter build apk --release
```

The generated APK files are available in:

`build/app/outputs/flutter-apk/`

## Project Structure

```text
LifeFlow/
│
├── android/
├── assets/
│   └── fonts/
│
├── lib/
│   ├── database/
│   ├── models/
│   ├── repositories/
│   ├── services/
│   ├── utils/
│   ├── viewmodels/
│   ├── views/
│   ├── widgets/
│   ├── firebase_options.dart
│   └── main.dart
│
├── test/
├── integration_test/
├── firebase.json
├── firestore.rules
├── pubspec.yaml
├── pubspec.lock
└── README.md
```

## Design Reference

The application interface follows the existing Figma design.

- Figma Design: https://www.figma.com/design/6didMjzyC0weVE8j4KUM6R/LifeFlowMobileApplication?node-id=2-4
- Figma Prototype: https://www.figma.com/proto/6didMjzyC0weVE8j4KUM6R/LifeFlowMobileApplication?node-id=2-3825

## Project Information

**Project Name:** LifeFlow – Personal Lifestyle and Entertainment Planner

**Domain:** Domain 4 – Entertainment and Lifestyle

**Platform:** Android

**Development Framework:** Flutter

**Programming Language:** Dart

**Architecture:** MVVM

**State Management:** Provider

**Database:** SQLite and Firebase Cloud Firestore

**Purpose:** To provide a single mobile application for managing daily activities, habits, entertainment, expenses and personal goals.