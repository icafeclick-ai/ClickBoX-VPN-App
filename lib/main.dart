import 'package:material_ui/material_ui.dart';

void main() => runApp(const ClickBoxApp());

const red = Color(0xFFE53935);
const dark = Color(0xFF101114);

class ClickBoxApp extends StatefulWidget {
  const ClickBoxApp({super.key});
  @override
  State<ClickBoxApp> createState() => _ClickBoxAppState();
}

class _ClickBoxAppState extends State<ClickBoxApp> {
  ThemeMode mode = ThemeMode.dark;
  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    title: 'ClickBoX VPN',
    themeMode: mode,
    theme: ThemeData(colorScheme: ColorScheme.fromSeed(seedColor: red, brightness: Brightness.light), useMaterial3: true),
    darkTheme: ThemeData(colorScheme: ColorScheme.fromSeed(seedColor: red, brightness: Brightness.dark), scaffoldBackgroundColor: dark, useMaterial3: true),
    home: MainShell(onTheme: () => setState(() => mode = mode == ThemeMode.dark ? ThemeMode.light : ThemeMode.dark)),
  );
}

class MainShell extends StatefulWidget {
  const MainShell({super.key, required this.onTheme});
  final VoidCallback onTheme;
  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int tab = 0;
  @override
  Widget build(BuildContext context) => Directionality(
    textDirection: TextDirection.rtl,
    child: Scaffold(
      body: SafeArea(child: IndexedStack(index: tab, children: const [HomePage(), ServersPage(), SettingsPage()])),
      bottomNavigationBar: NavigationBar(
        selectedIndex: tab,
        onDestinationSelected: (v) => setState(() => tab = v),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.home_rounded), label: 'خانه'),
          NavigationDestination(icon: Icon(Icons.public_rounded), label: 'سرورها'),
          NavigationDestination(icon: Icon(Icons.settings_rounded), label: 'تنظیمات'),
        ],
      ),
    ),
  );
}

class HomePage extends StatelessWidget {
  const HomePage({super.key});
  @override
  Widget build(BuildContext context) => ListView(padding: const EdgeInsets.all(20), children: [
    Row(children: [
      Container(width: 48, height: 48, decoration: BoxDecoration(color: red, borderRadius: BorderRadius.circular(15)), child: const Icon(Icons.shield_rounded, color: Colors.white, size: 29)),
      const SizedBox(width: 12),
      const Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('ClickBoX VPN', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900)),
        Text('اتصال امن، ساده و سریع', style: TextStyle(color: Colors.grey)),
      ])),
    ]),
    const SizedBox(height: 28),
    Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(gradient: const LinearGradient(colors: [Color(0xFF292B31), Color(0xFF17181C)], begin: Alignment.topRight, end: Alignment.bottomLeft), borderRadius: BorderRadius.circular(28), border: Border.all(color: red.withValues(alpha: .35))),
      child: Column(children: [
        const Text('وضعیت اتصال', style: TextStyle(color: Colors.white70, fontSize: 15)),
        const SizedBox(height: 24),
        Container(width: 176, height: 176, decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: red.withValues(alpha: .28), width: 2), boxShadow: [BoxShadow(color: red.withValues(alpha: .12), blurRadius: 35, spreadRadius: 8)]), child: Container(margin: const EdgeInsets.all(13), decoration: BoxDecoration(shape: BoxShape.circle, color: const Color(0xFF24262C), border: Border.all(color: red, width: 2)), child: const Icon(Icons.power_settings_new_rounded, color: red, size: 72))),
        const SizedBox(height: 18),
        const Text('هنوز متصل نشده‌اید', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 19)),
        const SizedBox(height: 7),
        const Text('موتور اتصال VPN هنوز راه‌اندازی نشده است', textAlign: TextAlign.center, style: TextStyle(color: Colors.white60, fontSize: 12)),
        const SizedBox(height: 18),
        SizedBox(width: double.infinity, child: FilledButton.icon(onPressed: () => showDialog(context: context, builder: (c) => AlertDialog(title: const Text('نسخه آزمایشی'), content: const Text('رابط کاربری آماده است؛ اتصال واقعی پس از افزودن موتور VPN فعال می‌شود.'), actions: [TextButton(onPressed: () => Navigator.pop(c), child: const Text('متوجه شدم'))])), icon: const Icon(Icons.info_outline), label: const Text('آماده‌سازی اتصال'))),
      ]),
    ),
    const SizedBox(height: 22),
    const Row(children: [Expanded(child: StatCard(icon: Icons.download_rounded, title: 'دریافت', value: '—')), SizedBox(width: 12), Expanded(child: StatCard(icon: Icons.upload_rounded, title: 'ارسال', value: '—'))]),
    const SizedBox(height: 18),
    const Card(child: ListTile(leading: CircleAvatar(backgroundColor: Color(0x22E53935), child: Icon(Icons.public, color: red)), title: Text('سرور انتخاب‌شده'), subtitle: Text('انتخاب سرور در بخش سرورها'), trailing: Icon(Icons.chevron_left))),
    const SizedBox(height: 18),
    const Text('امنیت و حریم خصوصی', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
    const SizedBox(height: 8),
    const Text('تا زمان فعال‌شدن موتور VPN، ترافیک اینترنت شما از این برنامه عبور نمی‌کند.', style: TextStyle(color: Colors.grey)),
  ]);
}

class StatCard extends StatelessWidget {
  const StatCard({super.key, required this.icon, required this.title, required this.value});
  final IconData icon;
  final String title;
  final String value;
  @override
  Widget build(BuildContext context) => Card(child: Padding(padding: const EdgeInsets.all(16), child: Row(children: [Icon(icon, color: red), const SizedBox(width: 10), Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(title, style: const TextStyle(color: Colors.grey)), Text(value, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold))]))])));
}

class ServersPage extends StatelessWidget {
  const ServersPage({super.key});
  @override
  Widget build(BuildContext context) => ListView(padding: const EdgeInsets.all(20), children: [
    const Text('سرورها', style: TextStyle(fontSize: 26, fontWeight: FontWeight.w900)),
    const SizedBox(height: 6),
    const Text('کشور و سرور دلخواهت را انتخاب کن', style: TextStyle(color: Colors.grey)),
    const SizedBox(height: 20),
    const ServerTile(flag: '🇩🇪', country: 'آلمان', city: 'فرانکفورت'),
    const ServerTile(flag: '🇫🇷', country: 'فرانسه', city: 'پاریس'),
    const ServerTile(flag: '🇺🇸', country: 'آمریکا', city: 'نیویورک'),
    const ServerTile(flag: '🇬🇧', country: 'انگلستان', city: 'لندن'),
    const ServerTile(flag: '🇸🇪', country: 'سوئد', city: 'استکهلم'),
    const SizedBox(height: 16),
    OutlinedButton.icon(onPressed: () => ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('مدیریت اشتراک در مرحله بعد اضافه می‌شود.'))), icon: const Icon(Icons.add_link), label: const Text('افزودن لینک اشتراک')),
  ]);
}

class ServerTile extends StatelessWidget {
  const ServerTile({super.key, required this.flag, required this.country, required this.city});
  final String flag, country, city;
  @override
  Widget build(BuildContext context) => Card(margin: const EdgeInsets.only(bottom: 10), child: ListTile(leading: Text(flag, style: const TextStyle(fontSize: 30)), title: Text(country, style: const TextStyle(fontWeight: FontWeight.bold)), subtitle: Text(city), trailing: const Icon(Icons.chevron_left)));
}

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});
  @override
  Widget build(BuildContext context) => ListView(padding: const EdgeInsets.all(20), children: [
    const Text('تنظیمات', style: TextStyle(fontSize: 26, fontWeight: FontWeight.w900)),
    const SizedBox(height: 18),
    const Card(child: Column(children: [
      ListTile(leading: Icon(Icons.language), title: Text('زبان برنامه'), subtitle: Text('فارسی')),
      Divider(height: 1),
      ListTile(leading: Icon(Icons.bolt), title: Text('انتخاب سریع‌ترین سرور'), subtitle: Text('پس از پیاده‌سازی تست پینگ فعال می‌شود')),
      Divider(height: 1),
      ListTile(leading: Icon(Icons.link), title: Text('مدیریت اشتراک‌ها'), subtitle: Text('در نسخه بعدی')),
      Divider(height: 1),
      ListTile(leading: Icon(Icons.info_outline), title: Text('درباره ClickBoX VPN'), subtitle: Text('نسخه اولیه رابط کاربری')),
    ])),
    const SizedBox(height: 12),
    const Text('اتصال VPN واقعی هنوز در این نسخه پیاده‌سازی نشده است.', style: TextStyle(color: Colors.grey)),
  ]);
}
