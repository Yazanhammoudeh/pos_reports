/// POS server address — same login/setup flow as the waiter system.
class PosServerConfig {
  const PosServerConfig({required this.host, required this.port});

  final String host;
  final int port;

  /// Server from the task specification.
  static const PosServerConfig initialSuggestion = PosServerConfig(
    host: '46.43.108.141',
    port: 8080,
  );

  String get baseUrl => 'http://$host:$port';

  bool get isValid => validateHost(host) == null && validatePort('$port') == null;

  static String? validateHost(String? value) {
    final host = value?.trim() ?? '';
    if (host.isEmpty) return 'Enter the POS server IP address';
    if (RegExp(r'^[\d.]+$').hasMatch(host)) {
      final parts = host.split('.');
      if (parts.length != 4) return 'An IP address needs four parts';
      for (final part in parts) {
        final octet = int.tryParse(part);
        if (octet == null || octet < 0 || octet > 255) {
          return 'Each part must be between 0 and 255';
        }
      }
      return null;
    }
    if (!RegExp(r'^[A-Za-z0-9][A-Za-z0-9.\-]*$').hasMatch(host)) {
      return 'That is not a valid address';
    }
    return null;
  }

  static String? validatePort(String? value) {
    final text = value?.trim() ?? '';
    final port = int.tryParse(text);
    if (port == null) return 'The port must be a number';
    if (port < 1 || port > 65535) return 'The port must be between 1 and 65535';
    return null;
  }
}
