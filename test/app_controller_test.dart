import 'dart:convert';

import 'package:blood_donation_connect/data/email_auth_service.dart';
import 'package:blood_donation_connect/data/local_store.dart';
import 'package:blood_donation_connect/models/app_models.dart';
import 'package:blood_donation_connect/state/app_controller.dart';
import 'package:crypto/crypto.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

class _MemoryStore extends LocalStore {
  _MemoryStore({
    List<AppUser> users = const [],
    List<DonationRequest> requests = const [],
    String? currentUserId,
  })  : users = users,
        requests = requests,
        currentUserId = currentUserId;

  List<AppUser> users;
  List<DonationRequest> requests;
  String? currentUserId;
  String? themeMode;
  bool themeSaveSucceeds = true;

  @override
  Future<List<AppUser>> loadUsers() async => users;

  @override
  Future<List<DonationRequest>> loadRequests() async => requests;

  @override
  Future<String?> loadCurrentUserId() async => currentUserId;

  @override
  Future<String?> loadThemeMode() async => themeMode;

  @override
  Future<bool> saveThemeMode(String themeMode) async {
    if (!themeSaveSucceeds) return false;
    this.themeMode = themeMode;
    return true;
  }

  @override
  Future<void> saveUsers(List<AppUser> users) async {
    this.users = users;
  }

  @override
  Future<void> saveRequests(List<DonationRequest> requests) async {
    this.requests = requests;
  }

  @override
  Future<void> saveCurrentUserId(String? id) async {
    currentUserId = id;
  }
}

class _MemoryAuth implements EmailAuthService {
  _MemoryAuth({String? signedInUserId}) {
    if (signedInUserId != null) {
      _currentUser = AuthenticatedIdentity(
        uid: 'uid-$signedInUserId',
        email: '$signedInUserId@example.com',
        isEmailVerified: true,
      );
    }
  }

  final Map<String, AuthenticatedIdentity> _accounts = {};
  final Map<String, String> _passwords = {};
  AuthenticatedIdentity? _currentUser;
  int _nextId = 0;

  @override
  AuthenticatedIdentity? get currentUser => _currentUser;

  @override
  Future<AuthenticatedIdentity> createAccount({
    required String email,
    required String password,
  }) async {
    final normalizedEmail = email.toLowerCase();
    if (_accounts.containsKey(normalizedEmail)) {
      throw const EmailAuthException('email-already-in-use');
    }
    final identity = AuthenticatedIdentity(
      uid: 'firebase-${_nextId++}',
      email: normalizedEmail,
      isEmailVerified: false,
    );
    _accounts[normalizedEmail] = identity;
    _passwords[normalizedEmail] = password;
    _currentUser = identity;
    return identity;
  }

  @override
  Future<AuthenticatedIdentity> signIn({
    required String email,
    required String password,
  }) async {
    final normalizedEmail = email.toLowerCase();
    if (_passwords[normalizedEmail] != password) {
      throw const EmailAuthException('invalid-credential');
    }
    _currentUser = _accounts[normalizedEmail];
    return _currentUser!;
  }

  @override
  Future<AuthenticatedIdentity?> reloadCurrentUser() async => _currentUser;

  @override
  Future<void> sendVerificationEmail() async {}

  @override
  Future<void> signOut() async {
    _currentUser = null;
  }

  void verifyCurrentEmail() {
    final currentUser = _currentUser!;
    final verifiedUser = AuthenticatedIdentity(
      uid: currentUser.uid,
      email: currentUser.email,
      isEmailVerified: true,
    );
    _accounts[currentUser.email] = verifiedUser;
    _currentUser = verifiedUser;
  }
}

AppUser _user(String id, AccountRole role) => AppUser(
      id: id,
      name: id,
      phone: '1234567890',
      location: 'City',
      bloodGroup: 'O+',
      role: role,
      email: '$id@example.com',
      firebaseUid: 'uid-$id',
    );

AppController _controller(
  _MemoryStore store, {
  DateTime Function()? now,
}) =>
    AppController(
      store: store,
      auth: _MemoryAuth(signedInUserId: store.currentUserId),
      now: now,
    );

DonationRequest _request({
  String id = 'request',
  RequestStatus status = RequestStatus.pending,
}) =>
    DonationRequest(
      id: id,
      donorId: 'donor',
      requesterId: 'recipient',
      requesterName: 'Recipient',
      requesterPhone: '1234567890',
      bloodGroup: 'O+',
      location: 'City',
      hospital: 'Central Hospital',
      note: '',
      createdAt: DateTime.fromMicrosecondsSinceEpoch(123),
      status: status,
    );

void main() {
  test('phone validation accepts common formats and rejects invalid values',
      () {
    expect(isValidPhoneNumber('+1 (234) 567-8901'), isTrue);
    expect(isValidPhoneNumber('123 4567'), isTrue);
    expect(isValidPhoneNumber('12-34-56'), isFalse);
    expect(isValidPhoneNumber('1234567abc'), isFalse);
    expect(isValidPhoneNumber('1234567890123456'), isFalse);
  });

  test('search text ignores case and repeated whitespace', () {
    expect(normalizeSearchText('  North   District '), 'north district');
    expect(
      normalizeSearchText(' north  district '),
      normalizeSearchText('North District'),
    );
  });

  test('theme preference persists across controller initialization', () async {
    final store = _MemoryStore();
    final controller = _controller(store);
    await controller.initialize();
    expect(await controller.setThemeMode(ThemeMode.dark), isTrue);
    controller.dispose();

    final restoredController = _controller(store);
    await restoredController.initialize();

    expect(store.themeMode, 'dark');
    expect(restoredController.themeMode, ThemeMode.dark);
    restoredController.dispose();
  });

  test('theme does not change when saving the preference fails', () async {
    final store = _MemoryStore()..themeSaveSucceeds = false;
    final controller = _controller(store);
    await controller.initialize();

    expect(await controller.setThemeMode(ThemeMode.dark), isFalse);
    expect(controller.themeMode, ThemeMode.system);
    controller.dispose();
  });

  test('a saved local session does not bypass Firebase authentication', () async {
    final store = _MemoryStore(
      users: [_user('recipient', AccountRole.recipient)],
      currentUserId: 'recipient',
    );
    final controller = AppController(store: store, auth: _MemoryAuth());
    await controller.initialize();

    expect(controller.currentUser, isNull);
    expect(store.currentUserId, isNull);
    controller.dispose();
  });

  test('request IDs remain unique when requests share a timestamp', () async {
    final store = _MemoryStore(
      users: [
        _user('recipient', AccountRole.recipient),
        _user('donor-1', AccountRole.donor),
        _user('donor-2', AccountRole.donor),
      ],
      currentUserId: 'recipient',
    );
    final controller = _controller(
      store,
      now: () => DateTime.fromMicrosecondsSinceEpoch(123),
    );
    await controller.initialize();

    for (final donor in controller.users.where(
      (user) => user.role == AccountRole.donor,
    )) {
      await controller.createRequest(
        donor: donor,
        hospital: 'Central Hospital',
        location: 'City',
        note: '',
      );
    }

    expect(controller.requests.map((request) => request.id).toSet(), hasLength(2));
    controller.dispose();
  });

  test('request status changes require the right account and transition', () async {
    final store = _MemoryStore(
      users: [
        _user('recipient', AccountRole.recipient),
        _user('donor', AccountRole.donor),
      ],
      requests: [_request()],
      currentUserId: 'recipient',
    );
    final controller = _controller(store);
    await controller.initialize();

    expect(
      await controller.updateRequestStatus('request', RequestStatus.accepted),
      isFalse,
    );
    expect(
      await controller.updateRequestStatus('request', RequestStatus.cancelled),
      isTrue,
    );
    expect(
      await controller.updateRequestStatus('request', RequestStatus.cancelled),
      isFalse,
    );
    controller.dispose();
  });

  test('donors can accept and complete but cannot cancel requests', () async {
    final store = _MemoryStore(
      users: [
        _user('recipient', AccountRole.recipient),
        _user('donor', AccountRole.donor),
      ],
      requests: [_request()],
      currentUserId: 'donor',
    );
    final controller = _controller(store);
    await controller.initialize();

    expect(
      await controller.updateRequestStatus('request', RequestStatus.cancelled),
      isFalse,
    );
    expect(
      await controller.updateRequestStatus('request', RequestStatus.accepted),
      isTrue,
    );
    expect(
      await controller.updateRequestStatus('request', RequestStatus.completed),
      isTrue,
    );
    controller.dispose();
  });

  test('new profiles remain blocked until their email is verified', () async {
    final store = _MemoryStore();
    final auth = _MemoryAuth();
    final controller = AppController(store: store, auth: auth);
    await controller.initialize();

    await controller.createProfile(
      name: 'New Donor',
      phone: '1234567890',
      location: 'City',
      bloodGroup: 'O+',
      role: AccountRole.donor,
      email: 'donor@example.com',
      password: 'secure-password',
    );

    expect(controller.currentUser, isNull);
    expect(controller.isEmailVerificationPending, isTrue);
    expect(controller.pendingVerificationEmail, 'donor@example.com');

    await controller.signOut();
    expect(
      await controller.login(
        userId: controller.users.single.id,
        email: 'donor@example.com',
        password: 'secure-password',
      ),
      isFalse,
    );
    expect(controller.isEmailVerificationPending, isTrue);

    auth.verifyCurrentEmail();
    expect(await controller.refreshEmailVerification(), isTrue);
    expect(controller.currentUser?.email, 'donor@example.com');
    expect(controller.isEmailVerificationPending, isFalse);

    await controller.signOut();
    expect(
      await controller.login(
        userId: controller.users.single.id,
        email: 'donor@example.com',
        password: 'secure-password',
      ),
      isTrue,
    );
    controller.dispose();
  });

  test('legacy local profiles are linked to Firebase before access', () async {
    const salt = 'legacy-salt';
    const password = 'legacy-password';
    final legacyUser = AppUser(
      id: 'legacy-id',
      name: 'Legacy Donor',
      phone: '1234567890',
      location: 'City',
      bloodGroup: 'O+',
      role: AccountRole.donor,
      passwordSalt: salt,
      passwordHash: sha256.convert(utf8.encode('$salt:$password')).toString(),
    );
    final store = _MemoryStore(users: [legacyUser]);
    final auth = _MemoryAuth();
    final controller = AppController(store: store, auth: auth);
    await controller.initialize();

    expect(
      await controller.login(
        userId: 'legacy-id',
        email: 'legacy@example.com',
        password: password,
      ),
      isFalse,
    );
    expect(controller.isEmailVerificationPending, isTrue);
    expect(store.users.single.firebaseUid, isNotNull);
    expect(store.users.single.passwordHash, isNull);
    controller.dispose();
  });
}
