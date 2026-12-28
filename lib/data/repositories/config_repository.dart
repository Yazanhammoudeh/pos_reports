import 'package:shared_preferences/shared_preferences.dart';

import '../api/pos_server_config.dart';

/// Persists the server address and the last selected user id.
class ConfigRepository {
  ConfigRepository(this._prefs);

  final SharedPreferences _prefs;
  static const _host = 'pos_host';
  static const _port = 'pos_port';
  static const _lastUserId = 'last_user_id';

  PosServerConfig? readServerConfig() {
    final host = _prefs.getString(_host);
    final port = _prefs.getInt(_port);
    if (host == null || host.isEmpty || port == null) return null;
    return PosServerConfig(host: host, port: port);
  }

  Future<void> saveServerConfig(PosServerConfig config) async {
    await _prefs.setString(_host, config.host);
    await _prefs.setInt(_port, config.port);
  }

  int? readLastUserId() => _prefs.getInt(_lastUserId);

  Future<void> saveLastUserId(int id) => _prefs.setInt(_lastUserId, id);
}
