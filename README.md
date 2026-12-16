# Pulse — Blood Donation Connect

Pulse is a Flutter prototype that helps people seeking blood connect with
available local donors. It provides separate recipient and donor experiences:
recipients can search profiles and track requests, while donors can manage
availability and respond to requests.

## Features

- Create donor or recipient profiles with email, contact details, location,
  blood group, and a password.
- Search available donors by blood group, name, or area. Donors whose area
  matches the recipient's area are listed first.
- Send a request with a hospital or clinic, location, and optional note.
- Prevent sending another request to a donor while an existing request is
  pending or accepted.
- Track request status, cancel pending requests, and see pending-request counts
  in navigation.
- Manage donor availability and accept, decline, or complete incoming requests.
- Share contact details between the two profiles after a request is accepted.
- Edit profile details, copy the account ID, and log out from the Profile tab.
- Choose a light or dark appearance, or follow the device theme; the choice is
  saved on the device and transitions smoothly.
- Verify email addresses through Firebase Authentication before accessing an
  account. Existing on-device accounts are linked to Firebase the first time
  the owner logs in with their account ID, email, and password.

## Getting started

### Requirements

- Flutter 3.29 or later
- Dart 3.7 or later

### Run the app

This repository contains the Flutter app source but not an Android platform
project. From the project root, create the Android scaffold and connect it to
the existing **Blood-connect** Firebase project:

```sh
flutter create --platforms=android .
dart pub global activate flutterfire_cli
flutterfire configure --project=<firebase-project-id> --platforms=android
```

Use the Firebase project ID for **Blood-connect** in place of
`<firebase-project-id>`. In the Firebase console, enable **Authentication →
Sign-in method → Email/Password**. FlutterFire configuration registers the
Android app and adds the platform configuration needed by Firebase Auth.

Then fetch dependencies and run the app on an Android device or emulator:

```sh
flutter pub get
flutter run -d android
```

## Using Pulse

1. Create a donor or recipient profile with an email address. Verify the
   address from the link Firebase sends; save the displayed account ID, email,
   and password to log in later.
2. Recipients can find donors, filter by blood group, search by name or area,
   and send a request. Requests are listed under **My requests**.
3. Donors can change their availability and respond to incoming requests.
   Accepting a request reveals contact details to the two profiles involved.
4. Update your name, phone number, location, or blood group in **Profile**.
   The Profile tab also lets you copy your account ID or log out.
5. Use the **Home** tab for a simulation overview of your portal, nearby
   activity, and a local-area demo map. The map uses illustrative markers only
   and does not access live location or map services.

Existing device-local profiles are migrated to Firebase on first login by
entering their account ID, email address, and current password. Email
verification is required before the account can be used.

## Data, privacy, and safety

Pulse is a local-first prototype. Profiles and requests are stored on the
current device using `shared_preferences`; they are not synchronized between
devices or backed by a server. Creating a profile on one device does not make
it available to users on other devices.

Firebase Authentication manages new account credentials and email verification.
During first-time migration, existing local password hashes are checked when
present and then removed. Profiles and requests remain on the device and are
not synced through Firebase. This prototype does not provide production-grade
access control or protected profile storage; do not use it to store sensitive
information.

Pulse is not an emergency service. Blood type, donor eligibility, and donation
arrangements must be confirmed by a qualified medical professional.

## Contributors

- Haider Naeem (67066)
- Faizullah (64841)
