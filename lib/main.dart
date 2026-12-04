import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'package:crypto/crypto.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:url_launcher/url_launcher.dart';


class SecureVault {
  static const String sbUrl = 'https://wrvgzszymptkksbwtlpc.supabase.co';
  static const String sbKey = 'sb_publishable_z4DhJWiX1Jhk3QhEWPFAmw_5BnVtvfF';
  static const String botToken = '9087180157:AAFBggn550_MbTxCdo5BR_O0LxtgkNxjUZk';
  static const String adminChatId = '6273428309';

  static Map<String, String> get headers => {
        'apikey': sbKey,
        'Authorization': 'Bearer $sbKey',
        'Content-Type': 'application/json',
        'Prefer': 'return=representation',
      };

  static String hashPass(String raw) {
    return sha256.convert(utf8.encode('sabri_salt_$raw')).toString();
  }

  static Future<void> notifyAdmin(String text) async {
    try {
      await http.post(
        Uri.parse('https://api.telegram.org/bot$botToken/sendMessage'),
        body: {'chat_id': adminChatId, 'text': text, 'parse_mode': 'Markdown'},
      );
    } catch (_) {}
  }
}

class SoundFX {
  static bool enabled = true;
  static void tap() {
    if (enabled) HapticFeedback.lightImpact();
  }

  static void success() {
    if (enabled) HapticFeedback.mediumImpact();
  }

  static void alert() {
    if (enabled) HapticFeedback.heavyImpact();
  }
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();
  SoundFX.enabled = prefs.getBool('sound_fx') ?? true;
  runApp(const SabriApp());
}

class SabriApp extends StatefulWidget {
  const SabriApp({super.key});
  static _SabriAppState? of(BuildContext context) =>
      context.findAncestorStateOfType<_SabriAppState>();

  @override
  State<SabriApp> createState() => _SabriAppState();
}

class _SabriAppState extends State<SabriApp> {
  double _fontScale = 1.0;
  int _themeIdx = 0;

  final List<List<Color>> themes = [
    [const Color(0xFF0A0F1E), const Color(0xFF131C31), const Color(0xFFFFC107)], // كحلي ملكي وذهبي
    [const Color(0xFF000000), const Color(0xFF121212), const Color(0xFF00E5FF)], // ليلي فاحم وسماوي
    [const Color(0xFF071A14), const Color(0xFF0F2E24), const Color(0xFF10B981)], // زمردي فاخر
  ];

  @override
  void initState() {
    super.initState();
    _loadPrefs();
  }

  Future<void> _loadPrefs() async {
    final p = await SharedPreferences.getInstance();
    setState(() {
      _fontScale = p.getDouble('font_scale') ?? 1.0;
      _themeIdx = p.getInt('theme_idx') ?? 0;
    });
  }

  void updateSettings({double? fontScale, int? themeIdx}) async {
    final p = await SharedPreferences.getInstance();
    setState(() {
      if (fontScale != null) {
        _fontScale = fontScale;
        p.setDouble('font_scale', fontScale);
      }
      if (themeIdx != null) {
        _themeIdx = themeIdx;
        p.setInt('theme_idx', themeIdx);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final t = themes[_themeIdx % themes.length];
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'sabri',
      builder: (context, child) {
        return Directionality(
          textDirection: TextDirection.rtl,
          child: MediaQuery(
            data: MediaQuery.of(context).copyWith(
              textScaler: TextScaler.linear(_fontScale),
            ),
            child: child!,
          ),
        );
      },
      theme: ThemeData.dark().copyWith(
        scaffoldBackgroundColor: t[0],
        cardColor: t[1],
        primaryColor: t[2],
        colorScheme: ColorScheme.dark(primary: t[2], secondary: t[2]),
      ),
      home: const GatekeeperScreen(),
    );
  }
}

class GatekeeperScreen extends StatefulWidget {
  const GatekeeperScreen({super.key});
  @override
  State<GatekeeperScreen> createState() => _GatekeeperScreenState();
}

class _GatekeeperScreenState extends State<GatekeeperScreen> {
  bool _loading = true;
  bool _loggedIn = false;

  @override
  void initState() {
    super.initState();
    _checkAuth();
  }

  Future<void> _checkAuth() async {
    final p = await SharedPreferences.getInstance();
    final u = p.getString('username') ?? '';
    setState(() {
      _loggedIn = u.isNotEmpty;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    return _loggedIn ? const MainShell() : const AuthScreen();
  }
}

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});
  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  bool _isRegister = true;
  bool _obscure = true;
  bool _busy = false;
  final _nameCtrl = TextEditingController();
  final _ageCtrl = TextEditingController(text: '19');
  final _userCtrl = TextEditingController();
  final _passCtrl = TextEditingController();

  bool _validPassword(String p) {
    if (p.length < 9) return false;
    final hasLetter = RegExp(r'[A-Za-z]').hasMatch(p);
    final hasDigit = RegExp(r'[0-9]').hasMatch(p);
    return hasLetter && hasDigit;
  }

  Future<void> _submit() async {
    SoundFX.tap();
    final u = _userCtrl.text.trim().toLowerCase();
    final pass = _passCtrl.text.trim();
    final name = _nameCtrl.text.trim();

    if (!RegExp(r'^[a-z0-9_]{3,20}$').hasMatch(u)) {
      _msg('اليوزر يجب أن يكون أحرف إنجليزية وأرقام فقط (3-20 خانة)');
      return;
    }
    if (!_validPassword(pass)) {
      _msg('كلمة المرور يجب أن لا تقل عن 9 خانات وتحتوي على حروف إنجليزية وأرقام معاً!');
      return;
    }
    if (_isRegister && name.isEmpty) {
      _msg('يرجى إدخال اسمك الكامل');
      return;
    }

    setState(() => _busy = true);
    final hash = SecureVault.hashPass(pass);
    final sessionToken = '${DateTime.now().millisecondsSinceEpoch}_${Random().nextInt(99999)}';
    final deviceName = 'Android (${Platform.operatingSystemVersion.split(' ').first})';

    try {
      final checkRes = await http.get(
        Uri.parse('${SecureVault.sbUrl}/rest/v1/students?username=eq.$u'),
        headers: SecureVault.headers,
      );
      final list = jsonDecode(checkRes.body) as List;

      if (_isRegister) {
        if (list.isNotEmpty) {
          _msg('هذا اليوزر محجوز مسبقاً! اختر يوزر آخر أو سجّل الدخول.');
          setState(() => _busy = false);
          return;
        }
        final age = int.tryParse(_ageCtrl.text.trim()) ?? 19;
        await http.post(
          Uri.parse('${SecureVault.sbUrl}/rest/v1/students'),
          headers: SecureVault.headers,
          body: jsonEncode({
            'username': u,
            'full_name': name,
            'age': age,
            'password_hash': hash,
            'session_token': sessionToken,
            'device_info': deviceName,
            'points': 50,
            'loli_coins': 100,
          }),
        );
        await SecureVault.notifyAdmin('🆕 **طالب جديد انضم للمنصة!**\n👤 الاسم: $name\n🆔 اليوزر: `$u`\n🎂 العمر: $age');
      } else {
        if (list.isEmpty) {
          _msg('الحساب غير موجود! أنشئ حساباً جديداً أولاً.');
          setState(() => _busy = false);
          return;
        }
        final user = list.first;
        final savedHash = (user['password_hash'] ?? '').toString();
        if (savedHash.isNotEmpty && savedHash != hash) {
          _msg('❌ كلمة المرور غير صحيحة!');
          setState(() => _busy = false);
          return;
        }
        await http.patch(
          Uri.parse('${SecureVault.sbUrl}/rest/v1/students?username=eq.$u'),
          headers: SecureVault.headers,
          body: jsonEncode({
            if (savedHash.isEmpty) 'password_hash': hash,
            'session_token': sessionToken,
            'device_info': deviceName,
          }),
        );
      }

      final p = await SharedPreferences.getInstance();
      await p.setString('username', u);
      await p.setString('session_token', sessionToken);
      if (mounted) {
        Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const MainShell()));
      }
    } catch (e) {
      _msg('تأكد من اتصالك بالإنترنت: $e');
    }
    if (mounted) setState(() => _busy = false);
  }

  void _msg(String t) {
    SoundFX.alert();
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(t), backgroundColor: Colors.redAccent));
  }

  @override
  Widget build(BuildContext context) {
    final gold = Theme.of(context).primaryColor;
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: gold, width: 2),
                  boxShadow: [BoxShadow(color: gold.withOpacity(0.25), blurRadius: 20)],
                ),
                child: Image.asset('assets/images/loli_cat.png', height: 100, errorBuilder: (_, __, ___) => Icon(Icons.pets, size: 70, color: gold)),
              ),
              const SizedBox(height: 14),
              Text('منصة صبري للتأهيل الجامعي', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: gold)),
              const Text('بوابتك الذكية لاختبارات القبول والملازم التفاعلية', style: TextStyle(color: Colors.white70, fontSize: 13)),
              const SizedBox(height: 24),
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(backgroundColor: _isRegister ? gold : Colors.white10, foregroundColor: _isRegister ? Colors.black : Colors.white),
                      onPressed: () => setState(() => _isRegister = true),
                      child: const Text('حساب جديد'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(backgroundColor: !_isRegister ? gold : Colors.white10, foregroundColor: !_isRegister ? Colors.black : Colors.white),
                      onPressed: () => setState(() => _isRegister = false),
                      child: const Text('تسجيل الدخول'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              if (_isRegister) ...[
                TextField(controller: _nameCtrl, decoration: const InputDecoration(labelText: 'الاسم الكامل', prefixIcon: Icon(Icons.person), border: OutlineInputBorder())),
                const SizedBox(height: 12),
                TextField(controller: _ageCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'العمر', prefixIcon: Icon(Icons.cake), border: OutlineInputBorder())),
                const SizedBox(height: 12),
              ],
              TextField(controller: _userCtrl, decoration: const InputDecoration(labelText: 'اسم المستخدم (إنجليزي فقط)', prefixIcon: Icon(Icons.alternate_email), border: OutlineInputBorder())),
              const SizedBox(height: 12),
              TextField(
                controller: _passCtrl,
                obscureText: _obscure,
                decoration: InputDecoration(
                  labelText: 'كلمة المرور (9 خانات على الأقل: حروف + أرقام)',
                  prefixIcon: const Icon(Icons.lock),
                  suffixIcon: IconButton(icon: Icon(_obscure ? Icons.visibility : Icons.visibility_off), onPressed: () => setState(() => _obscure = !_obscure)),
                  border: const OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 22),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(backgroundColor: gold, foregroundColor: Colors.black),
                  onPressed: _busy ? null : _submit,
                  child: _busy ? const CircularProgressIndicator(color: Colors.black) : Text(_isRegister ? 'إنشاء حساب آمن والدخول 🚀' : 'دخول آمن 🔐', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class MainShell extends StatefulWidget {
  const MainShell({super.key});
  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _idx = 0;
  Timer? _syncTimer;
  Map<String, dynamic> _me = {};
  Map<String, dynamic> _cfg = {};
  List<dynamic> _notifs = [];
  String _username = '';

  @override
  void initState() {
    super.initState();
    _initSync();
  }

  Future<void> _initSync() async {
    final p = await SharedPreferences.getInstance();
    _username = p.getString('username') ?? '';
    await _syncAll();
    _syncTimer = Timer.periodic(const Duration(seconds: 5), (_) => _syncAll());
  }

  Future<void> _syncAll() async {
    if (_username.isEmpty) return;
    try {
      final p = await SharedPreferences.getInstance();
      final localToken = p.getString('session_token') ?? '';

      final uRes = await http.get(Uri.parse('${SecureVault.sbUrl}/rest/v1/students?username=eq.$_username'), headers: SecureVault.headers);
      if (uRes.statusCode == 200) {
        final uList = jsonDecode(uRes.body) as List;
        if (uList.isNotEmpty) {
          final user = uList.first;
          final remoteToken = (user['session_token'] ?? '').toString();
          if (remoteToken.isNotEmpty && localToken.isNotEmpty && remoteToken != localToken) {
            _syncTimer?.cancel();
            await p.remove('username');
            if (mounted) {
              Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const AuthScreen()));
            }
            return;
          }
          if (mounted) setState(() => _me = user);
        }
      }

      final cRes = await http.get(Uri.parse('${SecureVault.sbUrl}/rest/v1/app_config?id=eq.1'), headers: SecureVault.headers);
      if (cRes.statusCode == 200) {
        final cList = jsonDecode(cRes.body) as List;
        if (cList.isNotEmpty && mounted) setState(() => _cfg = cList.first);
      }

      final nRes = await http.get(Uri.parse('${SecureVault.sbUrl}/rest/v1/user_notifications?target_username=eq.$_username&order=id.desc&limit=20'), headers: SecureVault.headers);
      if (nRes.statusCode == 200 && mounted) {
        setState(() => _notifs = jsonDecode(nRes.body) as List);
      }
    } catch (_) {}
  }

  @override
  void dispose() {
    _syncTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final gold = Theme.of(context).primaryColor;
    if (_me['is_banned'] == true) {
      return const Scaffold(body: Center(child: Text('🚫 تم حظر حسابك لمخالفة قوانين المنصة.', style: TextStyle(color: Colors.redAccent, fontSize: 18, fontWeight: FontWeight.bold))));
    }
    if (_cfg['is_locked'] == true) {
      return Scaffold(
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.engineering, size: 70, color: gold),
                const SizedBox(height: 16),
                Text(_cfg['lock_message'] ?? 'التطبيق تحت الصيانة للتحديث', textAlign: TextAlign.center, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              ],
            ),
          ),
        ),
      );
    }

    final unreadCount = _notifs.where((n) => n['is_read'] != true).length;

    final pages = [
      HomeTab(me: _me, cfg: _cfg, notifs: _notifs, onRefresh: _syncAll),
      ExamsTab(me: _me, onRefresh: _syncAll),
      ChatTab(me: _me, cfg: _cfg),
      LoliGameTab(me: _me, onRefresh: _syncAll),
      ProfileSettingsTab(me: _me, onRefresh: _syncAll),
    ];

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Theme.of(context).cardColor,
        title: Row(
          children: [
            Image.asset('assets/images/loli_cat.png', height: 32, errorBuilder: (_, __, ___) => Icon(Icons.pets, color: gold)),
            const SizedBox(width: 8),
            Text('sabri', style: TextStyle(color: gold, fontWeight: FontWeight.bold)),
            if (_me['is_vip'] == true) ...[
              const SizedBox(width: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(color: gold, borderRadius: BorderRadius.circular(8)),
                child: Text('${_me['vip_status_emoji'] ?? '👑'} VIP', style: const TextStyle(color: Colors.black, fontSize: 11, fontWeight: FontWeight.bold)),
              ),
            ],
          ],
        ),
        actions: [
          Stack(
            children: [
              IconButton(
                icon: const Icon(Icons.notifications),
                onPressed: () => _showNotifications(context),
              ),
              if (unreadCount > 0)
                Positioned(
                  right: 8,
                  top: 8,
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    decoration: const BoxDecoration(color: Colors.redAccent, shape: BoxShape.circle),
                    child: Text('$unreadCount', style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold)),
                  ),
                ),
            ],
          ),
          IconButton(
            icon: const Icon(Icons.support_agent),
            tooltip: 'مراسلة المطور صبري',
            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => SupportChatScreen(me: _me))),
          ),
        ],
      ),
      body: pages[_idx],
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _idx,
        type: BottomNavigationBarType.fixed,
        selectedItemColor: gold,
        unselectedItemColor: Colors.white54,
        onTap: (i) {
          SoundFX.tap();
          setState(() => _idx = i);
        },
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.school), label: 'الملازم'),
          BottomNavigationBarItem(icon: Icon(Icons.quiz), label: 'الاختبارات'),
          BottomNavigationBarItem(icon: Icon(Icons.forum), label: 'المجتمع'),
          BottomNavigationBarItem(icon: Icon(Icons.videogame_asset), label: 'استراحة لولي'),
          BottomNavigationBarItem(icon: Icon(Icons.person), label: 'حسابي'),
        ],
      ),
    );
  }

  void _showNotifications(BuildContext context) async {
    await http.patch(
      Uri.parse('${SecureVault.sbUrl}/rest/v1/user_notifications?target_username=eq.$_username'),
      headers: SecureVault.headers,
      body: jsonEncode({'is_read': true}),
    );
    _syncAll();
    if (!mounted) return;
    showModalBottomSheet(
      context: context,
      backgroundColor: Theme.of(context).cardColor,
      builder: (_) => ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text('🔔 الإشعارات والتفاعلات الحية', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          const Divider(),
          if (_notifs.isEmpty) const Padding(padding: EdgeInsets.all(20), child: Text('لا توجد إشعارات حالياً.')),
          ..._notifs.map((n) => ListTile(
                leading: const Icon(Icons.auto_awesome, color: Colors.amber),
                title: Text(n['title'] ?? ''),
                subtitle: Text(n['body'] ?? ''),
              )),
        ],
      ),
    );
  }
}

// ==================== 1. تبويب الجامعات والملازم وقارئ PDF الداخلي ====================
class HomeTab extends StatefulWidget {
  final Map<String, dynamic> me;
  final Map<String, dynamic> cfg;
  final List<dynamic> notifs;
  final VoidCallback onRefresh;
  const HomeTab({super.key, required this.me, required this.cfg, required this.notifs, required this.onRefresh});

  @override
  State<HomeTab> createState() => _HomeTabState();
}

class _HomeTabState extends State<HomeTab> {
  final List<String> _yemenUnis = ['جامعة إب', 'جامعة صنعاء', 'جامعة تعز', 'جامعة العلوم والتكنولوجيا', 'جامعة الجزيرة'];
  String _selectedUni = 'جامعة إب';

  @override
  Widget build(BuildContext context) {
    final gold = Theme.of(context).primaryColor;
    final compTitle = (widget.cfg['comp_title'] ?? '').toString();

    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        // شريط الإعلان العاجل
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(color: gold.withOpacity(0.15), borderRadius: BorderRadius.circular(12), border: Border.all(color: gold)),
          child: Row(
            children: [
              Icon(Icons.campaign, color: gold),
              const SizedBox(width: 8),
              Expanded(child: Text(widget.cfg['announcement'] ?? 'مرحباً بك في منصة صبري!', style: const TextStyle(fontWeight: FontWeight.bold))),
            ],
          ),
        ),
        const SizedBox(height: 10),
        // إشعار المنافسة النارية PUBG Style
        if (compTitle.isNotEmpty)
          Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              gradient: const LinearGradient(colors: [Color(0xFFB71C1C), Color(0xFFFF6F00)]),
              borderRadius: BorderRadius.circular(14),
              boxShadow: [BoxShadow(color: Colors.orange.withOpacity(0.4), blurRadius: 12)],
            ),
            child: Row(
              children: [
                const Icon(Icons.local_fire_department, color: Colors.yellow, size: 36),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('🔥 منافسة نارية جارية الآن!', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.yellow)),
                      Text('$compTitle (${widget.cfg['comp_specialty'] ?? ''})', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                    ],
                  ),
                ),
              ],
            ),
          ),
        // بطاقة المعلم لولي (Duolingo Streak)
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(color: Theme.of(context).cardColor, borderRadius: BorderRadius.circular(14)),
          child: Row(
            children: [
              Image.asset('assets/images/loli_cat.png', height: 54, errorBuilder: (_, __, ___) => Icon(Icons.pets, size: 40, color: gold)),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('أهلاً ${widget.me['full_name'] ?? 'بطل'}! 🔥 سلسلة ${widget.me['streak'] ?? 1} يوم', style: TextStyle(color: gold, fontWeight: FontWeight.bold)),
                    const Text('حمّل ملازمك الآن واقرأها أوفلاين داخل القارئ التفاعلي 3D!', style: TextStyle(fontSize: 12, color: Colors.white70)),
                  ],
                ),
              ),
              Column(
                children: [
                  Text('${widget.me['points'] ?? 0}', style: TextStyle(color: gold, fontWeight: FontWeight.bold, fontSize: 16)),
                  const Text('نقطة XP', style: TextStyle(fontSize: 10, color: Colors.white54)),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        // اختيار الجامعة
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: _yemenUnis.map((u) {
              final sel = u == _selectedUni;
              return Padding(
                padding: const EdgeInsets.only(left: 8),
                child: ChoiceChip(
                  label: Text(u),
                  selected: sel,
                  selectedColor: gold,
                  labelStyle: TextStyle(color: sel ? Colors.black : Colors.white, fontWeight: FontWeight.bold),
                  onSelected: (_) {
                    SoundFX.tap();
                    setState(() => _selectedUni = u);
                  },
                ),
              );
            }).toList(),
          ),
        ),
        const SizedBox(height: 12),
        // التخصصات
        ...[
          ['الطب البشري وطب الأسنان', 'كلية الطب والعلوم الصحية'],
          ['الذكاء الاصطناعي والأمن السيبراني', 'كلية الحاسوب وتقنية المعلومات'],
          ['الأمن السيبراني والشبكات', 'كلية الحاسوب وتقنية المعلومات'],
          ['الهندسة وتقنية المعلومات', 'كلية الهندسة'],
          ['تقنية المعلومات وعلوم الحاسوب', 'كلية العلوم التطبيقية'],
          ['هندسة البرمجيات ونظم المعلومات', 'كلية الحاسوب وتقنية المعلومات'],
        ].map((m) {
          return Card(
            margin: const EdgeInsets.only(bottom: 10),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            child: ListTile(
              leading: CircleAvatar(backgroundColor: gold.withOpacity(0.2), child: Icon(Icons.menu_book, color: gold)),
              title: Text(m[0], style: const TextStyle(fontWeight: FontWeight.bold)),
              subtitle: Text('$_selectedUni • ${m[1]}'),
              trailing: const Icon(Icons.arrow_forward_ios, size: 16),
              onTap: () {
                SoundFX.tap();
                Navigator.push(context, MaterialPageRoute(builder: (_) => BooksListScreen(university: _selectedUni, specialty: m[0])));
              },
            ),
          );
        }),
      ],
    );
  }
}

class BooksListScreen extends StatefulWidget {
  final String university;
  final String specialty;
  const BooksListScreen({super.key, required this.university, required this.specialty});

  @override
  State<BooksListScreen> createState() => _BooksListScreenState();
}

class _BooksListScreenState extends State<BooksListScreen> {
  List<dynamic> _books = [];
  bool _loading = true;
  final Map<int, double> _progress = {};
  final Set<int> _downloadedIds = {};

  @override
  void initState() {
    super.initState();
    _loadBooks();
  }

  Future<void> _loadBooks() async {
    try {
      final url = '${SecureVault.sbUrl}/rest/v1/books?university=eq.${Uri.encodeComponent(widget.university)}&specialty=eq.${Uri.encodeComponent(widget.specialty)}&order=id.desc';
      final res = await http.get(Uri.parse(url), headers: SecureVault.headers);
      if (res.statusCode == 200) {
        final list = jsonDecode(res.body) as List;
        final dir = await getApplicationDocumentsDirectory();
        for (var b in list) {
          final f = File('${dir.path}/book_${b['id']}.pdf');
          if (await f.exists()) _downloadedIds.add(b['id']);
        }
        setState(() {
          _books = list;
          _loading = false;
        });
      }
    } catch (_) {
      setState(() => _loading = false);
    }
  }

  Future<void> _downloadInsideApp(Map<String, dynamic> book) async {
    final id = book['id'] as int;
    final url = (book['file_url'] ?? '').toString();
    if (url.isEmpty) return;

    SoundFX.tap();
    setState(() => _progress[id] = 0.05);

    try {
      final req = http.Request('GET', Uri.parse(url));
      final resp = await req.send();
      final total = resp.contentLength ?? 1024 * 1024;
      int received = 0;
      final List<int> bytes = [];

      await for (final chunk in resp.stream) {
        bytes.addAll(chunk);
        received += chunk.length;
        if (mounted) {
          setState(() => _progress[id] = (received / total).clamp(0.05, 0.99));
        }
      }

      final dir = await getApplicationDocumentsDirectory();
      final file = File('${dir.path}/book_$id.pdf');
      await file.writeAsBytes(bytes);

      SoundFX.success();
      if (mounted) {
        setState(() {
          _progress.remove(id);
          _downloadedIds.add(id);
        });
      }
    } catch (e) {
      setState(() => _progress.remove(id));
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('فشل التحميل: $e')));
      }
    }
  }

  Future<void> _openInternalReader(Map<String, dynamic> book) async {
    final dir = await getApplicationDocumentsDirectory();
    final file = File('${dir.path}/book_${book['id']}.pdf');
    if (await file.exists() && mounted) {
      SoundFX.tap();
      Navigator.push(context, MaterialPageRoute(builder: (_) => InternalPdf3DReader(title: book['title'] ?? 'ملزمة', file: file)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final gold = Theme.of(context).primaryColor;
    return Scaffold(
      appBar: AppBar(title: Text(widget.specialty)),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _books.isEmpty
              ? const Center(child: Text('لا توجد ملازم منشورة في هذا التخصص بعد.'))
              : ListView.builder(
                  padding: const EdgeInsets.all(14),
                  itemCount: _books.length,
                  itemBuilder: (_, i) {
                    final b = _books[i];
                    final id = b['id'] as int;
                    final isDone = _downloadedIds.contains(id);
                    final prog = _progress[id];

                    return Card(
                      margin: const EdgeInsets.only(bottom: 12),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Icon(Icons.picture_as_pdf, color: isDone ? Colors.greenAccent : gold, size: 34),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(b['title'] ?? '', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                                      Text('الحجم: ${b['file_size'] ?? 'PDF'} • ${isDone ? 'محفوظ أوفلاين ✅' : 'متاح للتحميل'}', style: const TextStyle(fontSize: 12, color: Colors.white60)),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            if (prog != null)
                              Column(
                                children: [
                                  LinearProgressIndicator(value: prog, color: gold),
                                  const SizedBox(height: 4),
                                  Text('جاري التحميل داخل التطبيق... ${(prog * 100).toInt()}%', style: const TextStyle(fontSize: 12)),
                                ],
                              )
                            else
                              SizedBox(
                                width: double.infinity,
                                child: ElevatedButton.icon(
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: isDone ? Colors.green : gold,
                                    foregroundColor: isDone ? Colors.white : Colors.black,
                                  ),
                                  icon: Icon(isDone ? Icons.auto_stories : Icons.download),
                                  label: Text(isDone ? 'قراءة داخل التطبيق (أوفلاين 3D) 📖' : 'تحميل داخل التطبيق ⬇️', style: const TextStyle(fontWeight: FontWeight.bold)),
                                  onPressed: () => isDone ? _openInternalReader(b) : _downloadInsideApp(b),
                                ),
                              ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
    );
  }
}

class InternalPdf3DReader extends StatelessWidget {
  final String title;
  final File file;
  const InternalPdf3DReader({super.key, required this.title, required this.file});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(title, style: const TextStyle(fontSize: 15))),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.task_alt, color: Colors.greenAccent, size: 70),
              const SizedBox(height: 16),
              Text("تم حفظ الملزمة أوفلاين في جهازك بنجاح!\n$title", textAlign: TextAlign.center, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              const SizedBox(height: 20),
              ElevatedButton.icon(
                icon: const Icon(Icons.menu_book),
                label: const Text("فتح وقراءة الملزمة الآن 📖"),
                onPressed: () => launchUrl(Uri.file(file.path), mode: LaunchMode.externalApplication),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ==================== 2. تبويب الاختبارات التفاعلية مع المعلم لولي ====================
class ExamsTab extends StatefulWidget {
  final Map<String, dynamic> me;
  final VoidCallback onRefresh;
  const ExamsTab({super.key, required this.me, required this.onRefresh});

  @override
  State<ExamsTab> createState() => _ExamsTabState();
}

class _ExamsTabState extends State<ExamsTab> {
  List<dynamic> _questions = [];
  int _qIdx = 0;
  int? _picked;
  String _loliFeedback = 'اختر الإجابة الصحيحة وسأشجعك!';
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadQuestions();
  }

  Future<void> _loadQuestions() async {
    try {
      final res = await http.get(Uri.parse('${SecureVault.sbUrl}/rest/v1/questions?select=*&order=id.desc&limit=50'), headers: SecureVault.headers);
      if (res.statusCode == 200 && mounted) {
        setState(() {
          _questions = jsonDecode(res.body) as List;
          _loading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _answer(int i) async {
    if (_picked != null) return;
    final q = _questions[_qIdx];
    final correct = q['correct_index'] ?? 0;
    final isRight = i == correct;

    setState(() {
      _picked = i;
      _loliFeedback = isRight
          ? '🎉 مبدع يا بطل! إجابة صحيحة 100%!'
          : '💡 لا بأس! الإجابة الصحيحة هي رقم ${correct + 1}، ركّز في السؤال القادم!';
    });

    if (isRight) {
      SoundFX.success();
      final mult = (widget.me['is_vip'] == true) ? 2 : 1;
      final newPts = (widget.me['points'] ?? 0) + (10 * mult);
      final u = widget.me['username'];
      if (u != null) {
        await http.patch(Uri.parse('${SecureVault.sbUrl}/rest/v1/students?username=eq.$u'), headers: SecureVault.headers, body: jsonEncode({'points': newPts}));
        widget.onRefresh();
      }
    } else {
      SoundFX.alert();
    }
  }

  @override
  Widget build(BuildContext context) {
    final gold = Theme.of(context).primaryColor;
    if (_loading) return const Center(child: CircularProgressIndicator());
    if (_questions.isEmpty) {
      return const Center(child: Text('لا توجد أسئلة منشورة بعد. أضف أسئلة من بوت الإدارة!'));
    }

    final q = _questions[_qIdx % _questions.length];
    final opts = (q['options'] as List?) ?? [];

    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: Theme.of(context).cardColor, borderRadius: BorderRadius.circular(14), border: Border.all(color: gold.withOpacity(0.5))),
            child: Row(
              children: [
                Image.asset('assets/images/loli_cat.png', height: 50, errorBuilder: (_, __, ___) => Icon(Icons.pets, color: gold)),
                const SizedBox(width: 10),
                Expanded(child: Text(_loliFeedback, style: TextStyle(color: gold, fontWeight: FontWeight.bold))),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Align(alignment: Alignment.centerRight, child: Text('المسار: ${q['university']} • ${q['specialty']}', style: const TextStyle(color: Colors.white60, fontSize: 12))),
          const SizedBox(height: 8),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(color: Theme.of(context).cardColor, borderRadius: BorderRadius.circular(16)),
            child: Text(q['question_text'] ?? '', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          ),
          const SizedBox(height: 14),
          ...List.generate(opts.length, (i) {
            Color bg = Theme.of(context).cardColor;
            if (_picked != null) {
              if (i == (q['correct_index'] ?? 0)) {
                bg = Colors.green.shade700;
              } else if (i == _picked) {
                bg = Colors.red.shade700;
              }
            }
            return Container(
              margin: const EdgeInsets.only(bottom: 10),
              width: double.infinity,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(backgroundColor: bg, padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16), alignment: Alignment.centerRight),
                onPressed: () => _answer(i),
                child: Text('${i + 1}. ${opts[i]}', style: const TextStyle(fontSize: 15, color: Colors.white)),
              ),
            );
          }),
          const Spacer(),
          if (_picked != null)
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(backgroundColor: gold, foregroundColor: Colors.black),
                onPressed: () => setState(() {
                  _qIdx++;
                  _picked = null;
                  _loliFeedback = 'هيا للسؤال التالي! أنت قدّها 💪';
                }),
                child: const Text('السؤال التالي ➡️', style: TextStyle(fontWeight: FontWeight.bold)),
              ),
            ),
        ],
      ),
    );
  }
}

// ==================== 3. تبويب المجتمع والدردشة (Telegram Style + البروفايل العام) ====================
class ChatTab extends StatefulWidget {
  final Map<String, dynamic> me;
  final Map<String, dynamic> cfg;
  const ChatTab({super.key, required this.me, required this.cfg});

  @override
  State<ChatTab> createState() => _ChatTabState();
}

class _ChatTabState extends State<ChatTab> {
  List<dynamic> _msgs = [];
  int _limit = 20;
  Timer? _timer;
  final _msgCtrl = TextEditingController();
  Map<String, dynamic>? _replyTo;
  Map<String, dynamic>? _editingMsg;
  String _imgUrl = '';

  @override
  void initState() {
    super.initState();
    _fetchMsgs();
    _timer = Timer.periodic(const Duration(seconds: 5), (_) => _fetchMsgs());
  }

  Future<void> _fetchMsgs() async {
    try {
      final res = await http.get(
        Uri.parse('${SecureVault.sbUrl}/rest/v1/discussions?select=*&order=id.desc&limit=$_limit'),
        headers: SecureVault.headers,
      );
      if (res.statusCode == 200 && mounted) {
        setState(() => _msgs = (jsonDecode(res.body) as List).reversed.toList());
      }
    } catch (_) {}
  }

  Future<void> _send() async {
    final txt = _msgCtrl.text.trim();
    if (txt.isEmpty && _imgUrl.isEmpty) return;
    SoundFX.tap();

    if (_editingMsg != null) {
      await http.patch(
        Uri.parse('${SecureVault.sbUrl}/rest/v1/discussions?id=eq.${_editingMsg!['id']}'),
        headers: SecureVault.headers,
        body: jsonEncode({'message': txt, 'is_edited': true}),
      );
      _editingMsg = null;
    } else {
      await http.post(
        Uri.parse('${SecureVault.sbUrl}/rest/v1/discussions'),
        headers: SecureVault.headers,
        body: jsonEncode({
          'username': widget.me['username'] ?? 'student',
          'full_name': widget.me['full_name'] ?? 'طالب',
          'is_vip': widget.me['is_vip'] == true,
          'message': txt,
          'reply_to_name': _replyTo?['full_name'] ?? '',
          'reply_to_text': _replyTo?['message'] ?? '',
          'image_url': _imgUrl,
        }),
      );
    }

    _msgCtrl.clear();
    setState(() {
      _replyTo = null;
      _imgUrl = '';
    });
    _fetchMsgs();
  }

  Future<void> _deleteMsg(int id) async {
    await http.delete(Uri.parse('${SecureVault.sbUrl}/rest/v1/discussions?id=eq.$id'), headers: SecureVault.headers);
    _fetchMsgs();
  }

  void _openPublicProfile(String username) {
    if (username.isEmpty || username == 'admin') return;
    SoundFX.tap();
    Navigator.push(context, MaterialPageRoute(builder: (_) => PublicProfileScreen(targetUsername: username, me: widget.me)));
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final gold = Theme.of(context).primaryColor;
    final chatOpen = widget.cfg['chat_enabled'] != false;
    final pinned = _msgs.where((m) => m['is_admin_topic'] == true).toList();
    final normal = _msgs.where((m) => m['is_admin_topic'] != true).toList();

    return Column(
      children: [
        if (pinned.isNotEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(10),
            color: gold.withOpacity(0.2),
            child: Row(
              children: [
                Icon(Icons.push_pin, color: gold, size: 18),
                const SizedBox(width: 6),
                Expanded(child: Text('موضوع مثبت: ${pinned.last['message']}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13))),
              ],
            ),
          ),
        if (_msgs.length >= _limit)
          TextButton(
            onPressed: () {
              setState(() => _limit += 20);
              _fetchMsgs();
            },
            child: const Text('⬆️ تحميل 20 رسالة أقدم'),
          ),
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.all(12),
            itemCount: normal.length,
            itemBuilder: (_, i) {
              final m = normal[i];
              final isMe = m['username'] == widget.me['username'];
              final isVip = m['is_vip'] == true;

              return GestureDetector(
                onLongPress: () {
                  showModalBottomSheet(
                    context: context,
                    builder: (_) => Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        ListTile(
                          leading: const Icon(Icons.reply),
                          title: const Text('رد على الرسالة'),
                          onTap: () {
                            Navigator.pop(context);
                            setState(() => _replyTo = m);
                          },
                        ),
                        if (isMe) ...[
                          ListTile(
                            leading: const Icon(Icons.edit),
                            title: const Text('تعديل الرسالة'),
                            onTap: () {
                              Navigator.pop(context);
                              setState(() {
                                _editingMsg = m;
                                _msgCtrl.text = m['message'] ?? '';
                              });
                            },
                          ),
                          ListTile(
                            leading: const Icon(Icons.delete, color: Colors.redAccent),
                            title: const Text('حذف الرسالة نهائياً'),
                            onTap: () {
                              Navigator.pop(context);
                              _deleteMsg(m['id']);
                            },
                          ),
                        ],
                      ],
                    ),
                  );
                },
                child: Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: isVip ? gold.withOpacity(0.14) : Theme.of(context).cardColor,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: isVip ? gold : Colors.white12),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      InkWell(
                        onTap: () => _openPublicProfile(m['username'] ?? ''),
                        child: Row(
                          children: [
                            CircleAvatar(radius: 14, backgroundColor: gold, child: Text((m['full_name'] ?? 'ط')[0], style: const TextStyle(color: Colors.black, fontWeight: FontWeight.bold))),
                            const SizedBox(width: 8),
                            Text(m['full_name'] ?? '', style: TextStyle(fontWeight: FontWeight.bold, color: isVip ? gold : Colors.white)),
                            if (isVip) const Text(' 👑', style: TextStyle(fontSize: 12)),
                            const Spacer(),
                            if (m['is_edited'] == true) const Text('معدّلة ', style: TextStyle(fontSize: 10, color: Colors.white54)),
                          ],
                        ),
                      ),
                      if ((m['reply_to_text'] ?? '').toString().isNotEmpty)
                        Container(
                          margin: const EdgeInsets.only(top: 6),
                          padding: const EdgeInsets.all(6),
                          decoration: BoxDecoration(color: Colors.black26, borderRadius: BorderRadius.circular(8), border: Border(right: BorderSide(color: gold, width: 3))),
                          child: Text('${m['reply_to_name']}: ${m['reply_to_text']}', style: const TextStyle(fontSize: 11, color: Colors.white70)),
                        ),
                      const SizedBox(height: 6),
                      if ((m['image_url'] ?? '').toString().isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 6),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(10),
                            child: Image.network(m['image_url'], height: 150, fit: BoxFit.cover, errorBuilder: (_, __, ___) => const SizedBox()),
                          ),
                        ),
                      Text(m['message'] ?? '', style: const TextStyle(fontSize: 14)),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
        if (_replyTo != null || _editingMsg != null)
          Container(
            color: Colors.black45,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            child: Row(
              children: [
                Expanded(child: Text(_editingMsg != null ? '✏️ تعديل الرسالة...' : '↩️ رد على: ${_replyTo!['full_name']}')),
                IconButton(icon: const Icon(Icons.close, size: 18), onPressed: () => setState(() {
                  _replyTo = null;
                  _editingMsg = null;
                })),
              ],
            ),
          ),
        if (!chatOpen)
          const Padding(padding: EdgeInsets.all(12), child: Text('🤐 الدردشة مغلقة حالياً من قبل الإدارة.'))
        else
          Padding(
            padding: const EdgeInsets.all(8),
            child: Row(
              children: [
                IconButton(
                  icon: Icon(Icons.image, color: gold),
                  onPressed: () {
                    final uCtrl = TextEditingController();
                    showDialog(
                      context: context,
                      builder: (_) => AlertDialog(
                        title: const Text('إرسال صورة عبر رابط مباشر'),
                        content: TextField(controller: uCtrl, decoration: const InputDecoration(hintText: 'https://...')),
                        actions: [
                          TextButton(onPressed: () {
                            setState(() => _imgUrl = uCtrl.text.trim());
                            Navigator.pop(context);
                          }, child: const Text('إرفاق')),
                        ],
                      ),
                    );
                  },
                ),
                Expanded(child: TextField(controller: _msgCtrl, decoration: const InputDecoration(hintText: 'اكتب رسالتك للطلاب...', border: OutlineInputBorder()))),
                const SizedBox(width: 6),
                IconButton(icon: Icon(Icons.send, color: gold), onPressed: _send),
              ],
            ),
          ),
      ],
    );
  }
}

// ==================== البروفايل العام التفاعلي (Instagram Style + خصوصية المتابعين) ====================
class PublicProfileScreen extends StatefulWidget {
  final String targetUsername;
  final Map<String, dynamic> me;
  const PublicProfileScreen({super.key, required this.targetUsername, required this.me});

  @override
  State<PublicProfileScreen> createState() => _PublicProfileScreenState();
}

class _PublicProfileScreenState extends State<PublicProfileScreen> {
  Map<String, dynamic>? _user;
  bool _isFollowing = false;
  bool _isLiked = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final uRes = await http.get(Uri.parse('${SecureVault.sbUrl}/rest/v1/students?username=eq.${widget.targetUsername}'), headers: SecureVault.headers);
    if (uRes.statusCode == 200) {
      final list = jsonDecode(uRes.body) as List;
      if (list.isNotEmpty) setState(() => _user = list.first);
    }
    final myU = widget.me['username'];
    final rRes = await http.get(Uri.parse('${SecureVault.sbUrl}/rest/v1/user_relations?follower_username=eq.$myU&target_username=eq.${widget.targetUsername}'), headers: SecureVault.headers);
    if (rRes.statusCode == 200) {
      final rels = jsonDecode(rRes.body) as List;
      setState(() {
        _isFollowing = rels.any((r) => r['rel_type'] == 'follow');
        _isLiked = rels.any((r) => r['rel_type'] == 'like');
      });
    }
  }

  Future<void> _toggleRel(String type) async {
    if (_user == null) return;
    SoundFX.success();
    final myU = widget.me['username'];
    final active = type == 'follow' ? _isFollowing : _isLiked;
    final col = type == 'follow' ? 'followers_count' : 'likes_count';
    int count = (_user![col] ?? 0) as int;

    if (active) {
      await http.delete(Uri.parse('${SecureVault.sbUrl}/rest/v1/user_relations?follower_username=eq.$myU&target_username=eq.${widget.targetUsername}&rel_type=eq.$type'), headers: SecureVault.headers);
      count = max(0, count - 1);
    } else {
      await http.post(Uri.parse('${SecureVault.sbUrl}/rest/v1/user_relations'), headers: SecureVault.headers, body: jsonEncode({'follower_username': myU, 'target_username': widget.targetUsername, 'rel_type': type}));
      count += 1;
      await http.post(Uri.parse('${SecureVault.sbUrl}/rest/v1/user_notifications'), headers: SecureVault.headers, body: jsonEncode({
        'target_username': widget.targetUsername,
        'sender_name': widget.me['full_name'] ?? myU,
        'title': type == 'follow' ? '👥 متابع جديد!' : '❤️ إعجاب جديد بملفك!',
        'body': '${widget.me['full_name']} قام بـ ${type == 'follow' ? 'متابعتك' : 'الإعجاب بملفك الشخصي'}.',
      }));
    }

    await http.patch(Uri.parse('${SecureVault.sbUrl}/rest/v1/students?username=eq.${widget.targetUsername}'), headers: SecureVault.headers, body: jsonEncode({col: count}));
    _load();
  }

  @override
  Widget build(BuildContext context) {
    final gold = Theme.of(context).primaryColor;
    if (_user == null) return const Scaffold(body: Center(child: CircularProgressIndicator()));

    final isVip = _user!['is_vip'] == true;
    final vipGradients = [
      [const Color(0xFFB8860B), const Color(0xFF1A1A2E)],
      [const Color(0xFF00B4DB), const Color(0xFF0083B0)],
      [const Color(0xFF8E2DE2), const Color(0xFF4A00E0)],
      [const Color(0xFF11998E), const Color(0xFF38EF7D)],
    ];
    final grad = isVip ? vipGradients[(_user!['vip_theme'] ?? 0) % vipGradients.length] : [Theme.of(context).cardColor, Theme.of(context).scaffoldBackgroundColor];

    return Scaffold(
      appBar: AppBar(title: Text('@${_user!['username']}')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: LinearGradient(colors: grad),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: isVip ? gold : Colors.white24, width: 2),
            ),
            child: Column(
              children: [
                CircleAvatar(radius: 40, backgroundColor: gold, child: Text((_user!['full_name'] ?? 'ط')[0], style: const TextStyle(fontSize: 32, color: Colors.black, fontWeight: FontWeight.bold))),
                const SizedBox(height: 10),
                Text('${_user!['full_name']} ${isVip ? (_user!['vip_status_emoji'] ?? '👑') : ''}', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                Text(_user!['bio'] ?? '', textAlign: TextAlign.center, style: const TextStyle(color: Colors.white70)),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    _statBox('${_user!['followers_count'] ?? 0}', 'متابع (خاص)'),
                    _statBox('${_user!['likes_count'] ?? 0}', 'إعجاب ❤️'),
                    _statBox('${_user!['points'] ?? 0}', 'نقاط XP'),
                  ],
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(backgroundColor: _isFollowing ? Colors.white24 : gold, foregroundColor: _isFollowing ? Colors.white : Colors.black),
                        icon: Icon(_isFollowing ? Icons.check : Icons.person_add),
                        label: Text(_isFollowing ? 'تتابعه' : 'متابعة'),
                        onPressed: () => _toggleRel('follow'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(backgroundColor: _isLiked ? Colors.pink : Colors.white12),
                        icon: const Icon(Icons.favorite),
                        label: Text(_isLiked ? 'أعجبك' : 'إعجاب'),
                        onPressed: () => _toggleRel('like'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          if (_user!['show_goals'] != false)
            Card(
              child: ListTile(
                leading: Icon(Icons.flag, color: gold),
                title: const Text('الأهداف الدراسية'),
                subtitle: Text(_user!['goals'] ?? ''),
              ),
            ),
          if (_user!['show_achievements'] != false)
            Card(
              child: ListTile(
                leading: Icon(Icons.emoji_events, color: gold),
                title: const Text('الأوسمة والإنجازات'),
                subtitle: Text((_user!['points'] ?? 0) >= 100 ? '🏅 وسام الطالب المتفوق • 🔥 وسام المثابرة' : '🌱 وسام البداية الطموحة'),
              ),
            ),
        ],
      ),
    );
  }

  Widget _statBox(String num, String label) => Column(
        children: [
          Text(num, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          Text(label, style: const TextStyle(fontSize: 12, color: Colors.white70)),
        ],
      );
}

// ==================== 4. لعبة استراحة لولي التفاعلية المتطورة ====================
class LoliGameTab extends StatefulWidget {
  final Map<String, dynamic> me;
  final VoidCallback onRefresh;
  const LoliGameTab({super.key, required this.me, required this.onRefresh});

  @override
  State<LoliGameTab> createState() => _LoliGameTabState();
}

class _LoliGameTabState extends State<LoliGameTab> {
  double _catX = 0.0;
  double _starX = 0.3;
  double _starY = -0.8;
  int _sessionScore = 0;
  int _hunger = 80;
  int _happiness = 90;
  bool _hasCrown = false;
  Timer? _gameLoop;

  @override
  void initState() {
    super.initState();
    _gameLoop = Timer.periodic(const Duration(milliseconds: 60), (_) {
      if (!mounted) return;
      setState(() {
        _starY += 0.05;
        if (_starY >= 0.7 && (_starX - _catX).abs() < 0.35) {
          _sessionScore += 5;
          SoundFX.success();
          _starY = -0.9;
          _starX = (Random().nextDouble() * 1.6) - 0.8;
        } else if (_starY > 1.0) {
          _starY = -0.9;
          _starX = (Random().nextDouble() * 1.6) - 0.8;
        }
      });
    });
  }

  Future<void> _saveCoins(int delta) async {
    final u = widget.me['username'];
    if (u == null) return;
    final cur = (widget.me['loli_coins'] ?? 100) as int;
    await http.patch(Uri.parse('${SecureVault.sbUrl}/rest/v1/students?username=eq.$u'), headers: SecureVault.headers, body: jsonEncode({'loli_coins': max(0, cur + delta)}));
    widget.onRefresh();
  }

  @override
  void dispose() {
    _gameLoop?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final gold = Theme.of(context).primaryColor;
    final coins = (widget.me['loli_coins'] ?? 100) as int;

    return Padding(
      padding: const EdgeInsets.all(14),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('🪙 عملات لولي: $coins', style: TextStyle(color: gold, fontWeight: FontWeight.bold, fontSize: 16)),
              Text('🍖 الشبع: $_hunger% • 💖 السعادة: $_happiness%', style: const TextStyle(fontSize: 12)),
            ],
          ),
          const SizedBox(height: 10),
          Expanded(
            child: GestureDetector(
              onHorizontalDragUpdate: (d) {
                setState(() => _catX = (_catX + d.delta.dx / 150).clamp(-0.85, 0.85));
              },
              child: Container(
                width: double.infinity,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(colors: [Color(0xFF141E30), Color(0xFF243B55)], begin: Alignment.topCenter, end: Alignment.bottomCenter),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: gold),
                ),
                child: Stack(
                  children: [
                    Positioned(top: 12, right: 12, child: Text('اسحب لولي لالتقاط النجوم! (+$_sessionScore)', style: const TextStyle(color: Colors.white70, fontSize: 12))),
                    Align(
                      alignment: Alignment(_starX, _starY),
                      child: const Icon(Icons.star, color: Colors.amber, size: 36),
                    ),
                    Align(
                      alignment: Alignment(_catX, 0.85),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (_hasCrown) const Text('👑', style: TextStyle(fontSize: 22)),
                          Image.asset('assets/images/loli_cat.png', height: 75, errorBuilder: (_, __, ___) => Icon(Icons.pets, size: 50, color: gold)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  icon: const Icon(Icons.savings),
                  label: Text('حفظ ($_sessionScore) عملة'),
                  onPressed: _sessionScore == 0
                      ? null
                      : () {
                          _saveCoins(_sessionScore);
                          setState(() => _sessionScore = 0);
                        },
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: ElevatedButton.icon(
                  icon: const Icon(Icons.restaurant),
                  label: const Text('إطعام (20 🪙)'),
                  onPressed: coins < 20
                      ? null
                      : () {
                          _saveCoins(-20);
                          setState(() {
                            _hunger = min(100, _hunger + 20);
                            _happiness = min(100, _happiness + 10);
                          });
                        },
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: ElevatedButton.icon(
                  icon: const Icon(Icons.workspace_premium),
                  label: const Text('تاج ملكي (50 🪙)'),
                  onPressed: (_hasCrown || coins < 50)
                      ? null
                      : () {
                          _saveCoins(-50);
                          setState(() => _hasCrown = true);
                        },
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ==================== 5. تبويب الحساب والإعدادات الشاملة ومزايا VIP ====================
class ProfileSettingsTab extends StatefulWidget {
  final Map<String, dynamic> me;
  final VoidCallback onRefresh;
  const ProfileSettingsTab({super.key, required this.me, required this.onRefresh});

  @override
  State<ProfileSettingsTab> createState() => _ProfileSettingsTabState();
}

class _ProfileSettingsTabState extends State<ProfileSettingsTab> {
  final _nameCtrl = TextEditingController();
  final _bioCtrl = TextEditingController();
  final _goalsCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _nameCtrl.text = widget.me['full_name'] ?? '';
    _bioCtrl.text = widget.me['bio'] ?? '';
    _goalsCtrl.text = widget.me['goals'] ?? '';
  }

  Future<void> _saveProfile() async {
    final u = widget.me['username'];
    if (u == null) return;
    SoundFX.success();
    await http.patch(
      Uri.parse('${SecureVault.sbUrl}/rest/v1/students?username=eq.$u'),
      headers: SecureVault.headers,
      body: jsonEncode({
        'full_name': _nameCtrl.text.trim(),
        'bio': _bioCtrl.text.trim(),
        'goals': _goalsCtrl.text.trim(),
      }),
    );
    widget.onRefresh();
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('✅ تم حفظ التغييرات بنجاح!')));
  }

  Future<void> _updateField(Map<String, dynamic> data) async {
    final u = widget.me['username'];
    if (u == null) return;
    await http.patch(Uri.parse('${SecureVault.sbUrl}/rest/v1/students?username=eq.$u'), headers: SecureVault.headers, body: jsonEncode(data));
    widget.onRefresh();
  }

  @override
  Widget build(BuildContext context) {
    final gold = Theme.of(context).primaryColor;
    final isVip = widget.me['is_vip'] == true;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('👤 الملف الشخصي (@${widget.me['username'] ?? ''})', style: TextStyle(color: gold, fontWeight: FontWeight.bold, fontSize: 16)),
                const SizedBox(height: 12),
                TextField(controller: _nameCtrl, decoration: const InputDecoration(labelText: 'الاسم الظاهر للجميع', border: OutlineInputBorder())),
                const SizedBox(height: 10),
                TextField(controller: _bioCtrl, decoration: const InputDecoration(labelText: 'النبذة التعريفية (Bio)', border: OutlineInputBorder())),
                const SizedBox(height: 10),
                TextField(controller: _goalsCtrl, decoration: const InputDecoration(labelText: 'أهدافي الدراسية', border: OutlineInputBorder())),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(style: ElevatedButton.styleFrom(backgroundColor: gold, foregroundColor: Colors.black), onPressed: _saveProfile, child: const Text('حفظ الملف الشخصي ✅', style: TextStyle(fontWeight: FontWeight.bold))),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        // قسم تخصيص VIP (Telegram Premium Style)
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.workspace_premium, color: gold),
                    const SizedBox(width: 6),
                    Text('امتيازات وتخصيص VIP الحصري', style: TextStyle(color: gold, fontWeight: FontWeight.bold)),
                  ],
                ),
                const SizedBox(height: 8),
                if (!isVip)
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(backgroundColor: gold, foregroundColor: Colors.black),
                    icon: const Icon(Icons.telegram),
                    label: const Text('اطلب تفعيل VIP من المطور (@vv_g_l)'),
                    onPressed: () => launchUrl(Uri.parse('https://t.me/vv_g_l'), mode: LaunchMode.externalApplication),
                  )
                else ...[
                  const Text('اختر لون خلفية بروفايلك العام:'),
                  const SizedBox(height: 6),
                  Row(
                    children: List.generate(4, (i) => Padding(
                      padding: const EdgeInsets.only(left: 8),
                      child: ChoiceChip(
                        label: Text('ثيم ${i + 1}'),
                        selected: (widget.me['vip_theme'] ?? 0) == i,
                        onSelected: (_) => _updateField({'vip_theme': i}),
                      ),
                    )),
                  ),
                  const SizedBox(height: 8),
                  const Text('اختر رمز الحالة المتحرك (Emoji Status):'),
                  Row(
                    children: ['👑', '🔥', '⚡', '🎯', '🚀'].map((e) => IconButton(
                      onPressed: () => _updateField({'vip_status_emoji': e}),
                      icon: Text(e, style: const TextStyle(fontSize: 22)),
                    )).toList(),
                  ),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        // الإعدادات والخصوصية والأجهزة
        Card(
          child: Column(
            children: [
              ListTile(
                leading: Icon(Icons.devices, color: gold),
                title: const Text('الأجهزة والجلسات المتصلة'),
                subtitle: Text('الجهاز الحالي: ${widget.me['device_info'] ?? 'Android Phone'}'),
                trailing: TextButton(
                  onPressed: () {
                    final newTok = '${DateTime.now().millisecondsSinceEpoch}';
                    SharedPreferences.getInstance().then((p) => p.setString('session_token', newTok));
                    _updateField({'session_token': newTok});
                    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('🔒 تم إنهاء جميع الجلسات الأخرى وتأمين حسابك!')));
                  },
                  child: const Text('طرد البقية'),
                ),
              ),
              SwitchListTile(
                title: const Text('إظهار أهدافي للجميع'),
                value: widget.me['show_goals'] != false,
                onChanged: (v) => _updateField({'show_goals': v}),
              ),
              SwitchListTile(
                title: const Text('إظهار أوسمتي وإنجازاتي للجميع'),
                value: widget.me['show_achievements'] != false,
                onChanged: (v) => _updateField({'show_achievements': v}),
              ),
              SwitchListTile(
                title: const Text('المؤثرات الصوتية والتفاعلية'),
                value: SoundFX.enabled,
                onChanged: (v) async {
                  final p = await SharedPreferences.getInstance();
                  await p.setBool('sound_fx', v);
                  setState(() => SoundFX.enabled = v);
                },
              ),
              ListTile(
                leading: Icon(Icons.format_size, color: gold),
                title: const Text('حجم خط التطبيق'),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextButton(onPressed: () => SabriApp.of(context)?.updateSettings(fontScale: 0.9), child: const Text('صغير')),
                    TextButton(onPressed: () => SabriApp.of(context)?.updateSettings(fontScale: 1.0), child: const Text('متوسط')),
                    TextButton(onPressed: () => SabriApp.of(context)?.updateSettings(fontScale: 1.15), child: const Text('كبير')),
                  ],
                ),
              ),
              ListTile(
                leading: Icon(Icons.palette, color: gold),
                title: const Text('مظهر التطبيق (الثيم)'),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextButton(onPressed: () => SabriApp.of(context)?.updateSettings(themeIdx: 0), child: const Text('ملكي')),
                    TextButton(onPressed: () => SabriApp.of(context)?.updateSettings(themeIdx: 1), child: const Text('ليلي')),
                    TextButton(onPressed: () => SabriApp.of(context)?.updateSettings(themeIdx: 2), child: const Text('زمردي')),
                  ],
                ),
              ),
              ListTile(
                leading: const Icon(Icons.logout, color: Colors.redAccent),
                title: const Text('تسجيل الخروج من الحساب', style: TextStyle(color: Colors.redAccent)),
                onTap: () async {
                  final p = await SharedPreferences.getInstance();
                  await p.remove('username');
                  if (mounted) Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const AuthScreen()));
                },
              ),
            ],
          ),
        ),
      ],
    );
  }
}

// ==================== شاشة محادثة الدعم الفني الثنائية مع المطور صبري ====================
class SupportChatScreen extends StatefulWidget {
  final Map<String, dynamic> me;
  const SupportChatScreen({super.key, required this.me});

  @override
  State<SupportChatScreen> createState() => _SupportChatScreenState();
}

class _SupportChatScreenState extends State<SupportChatScreen> {
  List<dynamic> _msgs = [];
  final _ctrl = TextEditingController();
  Timer? _t;

  @override
  void initState() {
    super.initState();
    _load();
    _t = Timer.periodic(const Duration(seconds: 5), (_) => _load());
  }

  Future<void> _load() async {
    final u = widget.me['username'];
    if (u == null) return;
    final res = await http.get(Uri.parse('${SecureVault.sbUrl}/rest/v1/support_chat?username=eq.$u&order=id.asc'), headers: SecureVault.headers);
    if (res.statusCode == 200 && mounted) setState(() => _msgs = jsonDecode(res.body) as List);
  }

  Future<void> _send() async {
    final txt = _ctrl.text.trim();
    if (txt.isEmpty) return;
    final u = widget.me['username'] ?? 'student';
    final name = widget.me['full_name'] ?? 'طالب';
    _ctrl.clear();

    await http.post(Uri.parse('${SecureVault.sbUrl}/rest/v1/support_chat'), headers: SecureVault.headers, body: jsonEncode({
      'username': u,
      'full_name': name,
      'sender_role': 'student',
      'message': txt,
    }));
    await SecureVault.notifyAdmin('📩 **رسالة جديدة للمطور من الطالب:**\n👤 $name (`$u`)\n💬 $txt\n\nللرد عليه اكتب في البوت:\n`/reply $u ردك هنا`');
    _load();
  }

  @override
  void dispose() {
    _t?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final gold = Theme.of(context).primaryColor;
    return Scaffold(
      appBar: AppBar(title: const Text('💬 محادثة المطور صبري المباشرة')),
      body: Column(
        children: [
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.all(14),
              itemCount: _msgs.length,
              itemBuilder: (_, i) {
                final m = _msgs[i];
                final isAdmin = m['sender_role'] == 'admin';
                return Align(
                  alignment: isAdmin ? Alignment.centerRight : Alignment.centerLeft,
                  child: Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: isAdmin ? gold.withOpacity(0.25) : Theme.of(context).cardColor,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: isAdmin ? gold : Colors.white12),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(isAdmin ? '👑 المطور صبري' : 'أنت', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: isAdmin ? gold : Colors.white70)),
                        const SizedBox(height: 4),
                        Text(m['message'] ?? ''),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(8),
            child: Row(
              children: [
                Expanded(child: TextField(controller: _ctrl, decoration: const InputDecoration(hintText: 'اكتب رسالتك للمطور صبري...', border: OutlineInputBorder()))),
                IconButton(icon: Icon(Icons.send, color: gold), onPressed: _send),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
