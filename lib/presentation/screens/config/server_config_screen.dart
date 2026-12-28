import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../../../data/api/api_client.dart';
import '../../../data/api/pos_server_config.dart';
import '../../providers/app_providers.dart';

enum _TestState { idle, testing, success, failure }

class ServerConfigScreen extends ConsumerStatefulWidget {
  const ServerConfigScreen({super.key, required this.onSaved});

  final VoidCallback onSaved;

  @override
  ConsumerState<ServerConfigScreen> createState() => _ServerConfigScreenState();
}

class _ServerConfigScreenState extends ConsumerState<ServerConfigScreen> {
  late final TextEditingController _host;
  late final TextEditingController _port;
  String? _error;
  _TestState _testState = _TestState.idle;
  String? _testMessage;

  PosServerConfig? get _enteredConfig {
    final config = PosServerConfig(
      host: _host.text.trim(),
      port: int.tryParse(_port.text.trim()) ?? 0,
    );
    final problem = PosServerConfig.validateHost(config.host) ??
        PosServerConfig.validatePort('${config.port}');
    if (problem != null) {
      setState(() => _error = problem);
      return null;
    }
    return config;
  }

  @override
  void initState() {
    super.initState();
    final saved = ref.read(serverConfigProvider) ??
        PosServerConfig.initialSuggestion;
    _host = TextEditingController(text: saved.host);
    _port = TextEditingController(text: '${saved.port}');
  }

  @override
  void dispose() {
    _host.dispose();
    _port.dispose();
    super.dispose();
  }

  void _resetTest() {
    if (_testState == _TestState.idle) return;
    setState(() {
      _testState = _TestState.idle;
      _testMessage = null;
    });
  }

  Future<void> _testConnection() async {
    final config = _enteredConfig;
    if (config == null) return;
    setState(() {
      _testState = _TestState.testing;
      _testMessage = null;
    });

    // Throwaway client so a failed test never disturbs the app's client.
    final client = ApiClient(config: config);
    try {
      final reachable = await client.probe();
      if (!mounted) return;
      if (!reachable) {
        setState(() {
          _testState = _TestState.failure;
          _testMessage =
              'لا يوجد سيرفر يستجيب على ${config.baseUrl}. تحقق من العنوان والمنفذ وأن التطبيق يعمل.';
        });
        return;
      }
      setState(() {
        _testState = _TestState.success;
        _testMessage = 'الاتصال ناجح: ${config.baseUrl}';
      });
    } finally {
      client.close();
    }
  }

  Future<void> _save() async {
    final config = _enteredConfig;
    if (config == null) return;
    final repo = await ref.read(configRepositoryProvider.future);
    await repo.saveServerConfig(config);
    ref.read(apiClientProvider).updateConfig(config);
    ref.read(serverConfigProvider.notifier).state = config;
    widget.onSaved();
  }

  @override
  Widget build(BuildContext context) {
    final preview = PosServerConfig(
      host: _host.text.trim(),
      port: int.tryParse(_port.text.trim()) ?? 0,
    ).baseUrl;

    // Explicit colours so the card looks the same in light and dark system themes.
    const fieldFill = GctColors.navy;
    const fieldBorder = OutlineInputBorder(
      borderRadius: BorderRadius.all(Radius.circular(12)),
      borderSide: BorderSide.none,
    );
    const fieldStyle = TextStyle(
      color: Colors.white,
      fontSize: 15,
      fontWeight: FontWeight.w700,
    );

    Widget fieldLabel(String text) => Padding(
          padding: const EdgeInsets.only(bottom: 6),
          child: Text(
            text,
            textAlign: TextAlign.right,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: GctColors.ink,
            ),
          ),
        );

    return Scaffold(
      appBar: AppBar(title: const Text('إعداد السيرفر')),
      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [GctColors.navy, GctColors.navySoft],
          ),
        ),
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 480),
                child: Container(
                  padding: const EdgeInsets.fromLTRB(28, 32, 28, 24),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.18),
                        blurRadius: 24,
                        offset: const Offset(0, 10),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.dns_rounded,
                          size: 44, color: GctColors.blue),
                      const SizedBox(height: 14),
                      const Text(
                        'عنوان سيرفر نقطة البيع',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            color: GctColors.ink),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'أدخل عنوان جهاز نقطة البيع على الشبكة',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 12, color: GctColors.muted),
                      ),
                      const SizedBox(height: 24),
                      fieldLabel('IP Address'),
                      TextField(
                        controller: _host,
                        cursorColor: Colors.white,
                        style: fieldStyle,
                        decoration: const InputDecoration(
                          filled: true,
                          fillColor: fieldFill,
                          prefixIcon: Icon(Icons.router, color: Colors.white70),
                          border: fieldBorder,
                          enabledBorder: fieldBorder,
                          focusedBorder: fieldBorder,
                          contentPadding:
                              EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                        ),
                        keyboardType: TextInputType.url,
                        textDirection: TextDirection.ltr,
                        onChanged: (_) => _resetTest(),
                      ),
                      const SizedBox(height: 14),
                      fieldLabel('Port'),
                      TextField(
                        controller: _port,
                        cursorColor: Colors.white,
                        style: fieldStyle,
                        decoration: const InputDecoration(
                          filled: true,
                          fillColor: fieldFill,
                          prefixIcon: Icon(Icons.numbers, color: Colors.white70),
                          border: fieldBorder,
                          enabledBorder: fieldBorder,
                          focusedBorder: fieldBorder,
                          contentPadding:
                              EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                        ),
                        keyboardType: TextInputType.number,
                        textDirection: TextDirection.ltr,
                        onChanged: (_) => _resetTest(),
                        onSubmitted: (_) => _testConnection(),
                      ),
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 12),
                        decoration: BoxDecoration(
                          color: GctColors.pageBg,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          textDirection: TextDirection.ltr,
                          children: [
                            const Icon(Icons.link,
                                size: 16, color: GctColors.muted),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                preview,
                                style: const TextStyle(
                                    fontSize: 13, color: GctColors.ink),
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (_error != null) ...[
                        const SizedBox(height: 10),
                        Text(_error!,
                            style: const TextStyle(color: GctColors.red)),
                      ],
                      if (_testMessage != null) ...[
                        const SizedBox(height: 12),
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: _testState == _TestState.success
                                ? const Color(0xFFE8F7EE)
                                : const Color(0xFFFEECEC),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: _testState == _TestState.success
                                  ? GctColors.green
                                  : GctColors.red,
                            ),
                          ),
                          child: Text(
                            _testMessage!,
                            style: TextStyle(
                              fontSize: 12,
                              color: _testState == _TestState.success
                                  ? GctColors.green
                                  : GctColors.red,
                            ),
                          ),
                        ),
                      ],
                      const SizedBox(height: 20),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton.icon(
                              style: OutlinedButton.styleFrom(
                                foregroundColor: GctColors.blue,
                                side: const BorderSide(color: GctColors.blue),
                                padding:
                                    const EdgeInsets.symmetric(vertical: 14),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              onPressed: _testState == _TestState.testing
                                  ? null
                                  : _testConnection,
                              icon: _testState == _TestState.testing
                                  ? const SizedBox(
                                      width: 16,
                                      height: 16,
                                      child: CircularProgressIndicator(
                                          strokeWidth: 2),
                                    )
                                  : const Icon(Icons.wifi_tethering),
                              label: Text(_testState == _TestState.testing
                                  ? 'جارٍ الفحص'
                                  : 'Test connection'),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: FilledButton.icon(
                              style: FilledButton.styleFrom(
                                backgroundColor: GctColors.navy,
                                foregroundColor: Colors.white,
                                padding:
                                    const EdgeInsets.symmetric(vertical: 14),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              onPressed: _save,
                              icon: const Icon(Icons.check),
                              label: const Text('حفظ ومتابعة'),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

