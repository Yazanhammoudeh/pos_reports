import 'package:flutter/foundation.dart';

import '../data/dto/user_dto.dart';

/// The signed-in user for this app session (mirrors the waiter system).
class SessionService extends ChangeNotifier {
  PosUser? _user;

  PosUser? get user => _user;
  bool get isLoggedIn => _user != null;

  String get displayName => _user?.displayName ?? '';

  void signIn(PosUser user) {
    _user = user;
    notifyListeners();
  }

  void signOut() {
    _user = null;
    notifyListeners();
  }
}
