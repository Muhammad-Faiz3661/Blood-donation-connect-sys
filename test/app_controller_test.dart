import 'package:blood_donation_connect/data/local_store.dart';
import 'package:blood_donation_connect/models/app_models.dart';
import 'package:blood_donation_connect/state/app_controller.dart';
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

AppUser _user(String id, AccountRole role) => AppUser(
      id: id,
      name: id,
      phone: '1234567890',
      location: 'City',
      bloodGroup: 'O+',
      role: role,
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
    final controller = AppController(store: store);
    await controller.initialize();
    expect(await controller.setThemeMode(ThemeMode.dark), isTrue);
    controller.dispose();

    final restoredController = AppController(store: store);
    await restoredController.initialize();

    expect(store.themeMode, 'dark');
    expect(restoredController.themeMode, ThemeMode.dark);
    restoredController.dispose();
  });

  test('theme does not change when saving the preference fails', () async {
    final store = _MemoryStore()..themeSaveSucceeds = false;
    final controller = AppController(store: store);
    await controller.initialize();

    expect(await controller.setThemeMode(ThemeMode.dark), isFalse);
    expect(controller.themeMode, ThemeMode.system);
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
    final controller = AppController(
      store: store,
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
    final controller = AppController(store: store);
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
    final controller = AppController(store: store);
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
}
