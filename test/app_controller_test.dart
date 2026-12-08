import 'package:blood_donation_connect/data/local_store.dart';
import 'package:blood_donation_connect/models/app_models.dart';
import 'package:blood_donation_connect/state/app_controller.dart';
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

  @override
  Future<List<AppUser>> loadUsers() async => users;

  @override
  Future<List<DonationRequest>> loadRequests() async => requests;

  @override
  Future<String?> loadCurrentUserId() async => currentUserId;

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

void main() {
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
}
