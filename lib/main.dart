import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_vless/flutter_vless.dart';

void main() => runApp(const ClickBoxApp());

const red = Color(0xFFE53935);
const dark = Color(0xFF101114);
const int maxConcurrentPingTests = 10;
const int maxExtraProfilesPerCuratedSource = 25;
const publicTop100Subscription =
    'https://raw.githubusercontent.com/0xRadikal/Free-v2ray-Configs/main/top100.txt';

const secondarySubscription =
    'https://sub.vlessfo.ru/vlessforu/working_configs.txt';
const curatedBestSubscription =
    'https://raw.githubusercontent.com/morpheusadam/v2ray-config/main/subs/bundles/best.txt';
const telegramCollectedSubscription =
    'https://raw.githubusercontent.com/Idolvpn/Automate-V2ray-Config-Collector/main/configs/lite_mix_sub.txt';
class ClickBoxApp extends StatelessWidget {
  const ClickBoxApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
        debugShowCheckedModeBanner: false,
        title: 'ClickBoX VPN',
        theme: ThemeData(
          colorScheme: ColorScheme.fromSeed(
            seedColor: red,
            brightness: Brightness.dark,
          ),
          scaffoldBackgroundColor: dark,
          useMaterial3: true,
        ),
        home: const MainShell(),
      );
}

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  late final FlutterVless vpn;
  final List<FlutterVlessURL> profiles = [];
  VlessStatus status = VlessStatus();
  int selectedIndex = 0;
  int tab = 0;
  bool initialized = false;
  bool busy = false;
  String? error;
  int? pingMs;
  final Map<int, int> pingResults = {};
  bool scanningPings = false;
  int pingScanCompleted = 0;

  @override
  void initState() {
    super.initState();
    vpn = FlutterVless(
      onStatusChanged: (value) {
        if (!mounted) return;
        setState(() => status = value);
      },
      // Native recovery keeps the VPN session alive across transient network
      // failures and retries with capped exponential backoff.
      options: const VlessOptions(
        reconnect: ReconnectOptions(
          initialDelay: Duration(seconds: 1),
          maxDelay: Duration(seconds: 30),
          maxAttempts: 0,
        ),
        protection: ProtectionOptions(
          killSwitch: KillSwitchPolicy.required,
        ),
        diagnostics: DiagnosticsOptions(
          maxBytes: 64 * 1024,
          maxLines: 150,
        ),
      ),
    );
    _initialize();
  }

  Future<void> _initialize() async {
    try {
      await vpn.initializeVless();
      if (mounted) setState(() => initialized = true);
      await _loadPublicServers(silent: true);
    } catch (e) {
      if (mounted) {
        setState(() {
          error = 'راه‌اندازی موتور VPN ناموفق بود: $e';
          initialized = false;
        });
      }
    }
  }

Future<({List<FlutterVlessURL> profiles, String? error})>
    _fetchSubscriptionSource(String source) async {
  try {
    return (
      profiles: await FlutterVless.fetchSubscription(Uri.parse(source)),
      error: null,
    );
  } catch (e) {
    return (profiles: <FlutterVlessURL>[], error: e.toString());
  }
}

Future<void> _loadPublicServers({bool silent = false}) async {
  if (busy) return;

  if (mounted) setState(() => busy = true);

  try {
    // منابع مستقل هم‌زمان دریافت می‌شوند تا زمان شروع برنامه کمتر شود.
    final sourceResults = await Future.wait([
      _fetchSubscriptionSource(publicTop100Subscription),
      _fetchSubscriptionSource(secondarySubscription),
      _fetchSubscriptionSource(curatedBestSubscription),
      _fetchSubscriptionSource(telegramCollectedSubscription),
    ]);

    final firstFetched = sourceResults[0].profiles;
    final secondFetched = sourceResults[1].profiles;
    final curatedFetched = sourceResults[2].profiles;
    final telegramFetched = sourceResults[3].profiles;
    final firstFailure = sourceResults[0].error;
    final secondFailure = sourceResults[1].error;
    final curatedFailure = sourceResults[2].error;
    final telegramFailure = sourceResults[3].error;

    if (!mounted) return;

    final seen = profiles
        .map((profile) => profile.getFullConfiguration())
        .toSet();

    var firstAdded = 0;
    var secondAdded = 0;
    var curatedAdded = 0;
    var telegramAdded = 0;

    // اضافه کردن حداکثر ۱۰۰ کانفیگ از اشتراک اول
    for (final profile in firstFetched) {
      if (firstAdded >= 100) break;

      if (seen.add(profile.getFullConfiguration())) {
        profiles.add(profile);
        firstAdded++;
      }
    }

    // تشخیص کشورهای مجاز از نام و پرچم سرور
    bool isAllowedCountry(String remark) {
      const flags = [
        '🇩🇪',
        '🇫🇷',
        '🇺🇸',
        '🇬🇧',
        '🇸🇪',
      ];

      if (flags.any((flag) => remark.contains(flag))) {
        return true;
      }

      final normalized = remark
          .toLowerCase()
          .replaceAll('_', ' ')
          .replaceAll('|', ' ');

      return RegExp(
        r'\b(germany|deutschland|de|france|fr|'
        r'united states|usa|us|united kingdom|uk|'
        r'great britain|gb|sweden|sverige|se)\b',
      ).hasMatch(normalized);
    }

    // اضافه کردن حداکثر ۱۰۰ کانفیگ از کشورهای انتخاب‌شده
    for (final profile in secondFetched) {
      if (secondAdded >= 100) break;

      if (!isAllowedCountry(profile.remark)) continue;

      if (seen.add(profile.getFullConfiguration())) {
        profiles.add(profile);
        secondAdded++;
      }
    }

    // ۲۵ کانفیگ برتر از منبعی که روزانه بر اساس اندازه‌گیری رتبه‌بندی می‌شود.
    for (final profile in curatedFetched) {
      if (curatedAdded >= maxExtraProfilesPerCuratedSource) break;

      if (seen.add(profile.getFullConfiguration())) {
        profiles.add(profile);
        curatedAdded++;
      }
    }

    // ۲۵ کانفیگ از تجمیع‌کننده‌ای که منابع عمومی و کانال‌های تلگرام را بررسی می‌کند.
    for (final profile in telegramFetched) {
      if (telegramAdded >= maxExtraProfilesPerCuratedSource) break;

      if (seen.add(profile.getFullConfiguration())) {
        profiles.add(profile);
        telegramAdded++;
      }
    }

    final failures = <String>[];

    if (firstFailure != null) {
      failures.add('اشتراک اول: $firstFailure');
    }

    if (secondFailure != null) {
      failures.add('اشتراک دوم: $secondFailure');
    }

    if (curatedFailure != null) {
      failures.add('منبع منتخب وب: $curatedFailure');
    }

    if (telegramFailure != null) {
      failures.add('منبع گردآوری تلگرام: $telegramFailure');
    }

    setState(() {
      if (profiles.isNotEmpty) {
        selectedIndex =
            selectedIndex.clamp(0, profiles.length - 1).toInt();
      }

      busy = false;
      error = failures.isEmpty
          ? null
          : 'دریافت یکی از اشتراک‌ها ناموفق بود.';
    });

    if (!silent) {
      _message(
        'منبع اول: $firstAdded | '
        'منبع دوم: $secondAdded | '
        'منتخب وب: $curatedAdded | '
        'گردآوری تلگرام: $telegramAdded | '
        'مجموع: ${profiles.length}',
      );
    }
  } catch (e) {
    if (mounted) {
      setState(() {
        busy = false;
        error = 'دریافت خودکار سرورها ناموفق بود.';
      });
    }

    if (!silent) {
      _message('خطا در دریافت سرورها: $e');
    }
  }
}

Future<void> addLink(String input) async {
    final value = input.trim();
    if (value.isEmpty) return;
    try {
      final parsed = FlutterVless.parseMany(value);
      if (parsed.isEmpty) throw Exception('هیچ کانفیگ معتبری پیدا نشد.');
      if (!mounted) return;
      var added = 0;
      setState(() {
        final seen = profiles
            .map((profile) => profile.getFullConfiguration())
            .toSet();
        for (final item in parsed) {
          if (seen.add(item.getFullConfiguration())) {
            profiles.add(item);
            added++;
          }
        }
        if (added > 0) selectedIndex = profiles.length - 1;
        error = null;
      });
      _message(
        added == 0
            ? 'همه کانفیگ‌ها قبلاً اضافه شده‌اند.'
            : '$added کانفیگ جدید اضافه شد.',
      );
    } catch (e) {
      _message('خطا در خواندن لینک: $e');
    }
  }

  Future<void> addSubscription(String input) async {
    final value = input.trim();
    if (value.isEmpty) return;
    try {
      final uri = Uri.parse(value);
      if (!uri.hasScheme || (uri.scheme != 'https' && uri.scheme != 'http')) {
        throw const FormatException('آدرس اشتراک باید با http یا https شروع شود.');
      }
      setState(() => busy = true);
      final fetched = await FlutterVless.fetchSubscription(uri);
      if (!mounted) return;
      var added = 0;
      setState(() {
        final seen = profiles
            .map((profile) => profile.getFullConfiguration())
            .toSet();
        for (final profile in fetched) {
          if (seen.add(profile.getFullConfiguration())) {
            profiles.add(profile);
            added++;
          }
        }
        if (added > 0) selectedIndex = profiles.length - 1;
        busy = false;
        error = null;
      });
      _message(
        added == 0
            ? 'کانفیگ جدیدی وجود نداشت؛ همه تکراری بودند.'
            : '$added سرور جدید از اشتراک اضافه شد.',
      );
    } catch (e) {
      if (mounted) setState(() => busy = false);
      _message('دریافت اشتراک ناموفق بود: $e');
    }
  }

  Future<void> connect() async {
    if (!initialized) {
      _message('موتور VPN هنوز آماده نیست.');
      return;
    }
    if (profiles.isEmpty) {
      _message('ابتدا یک لینک یا اشتراک اضافه کن.');
      setState(() => tab = 1);
      return;
    }
    if (selectedIndex < 0 || selectedIndex >= profiles.length) return;

    if (status.connectionState == VlessConnectionState.connected ||
        status.connectionState == VlessConnectionState.connecting) {
      await disconnect();
      return;
    }

    setState(() {
      busy = true;
      error = null;
    });
    try {
      final allowed = await vpn.requestPermission();
      if (!allowed) throw Exception('مجوز اتصال VPN صادر نشد.');
      final profile = profiles[selectedIndex];
      await vpn.startVless(
        remark: profile.remark.isEmpty ? 'ClickBoX VPN' : profile.remark,
        config: profile.getFullConfiguration(),
        proxyOnly: false,
      );
    } catch (e) {
      if (mounted) {
        setState(() => error = 'اتصال برقرار نشد: $e');
        _message('اتصال ناموفق بود: $e');
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> disconnect() async {
    setState(() => busy = true);
    try {
      await vpn.stopVless();
    } catch (e) {
      _message('قطع اتصال با خطا روبه‌رو شد: $e');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

Future<void> showVpnDiagnostics() async {
  try {
    final snapshot = await vpn.getProviderDebugSnapshot();

    if (!mounted) return;

    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('گزارش عیب‌یابی VPN'),
        content: SizedBox(
          width: double.maxFinite,
          child: SingleChildScrollView(
            child: SelectableText(
              snapshot.isEmpty
                  ? 'گزارشی از موتور VPN دریافت نشد.'
                  : snapshot,
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () async {
              await Clipboard.setData(
                ClipboardData(text: snapshot),
              );
              if (dialogContext.mounted) {
                Navigator.pop(dialogContext);
              }
            },
            child: const Text('کپی گزارش'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('بستن'),
          ),
        ],
      ),
    );
  } catch (e) {
    _message('خطا در دریافت گزارش: $e');
  }
}
  Future<int> _measurePing(int index) async {
    try {
      return await vpn.getServerDelay(
        config: profiles[index].getFullConfiguration(),
        url: 'https://www.google.com/generate_204',
      );
    } catch (_) {
      return -1;
    }
  }

  Future<void> testPing(int index) async {
    if (!initialized ||
        busy ||
        index < 0 ||
        index >= profiles.length) {
      return;
    }

    if (status.connectionState == VlessConnectionState.connected ||
        status.connectionState == VlessConnectionState.connecting) {
      _message('برای تست دقیق پینگ، ابتدا VPN را قطع کن.');
      return;
    }

    setState(() => busy = true);
    final ms = await _measurePing(index);

    if (!mounted) return;

    setState(() {
      pingResults[index] = ms;
      if (selectedIndex == index) {
        pingMs = ms >= 0 ? ms : null;
      }
      busy = false;
    });

    _message(ms < 0 ? 'تست این سرور ناموفق بود.' : 'پینگ: ${ms}ms');
  }

  Future<void> testAllPings() async {
    if (!initialized || busy || profiles.isEmpty) return;

    if (status.connectionState == VlessConnectionState.connected ||
        status.connectionState == VlessConnectionState.connecting) {
      _message('برای تست دقیق همه سرورها، ابتدا VPN را قطع کن.');
      return;
    }

    final total = profiles.length;

    setState(() {
      busy = true;
      scanningPings = true;
      pingScanCompleted = 0;
      pingResults.clear();
      pingMs = null;
    });

    // Explicit batches make concurrency unambiguous: every batch starts up
    // to 10 platform calls before awaiting any result. Android executes these
    // calls on its dedicated 10-thread pingExecutor.
    for (var start = 0; start < total; start += maxConcurrentPingTests) {
      final end = (start + maxConcurrentPingTests).clamp(0, total);
      final batchIndices = List<int>.generate(end - start, (offset) => start + offset);
      final batchResults = await Future.wait(
        batchIndices.map((index) => _measurePing(index)),
      );

      if (!mounted) return;

      setState(() {
        for (var offset = 0; offset < batchIndices.length; offset++) {
          pingResults[batchIndices[offset]] = batchResults[offset];
          pingScanCompleted++;
        }
      });
    }

    if (!mounted) return;

    final successful = pingResults.entries
        .where((entry) => entry.value >= 0)
        .toList()
      ..sort((a, b) => a.value.compareTo(b.value));

    setState(() {
      scanningPings = false;
      busy = false;
      if (successful.isNotEmpty) {
        selectedIndex = successful.first.key;
        pingMs = successful.first.value;
      }
    });

    if (successful.isEmpty) {
      _message('هیچ سروری پاسخ نداد.');
    } else {
      _message(
        'بهترین پینگ: ${successful.first.value}ms '
        '— سرور برتر به‌صورت خودکار انتخاب شد.',
      );
    }
  }

  void _message(String value) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(value), behavior: SnackBarBehavior.floating),
    );
  }

  @override
  void dispose() {
    // Native VPN sessions are not stopped automatically on widget disposal.
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Directionality(
        textDirection: TextDirection.rtl,
        child: Scaffold(
          body: SafeArea(
            child: IndexedStack(
              index: tab,
              children: [
                HomePage(
                  status: status,
                  initialized: initialized,
                  busy: busy,
                  selected: profiles.isEmpty
                      ? null
                      : profiles[selectedIndex.clamp(0, profiles.length - 1).toInt()],
                  pingMs: pingMs,
                  error: error,
                  onConnect: connect,
                ),
                ServersPage(
                  profiles: profiles,
                  selectedIndex: selectedIndex,
                  busy: busy,
                  onSelect: (i) => setState(() {
                    selectedIndex = i;
                    final value = pingResults[i];
                    pingMs = value != null && value >= 0 ? value : null;
                  }),
                  onAddLink: () => _showInput(
                    title: 'افزودن لینک کانفیگ',
                    hint: 'vless:// یا vmess:// یا trojan://',
                    onSubmit: addLink,
                    multiline: true,
                  ),
                  onAddSubscription: () => _showInput(
                    title: 'افزودن لینک اشتراک',
                    hint: 'https://example.com/subscription',
                    onSubmit: addSubscription,
                  ),
                  onPing: testPing,
                  pingResults: pingResults,
                  scanningPings: scanningPings,
                  pingScanCompleted: pingScanCompleted,
                  onTestAll: testAllPings,
                  onRefresh: () => _loadPublicServers(),
                ),
                SettingsPage(initialized: initialized, error: error, onDiagnostics: showVpnDiagnostics),
              ],
            ),
          ),
          bottomNavigationBar: NavigationBar(
            selectedIndex: tab,
            onDestinationSelected: (value) => setState(() => tab = value),
            destinations: const [
              NavigationDestination(
                icon: Icon(Icons.home_rounded),
                label: 'خانه',
              ),
              NavigationDestination(
                icon: Icon(Icons.public_rounded),
                label: 'سرورها',
              ),
              NavigationDestination(
                icon: Icon(Icons.settings_rounded),
                label: 'تنظیمات',
              ),
            ],
          ),
        ),
      );

  Future<void> _showInput({
    required String title,
    required String hint,
    required Future<void> Function(String) onSubmit,
    bool multiline = false,
  }) async {
    final controller = TextEditingController();
    final value = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(title),
        content: TextField(
          controller: controller,
          maxLines: multiline ? 5 : 2,
          textDirection: TextDirection.ltr,
          decoration: InputDecoration(
            hintText: hint,
            border: const OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('انصراف'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, controller.text),
            child: const Text('افزودن'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (value != null && value.trim().isNotEmpty) await onSubmit(value);
  }
}

class HomePage extends StatelessWidget {
  const HomePage({
    super.key,
    required this.status,
    required this.initialized,
    required this.busy,
    required this.selected,
    required this.pingMs,
    required this.error,
    required this.onConnect,
  });

  final VlessStatus status;
  final bool initialized;
  final bool busy;
  final FlutterVlessURL? selected;
  final int? pingMs;
  final String? error;
  final Future<void> Function() onConnect;

  String get stateText {
    switch (status.connectionState) {
      case VlessConnectionState.connected:
        return 'متصل';
      case VlessConnectionState.connecting:
        return 'در حال اتصال';
      case VlessConnectionState.disconnecting:
        return 'در حال قطع اتصال';
      case VlessConnectionState.disconnected:
        return 'متصل نیست';
      case VlessConnectionState.unknown:
        return 'وضعیت نامشخص';
    }
  }

  @override
  Widget build(BuildContext context) {
    final connected =
        status.connectionState == VlessConnectionState.connected;
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Row(
          children: [
            Container(
              width: 50,
              height: 50,
              decoration: BoxDecoration(
                color: red,
                borderRadius: BorderRadius.circular(15),
              ),
              child: const Icon(
                Icons.shield_rounded,
                color: Colors.white,
                size: 30,
              ),
            ),
            const SizedBox(width: 12),
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'ClickBoX VPN',
                    style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900),
                  ),
                  Text(
                    'اتصال امن، ساده و سریع',
                    style: TextStyle(color: Colors.grey),
                  ),
                ],
              ),
            ),
            Icon(
              initialized ? Icons.check_circle : Icons.hourglass_top,
              color: initialized ? Colors.green : Colors.orange,
            ),
          ],
        ),
        const SizedBox(height: 28),
        Container(
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF292B31), Color(0xFF17181C)],
              begin: Alignment.topRight,
              end: Alignment.bottomLeft,
            ),
            borderRadius: BorderRadius.circular(28),
            border: Border.all(color: red.withValues(alpha: .35)),
          ),
          child: Column(
            children: [
              const Text('وضعیت اتصال',
                  style: TextStyle(color: Colors.white70, fontSize: 15)),
              const SizedBox(height: 24),
              Container(
                width: 176,
                height: 176,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: (connected ? Colors.green : red)
                        .withValues(alpha: .35),
                    width: 2,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: (connected ? Colors.green : red)
                          .withValues(alpha: .12),
                      blurRadius: 35,
                      spreadRadius: 8,
                    ),
                  ],
                ),
                child: Container(
                  margin: const EdgeInsets.all(13),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: const Color(0xFF24262C),
                    border: Border.all(
                      color: connected ? Colors.green : red,
                      width: 2,
                    ),
                  ),
                  child: Icon(
                    connected
                        ? Icons.shield_rounded
                        : Icons.power_settings_new_rounded,
                    color: connected ? Colors.green : red,
                    size: 72,
                  ),
                ),
              ),
              const SizedBox(height: 18),
              Text(
                stateText,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 19,
                ),
              ),
              const SizedBox(height: 7),
              Text(
                selected?.remark ?? 'ابتدا یک سرور انتخاب کن',
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white60, fontSize: 12),
              ),
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: busy || !initialized ? null : onConnect,
                  icon: busy
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Icon(connected
                          ? Icons.stop_rounded
                          : Icons.power_settings_new_rounded),
                  label: Text(connected ? 'قطع اتصال' : 'اتصال VPN'),
                  style: FilledButton.styleFrom(
                    backgroundColor: connected ? Colors.green : red,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 15),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        Row(
          children: [
            Expanded(
              child: StatCard(
                icon: Icons.download_rounded,
                title: 'دریافت',
                value: _speed(status.downloadSpeed),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: StatCard(
                icon: Icons.upload_rounded,
                title: 'ارسال',
                value: _speed(status.uploadSpeed),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: StatCard(
                icon: Icons.timer_outlined,
                title: 'مدت اتصال',
                value: _duration(status.duration),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: StatCard(
                icon: Icons.speed_rounded,
                title: 'پینگ آخر',
                value: pingMs == null ? '—' : '${pingMs}ms',
              ),
            ),
          ],
        ),
        if (error != null) ...[
          const SizedBox(height: 14),
          Text(error!, style: const TextStyle(color: Colors.orangeAccent)),
        ],
        const SizedBox(height: 18),
        const Text(
          'ترافیک کل',
          style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Expanded(
                  child: Text('دریافت: ${_bytes(status.download)}'),
                ),
                Expanded(
                  child: Text('ارسال: ${_bytes(status.upload)}'),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class StatCard extends StatelessWidget {
  const StatCard({
    super.key,
    required this.icon,
    required this.title,
    required this.value,
  });

  final IconData icon;
  final String title;
  final String value;

  @override
  Widget build(BuildContext context) => Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Icon(icon, color: red),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: const TextStyle(color: Colors.grey)),
                    Text(
                      value,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
}

class ServersPage extends StatelessWidget {
  const ServersPage({
    super.key,
    required this.profiles,
    required this.selectedIndex,
    required this.busy,
    required this.onSelect,
    required this.onAddLink,
    required this.onAddSubscription,
    required this.onPing,
    required this.pingResults,
    required this.scanningPings,
    required this.pingScanCompleted,
    required this.onTestAll,
    required this.onRefresh,
  });

  final List<FlutterVlessURL> profiles;
  final int selectedIndex;
  final bool busy;
  final ValueChanged<int> onSelect;
  final VoidCallback onAddLink;
  final VoidCallback onAddSubscription;
  final Future<void> Function(int) onPing;
  final Map<int, int> pingResults;
  final bool scanningPings;
  final int pingScanCompleted;
  final Future<void> Function() onTestAll;
  final Future<void> Function() onRefresh;

  @override
  Widget build(BuildContext context) {
    // مرتب‌سازی فقط برای نمایش است؛ اندیس اصلی پروفایل‌ها تغییر نمی‌کند.
    final orderedIndices = List<int>.generate(profiles.length, (i) => i);
    orderedIndices.sort((a, b) {
      final pa = pingResults[a];
      final pb = pingResults[b];
      final aOk = pa != null && pa >= 0;
      final bOk = pb != null && pb >= 0;

      if (aOk && bOk) return pa.compareTo(pb); 
      if (aOk) return -1;
      if (bOk) return 1;
      if (pa == -1 && pb != -1) return 1;
      if (pb == -1 && pa != -1) return -1;
      return a.compareTo(b);
    });

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        const Text(
          'سرورها',
          style: TextStyle(fontSize: 26, fontWeight: FontWeight.w900),
        ),
        const SizedBox(height: 6),
        const Text(
          'سرور موردنظرت را انتخاب یا کانفیگ جدید اضافه کن',
          style: TextStyle(color: Colors.grey),
        ),
        const SizedBox(height: 18),
        SizedBox(
          width: double.infinity,
          child: FilledButton.icon(
            onPressed: busy ? null : onRefresh,
            icon: const Icon(Icons.cloud_download_rounded),
            label: const Text('دریافت و به‌روزرسانی سرورها'),
          ),
        ),
        const SizedBox(height: 10),
        SizedBox(
          width: double.infinity,
          child: FilledButton.icon(
            onPressed: busy || profiles.isEmpty ? null : onTestAll,
            icon: scanningPings
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.speed_rounded),
            label: Text(
              scanningPings
                  ? 'تست هم‌زمان گروهی: $pingScanCompleted از ${profiles.length}'
                  : 'تست پینگ همه سرورها و انتخاب بهترین',
            ),
          ),
        ),
        if (scanningPings) ...[
          const SizedBox(height: 10),
          LinearProgressIndicator(
            value: profiles.isEmpty
                ? 0
                : pingScanCompleted / profiles.length,
          ),
          const SizedBox(height: 4),
          Text(
            '$pingScanCompleted از ${profiles.length} سرور بررسی شد',
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.grey, fontSize: 12),
          ),
        ],
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: busy ? null : onAddLink,
                icon: const Icon(Icons.add_link),
                label: const Text('لینک تکی'),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: FilledButton.icon(
                onPressed: busy ? null : onAddSubscription,
                icon: const Icon(Icons.playlist_add),
                label: const Text('اشتراک'),
              ),
            ),
          ],
        ),
        const SizedBox(height: 18),
        if (profiles.isEmpty)
          const Card(
            child: Padding(
              padding: EdgeInsets.all(22),
              child: Column(
                children: [
                  Icon(Icons.cloud_download_outlined, size: 42, color: red),
                  SizedBox(height: 10),
                  Text('هنوز سروری اضافه نشده است'),
                  SizedBox(height: 5),
                  Text(
                    'از دکمه‌های بالا لینک کانفیگ یا اشتراک را وارد کن.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.grey),
                  ),
                ],
              ),
            ),
          )
        else
          ...orderedIndices.map((index) {
            final profile = profiles[index];
            final selected = index == selectedIndex;
            final measuredPing = pingResults[index];
            final pingLabel = measuredPing == null
                ? 'تست نشده'
                : measuredPing < 0
                    ? 'ناموفق'
                    : '$measuredPing ms';

            return Card(
              margin: const EdgeInsets.only(bottom: 10),
              child: ListTile(
                onTap: () => onSelect(index),
                leading: CircleAvatar(
                  backgroundColor:
                      selected ? red.withValues(alpha: .2) : Colors.white10,
                  child: Icon(
                    selected ? Icons.check_circle : Icons.public,
                    color: selected ? red : Colors.white70,
                  ),
                ),
                title: Text(
                  profile.remark.isEmpty
                      ? 'سرور ${index + 1}'
                      : profile.remark,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                subtitle: Text('${profile.runtimeType} • پینگ: $pingLabel'),
                trailing: IconButton(
                  tooltip: 'تست پینگ',
                  onPressed: busy ? null : () => onPing(index),
                  icon: const Icon(Icons.speed_rounded),
                ),
              ),
            );
          }),
      ],
    );
  }
}

class SettingsPage extends StatelessWidget {
    const SettingsPage({
    super.key,
    required this.initialized,
    required this.error,
    required this.onDiagnostics,
  });

  final bool initialized;
  final String? error;
  final VoidCallback onDiagnostics;

  @override
  Widget build(BuildContext context) => ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const Text(
            'تنظیمات',
            style: TextStyle(fontSize: 26, fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 18),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.language),
                  title: const Text('زبان برنامه'),
                  subtitle: const Text('فارسی'),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.memory),
                  title: const Text('موتور VPN'),
                  subtitle: Text(
                    initialized ? 'آماده به کار' : 'در حال راه‌اندازی یا ناموفق',
                  ),
                  trailing: Icon(
                    initialized ? Icons.check_circle : Icons.warning_amber,
                    color: initialized ? Colors.green : Colors.orange,
                  ),
                ),
                const Divider(height: 1),
                const ListTile(
                  leading: Icon(Icons.info_outline),
                  title: Text('درباره ClickBoX VPN'),
                  subtitle: Text('نسخه آزمایشی موتور اتصال'),
                ),
const Divider(height: 1),
ListTile(
  leading: const Icon(Icons.bug_report, color: red),
  title: const Text('گزارش عیب‌یابی VPN'),
  subtitle: const Text('بررسی مشکل اتصال و اینترنت'),
  trailing: const Icon(Icons.chevron_right),
  onTap: onDiagnostics,
),              ],
            ),
          ),
          if (error != null) ...[
            const SizedBox(height: 12),
            Text(error!, style: const TextStyle(color: Colors.orangeAccent)),
          ],
          const SizedBox(height: 12),
          const Text(
            'وضعیت متصل بودن در برنامه، از رویدادهای موتور VPN دریافت می‌شود. '
            'دسترسی واقعی به اینترنت پس از آزمایش روی دستگاه تأیید خواهد شد.',
            style: TextStyle(color: Colors.grey),
          ),
        ],
      );
}

String _speed(int bytesPerSecond) {
  if (bytesPerSecond < 1024) return '$bytesPerSecond B/s';
  if (bytesPerSecond < 1024 * 1024) {
    return '${(bytesPerSecond / 1024).toStringAsFixed(1)} KB/s';
  }
  return '${(bytesPerSecond / (1024 * 1024)).toStringAsFixed(2)} MB/s';
}

String _bytes(int value) {
  if (value < 1024) return '$value B';
  if (value < 1024 * 1024) return '${(value / 1024).toStringAsFixed(1)} KB';
  if (value < 1024 * 1024 * 1024) {
    return '${(value / (1024 * 1024)).toStringAsFixed(1)} MB';
  }
  return '${(value / (1024 * 1024 * 1024)).toStringAsFixed(2)} GB';
}

String _duration(int seconds) {
  final hours = seconds ~/ 3600;
  final minutes = (seconds % 3600) ~/ 60;
  final secs = seconds % 60;
  if (hours > 0) return '${hours}h ${minutes}m';
  if (minutes > 0) return '${minutes}m ${secs}s';
  return '${secs}s';
}
