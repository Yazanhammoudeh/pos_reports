import '../api/api_exception.dart';
import '../api/pos_api.dart';
import '../dto/user_dto.dart';

enum LoginFailure { unknownPin, inactiveUser, noUsers, serverUnreachable }

class LoginResult {
  const LoginResult._({this.user, this.failure});
  const LoginResult.success(PosUser user) : this._(user: user);
  const LoginResult.failed(LoginFailure failure) : this._(failure: failure);

  final PosUser? user;
  final LoginFailure? failure;
  bool get isSuccess => user != null;
}

class AutoLoginDecision {
  const AutoLoginDecision._(this.result, this.reason);
  const AutoLoginDecision.keepTyping(AutoLoginBlockedReason reason)
      : this._(null, reason);
  const AutoLoginDecision.submit(LoginResult result) : this._(result, AutoLoginBlockedReason.none);

  final LoginResult? result;
  final AutoLoginBlockedReason reason;
  bool get shouldSubmit => result != null;
}

enum AutoLoginBlockedReason { none, noMatchYet, matchIsPrefixOfAnother }

/// PIN login against the POS, exactly like the waiter system:
/// `/api/users` returns every user with their PIN; authentication is local.
class AuthRepository {
  AuthRepository(this._api);

  final PosApi _api;
  List<PosUser>? _users;

  Future<List<PosUser>> _loadUsers() async {
    final cached = _users;
    if (cached != null) return cached;
    final users = await _api.fetchUsers(); // let ApiException propagate
    _users = users;
    return users;
  }

  void invalidate() => _users = null;

  Future<LoginResult> loginWithPin(String pin) async {
    final candidate = pin.trim();
    if (candidate.isEmpty) return const LoginResult.failed(LoginFailure.unknownPin);

    late final List<PosUser> users;
    try {
      users = await _loadUsers();
    } on ApiException catch (e) {
      return LoginResult.failed(
        e.kind == ApiFailureKind.unreachable
            ? LoginFailure.serverUnreachable
            : LoginFailure.noUsers,
      );
    }
    if (users.isEmpty) return const LoginResult.failed(LoginFailure.noUsers);

    final matches = users.where((u) => u.pinCode == candidate).toList();
    if (matches.isEmpty) return const LoginResult.failed(LoginFailure.unknownPin);
    final active = matches.where((u) => u.active).toList();
    if (active.isEmpty) {
      return const LoginResult.failed(LoginFailure.inactiveUser);
    }
    return LoginResult.success(active.first);
  }

  /// Auto-login only when the typed PIN is unambiguous.
  Future<AutoLoginDecision> evaluateAutoLogin(String pin) async {
    final candidate = pin.trim();
    if (candidate.isEmpty) {
      return const AutoLoginDecision.keepTyping(AutoLoginBlockedReason.noMatchYet);
    }
    final result = await loginWithPin(candidate);
    if (!result.isSuccess) {
      if (result.failure == LoginFailure.inactiveUser ||
          result.failure == LoginFailure.noUsers ||
          result.failure == LoginFailure.serverUnreachable) {
        return AutoLoginDecision.submit(result);
      }
      return const AutoLoginDecision.keepTyping(AutoLoginBlockedReason.noMatchYet);
    }
    final users = await _loadUsers();
    final isPrefix = users.any(
      (u) => u.pinCode.length > candidate.length && u.pinCode.startsWith(candidate),
    );
    if (isPrefix) {
      return const AutoLoginDecision.keepTyping(
        AutoLoginBlockedReason.matchIsPrefixOfAnother,
      );
    }
    return AutoLoginDecision.submit(result);
  }
}
