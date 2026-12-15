# Pulse — Blood Donation Connect

Pulse is a Flutter prototype that helps people seeking blood connect with
available local donors. It provides separate recipient and donor experiences:
recipients can search profiles and track requests, while donors can manage
availability and respond to requests.

## Features

- Create donor or recipient profiles with contact details, location, blood
  group, and a password.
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

## Getting started

### Requirements

- Flutter 3.29 or later
- Dart 3.7 or later

### Run the app

From the project root, fetch dependencies and start the app on a connected
device, emulator, or configured desktop target:

```sh
flutter pub get
flutter run
```

## Using Pulse

1. Create a donor or recipient profile. Pulse displays a unique account ID
   after creation; save it with your password to log in later.
2. Recipients can find donors, filter by blood group, search by name or area,
   and send a request. Requests are listed under **My requests**.
3. Donors can change their availability and respond to incoming requests.
   Accepting a request reveals contact details to the two profiles involved.
4. Update your name, phone number, location, or blood group in **Profile**.
   The Profile tab also lets you copy your account ID or log out.
5. Use the **Home** tab for a simulation overview of your portal, nearby
   activity, and a local-area demo map. The map uses illustrative markers only
   and does not access live location or map services.

Profiles created before password login was introduced can set a password on
their first login.

## Data, privacy, and safety

Pulse is a local-first prototype. Profiles and requests are stored on the
current device using `shared_preferences`; they are not synchronized between
devices or backed by a server. Creating a profile on one device does not make
it available to users on other devices.

Passwords are salted and hashed locally, but this prototype does not provide
production-grade authentication or access control. Do not use it to store
sensitive information. A production service would need a secure backend,
verified accounts, appropriate access controls, and protected data storage.

Pulse is not an emergency service. Blood type, donor eligibility, and donation
arrangements must be confirmed by a qualified medical professional.

## Contributors

- Haider Naeem (67066)
- Faizullah
