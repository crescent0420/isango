import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import '../data/models/app_user.dart';
import '../data/repositories/user_repository.dart';

/// Who is using the app right now: a guest, a signed-in user waiting for
/// email verification, a student (member) or an admin.
///
/// Screens read it with `context.session` and rebuild when it changes.
class Session extends ChangeNotifier {
  Session(this._auth, this._users) {
    _authSub = _auth.userChanges().listen(_onUser);
    _onUser(_auth.currentUser);
  }

  final FirebaseAuth _auth;
  final UserRepository _users;
  StreamSubscription<User?>? _authSub;
  StreamSubscription<AppUser?>? _profileSub;

  User? _user;
  AppUser? _profile;
  String? _profileUid;
  bool _profileLoaded = true;

  User? get user => _user;

  /// The `users/{uid}` document, or null for guests.
  AppUser? get profile => _profile;

  bool get isSignedIn => _user != null;

  /// False only while a signed-in user's profile is still loading.
  bool get isReady => _profileLoaded;

  bool get needsVerification => _user != null && !_user!.emailVerified;

  /// Signed in, verified and with a profile: may save and submit (the
  /// security rules check the same thing).
  bool get isMember =>
      _user != null && _user!.emailVerified && _profile != null;

  bool get isAdmin => isMember && _profile!.isAdmin;

  void _onUser(User? user) {
    _user = user;
    if (user?.uid != _profileUid) {
      _profileSub?.cancel();
      _profile = null;
      _profileUid = user?.uid;
      if (user != null) {
        _profileLoaded = false;
        _profileSub = _users
            .watchProfile(user.uid)
            .listen(
              (profile) {
                _profile = profile;
                _profileLoaded = true;
                notifyListeners();
              },
              onError: (Object _) {
                _profileLoaded = true;
                notifyListeners();
              },
            );
      } else {
        _profileLoaded = true;
      }
    }
    notifyListeners();
  }

  /// Re-reads the signed-in user, e.g. after "I've verified".
  void refresh() => _onUser(_auth.currentUser);

  @override
  void dispose() {
    _authSub?.cancel();
    _profileSub?.cancel();
    super.dispose();
  }
}
