import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:flutter/material.dart';

import '../data/email_auth_service.dart';
import '../data/local_store.dart';
import '../models/app_models.dart';

class AppController extends ChangeNotifier {
  AppController({
    LocalStore? store,
    EmailAuthService? auth,
    DateTime Function()? now,
  })  : _store = store ?? LocalStore(),
        _auth = auth ?? FirebaseEmailAuthService(),
        _now = now ?? DateTime.now;

  final LocalStore _store;
  final EmailAuthService _auth;
  final DateTime Function() _now;
  List<AppUser> _users = [];
  List<DonationRequest> _requests = [];
  String? _currentUserId;
  ThemeMode themeMode = ThemeMode.system;
  bool isLoading = true;

  AppUser? get currentUser {
    for (final user in _users) {
      if (user.id == _currentUserId) return user;
    }
    return null;
  }

  List<AppUser> get users => List.unmodifiable(_users);
  List<DonationRequest> get requests => List.unmodifiable(_requests);

  bool get isEmailVerificationPending {
    final identity = _auth.currentUser;
    return identity != null &&
        !identity.isEmailVerified &&
        _profileForIdentity(identity) != null;
  }

  String? get pendingVerificationEmail =>
      isEmailVerificationPending ? _auth.currentUser?.email : null;

  AppUser? get pendingVerificationProfile {
    final identity = _auth.currentUser;
    if (identity == null || identity.isEmailVerified) return null;
    return _profileForIdentity(identity);
  }

  Future<void> initialize() async {
    _users = await _store.loadUsers();
    _requests = await _store.loadRequests();
    final savedThemeMode = await _store.loadThemeMode();
    themeMode = ThemeMode.values.firstWhere(
      (mode) => mode.name == savedThemeMode,
      orElse: () => ThemeMode.system,
    );
    final identity = _auth.currentUser;
    final profile = identity == null ? null : _profileForIdentity(identity);
    if (identity?.isEmailVerified == true && profile != null) {
      _currentUserId = profile.id;
      await _store.saveCurrentUserId(profile.id);
    } else {
      _currentUserId = null;
      await _store.saveCurrentUserId(null);
      if (identity != null && profile == null) {
        await _auth.signOut();
      }
    }
    isLoading = false;
    notifyListeners();
  }

  AppUser? _profileForIdentity(AuthenticatedIdentity identity) {
    for (final user in _users) {
      if (user.firebaseUid == identity.uid) return user;
    }
    return null;
  }

  Future<void> createProfile({
    required String name,
    required String phone,
    required String location,
    required String bloodGroup,
    required AccountRole role,
    required String email,
    required String password,
  }) async {
    final normalizedEmail = email.trim().toLowerCase();
    final identity = await _auth.createAccount(
      email: normalizedEmail,
      password: password,
    );
    final user = AppUser(
      id: _newUserId(),
      name: name.trim(),
      phone: phone.trim(),
      location: location.trim(),
      bloodGroup: bloodGroup,
      role: role,
      email: normalizedEmail,
      firebaseUid: identity.uid,
    );
    _users = [..._users, user];
    _currentUserId = null;
    await _store.saveUsers(_users);
    await _store.saveCurrentUserId(null);
    notifyListeners();
    await _auth.sendVerificationEmail();
  }

  Future<bool> refreshEmailVerification() async {
    final identity = await _auth.reloadCurrentUser();
    if (identity == null || !identity.isEmailVerified) return false;
    final profile = _profileForIdentity(identity);
    if (profile == null) return false;
    _currentUserId = profile.id;
    await _store.saveCurrentUserId(profile.id);
    notifyListeners();
    return true;
  }

  Future<void> resendVerificationEmail() => _auth.sendVerificationEmail();

  Future<bool> setThemeMode(ThemeMode mode) async {
    final saved = await _store.saveThemeMode(mode.name);
    if (!saved) return false;
    themeMode = mode;
    notifyListeners();
    return true;
  }

  List<AppUser> get availableDonors => _users
      .where((user) =>
          user.role == AccountRole.donor &&
          user.isAvailable &&
          user.id != _currentUserId)
      .toList()
    ..sort((a, b) => a.name.compareTo(b.name));

  List<DonationRequest> get incomingRequests {
    final user = currentUser;
    if (user == null) return [];
    return _requests
        .where((request) => request.donorId == user.id)
        .toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  }

  List<DonationRequest> get outgoingRequests {
    final user = currentUser;
    if (user == null) return [];
    return _requests
        .where((request) => request.requesterId == user.id)
        .toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  }

  bool hasActiveRequestWithDonor(String donorId) {
    final requester = currentUser;
    if (requester == null) return false;
    return _requests.any((request) =>
        request.requesterId == requester.id &&
        request.donorId == donorId &&
        (request.status == RequestStatus.pending ||
            request.status == RequestStatus.accepted));
  }

  AppUser? userById(String id) {
    for (final user in _users) {
      if (user.id == id) return user;
    }
    return null;
  }

  Future<bool> login({
    required String userId,
    required String email,
    required String password,
  }) async {
    final normalizedId = userId.trim().toLowerCase();
    final matchingUsers = _users.where(
      (user) => user.id.toLowerCase() == normalizedId,
    );
    if (matchingUsers.isEmpty) return false;

    var user = matchingUsers.first;
    final normalizedEmail = email.trim().toLowerCase();
    if (user.email != null && user.email!.toLowerCase() != normalizedEmail) {
      return false;
    }

    AuthenticatedIdentity identity;
    if (user.firebaseUid != null) {
      if (user.email == null) return false;
      identity = await _auth.signIn(email: normalizedEmail, password: password);
      if (identity.uid != user.firebaseUid) {
        await _auth.signOut();
        return false;
      }
    } else {
      final salt = user.passwordSalt;
      final passwordHash = user.passwordHash;
      if (salt != null &&
          passwordHash != null &&
          _hashPassword(password, salt) != passwordHash) {
        return false;
      }

      try {
        identity = await _auth.createAccount(
          email: normalizedEmail,
          password: password,
        );
      } on EmailAuthException catch (error) {
        if (error.code != 'email-already-in-use') rethrow;
        identity = await _auth.signIn(
          email: normalizedEmail,
          password: password,
        );
      }

      final linkedUser = user.copyWith(
        email: normalizedEmail,
        firebaseUid: identity.uid,
        clearPasswordCredentials: true,
      );
      _users = _users
          .map((item) => item.id == user.id ? linkedUser : item)
          .toList();
      await _store.saveUsers(_users);
      user = linkedUser;
    }

    if (!identity.isEmailVerified) {
      _currentUserId = null;
      await _store.saveCurrentUserId(null);
      await _auth.sendVerificationEmail();
      notifyListeners();
      return false;
    }

    _currentUserId = user.id;
    await _store.saveCurrentUserId(user.id);
    notifyListeners();
    return true;
  }

  Future<void> signOut() async {
    await _auth.signOut();
    _currentUserId = null;
    await _store.saveCurrentUserId(null);
    notifyListeners();
  }

  Future<void> setAvailability(bool isAvailable) async {
    final user = currentUser;
    if (user == null || user.role != AccountRole.donor) return;
    _users = _users
        .map((item) => item.id == user.id
            ? item.copyWith(isAvailable: isAvailable)
            : item)
        .toList();
    await _store.saveUsers(_users);
    notifyListeners();
  }

  Future<bool> updateProfile({
    required String name,
    required String phone,
    required String location,
    required String bloodGroup,
  }) async {
    final user = currentUser;
    final trimmedName = name.trim();
    final trimmedPhone = phone.trim();
    final trimmedLocation = location.trim();
    if (user == null ||
        trimmedName.length < 2 ||
        !isValidPhoneNumber(trimmedPhone) ||
        trimmedLocation.isEmpty ||
        !bloodGroups.contains(bloodGroup)) {
      return false;
    }

    final updatedUser = user.copyWith(
      name: trimmedName,
      phone: trimmedPhone,
      location: trimmedLocation,
      bloodGroup: bloodGroup,
    );
    _users = _users
        .map((item) => item.id == user.id ? updatedUser : item)
        .toList();
    await _store.saveUsers(_users);
    notifyListeners();
    return true;
  }

  Future<bool> createRequest({
    required AppUser donor,
    required String hospital,
    required String location,
    required String note,
  }) async {
    final requester = currentUser;
    if (requester == null ||
        requester.role != AccountRole.recipient ||
        donor.role != AccountRole.donor ||
        donor.id == requester.id ||
        !_users.any((user) => user.id == donor.id) ||
        hasActiveRequestWithDonor(donor.id)) {
      return false;
    }
    final createdAt = _now();
    final request = DonationRequest(
      id: _newRequestId(createdAt),
      donorId: donor.id,
      requesterId: requester.id,
      requesterName: requester.name,
      requesterPhone: requester.phone,
      bloodGroup: donor.bloodGroup,
      location: location.trim(),
      hospital: hospital.trim(),
      note: note.trim(),
      createdAt: createdAt,
    );
    _requests = [..._requests, request];
    await _store.saveRequests(_requests);
    notifyListeners();
    return true;
  }

  Future<bool> updateRequestStatus(
    String requestId,
    RequestStatus status,
  ) async {
    final user = currentUser;
    final requestIndex =
        _requests.indexWhere((request) => request.id == requestId);
    if (user == null || requestIndex == -1) return false;

    final request = _requests[requestIndex];
    final isDonor = user.role == AccountRole.donor && user.id == request.donorId;
    final isRequester =
        user.role == AccountRole.recipient && user.id == request.requesterId;
    final canUpdate = switch (request.status) {
      RequestStatus.pending =>
        (isDonor &&
                (status == RequestStatus.accepted ||
                    status == RequestStatus.declined)) ||
            (isRequester && status == RequestStatus.cancelled),
      RequestStatus.accepted =>
        isDonor && status == RequestStatus.completed,
      RequestStatus.declined ||
      RequestStatus.completed ||
      RequestStatus.cancelled =>
        false,
    };
    if (!canUpdate) return false;

    _requests = _requests
        .map((request) => request.id == requestId
            ? request.copyWith(status: status)
            : request)
        .toList();
    await _store.saveRequests(_requests);
    notifyListeners();
    return true;
  }

  String _newUserId() {
    final baseId = 'PULSE-${DateTime.now().microsecondsSinceEpoch}';
    var id = baseId;
    var suffix = 1;
    while (_users.any((user) => user.id == id)) {
      id = '$baseId-$suffix';
      suffix++;
    }
    return id;
  }

  String _newRequestId(DateTime createdAt) {
    final baseId = createdAt.microsecondsSinceEpoch.toString();
    var id = baseId;
    var suffix = 1;
    while (_requests.any((request) => request.id == id)) {
      id = '$baseId-$suffix';
      suffix++;
    }
    return id;
  }

  String _hashPassword(String password, String salt) =>
      sha256.convert(utf8.encode('$salt:$password')).toString();
}