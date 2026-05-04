import 'dart:math' as math;
import 'dart:convert';
import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:url_launcher/url_launcher.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();
  runApp(const RabitatApp());
}

const _green = Color(0xFF006B4F);
const _darkGreen = Color(0xFF004D39);
const _gold = Color(0xFFD9B650);
const _softBg = Color(0xFFF7F8F6);
const _ownerAdminEmail = 'eem.ahmet72@gmail.com';

String get _currentMemberId =>
    FirebaseAuth.instance.currentUser?.uid ?? 'local-member';

bool get _isOwnerAdminEmail =>
    FirebaseAuth.instance.currentUser?.email?.toLowerCase() == _ownerAdminEmail;

void _showComingSoonSnack(BuildContext context, String feature) {
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(content: Text('$feature سيتم تطويره في خطوة قادمة')),
  );
}

class RabitatApp extends StatelessWidget {
  const RabitatApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'رابطة العائلة',
      theme: ThemeData(
        useMaterial3: true,
        fontFamily: 'Arial',
        colorScheme: ColorScheme.fromSeed(seedColor: _green),
        scaffoldBackgroundColor: _softBg,
      ),
      home: const Directionality(
        textDirection: TextDirection.rtl,
        child: SplashScreen(),
      ),
    );
  }
}

class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        width: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [_green, _darkGreen],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              const Spacer(),
              const FamilyLogo(size: 150),
              const SizedBox(height: 22),
              const Text(
                'رابطة العائلة',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 32,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'ترابطنا .. قوتنا',
                style: TextStyle(color: _gold, fontSize: 18),
              ),
              const Spacer(),
              const _FamilyLine(),
              const SizedBox(height: 32),
              const Text(
                'مرحباً بك في رابطة العائلة',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'المنصة الرسمية لأبناء العائلة',
                style: TextStyle(color: Color(0xFFE5D38D), fontSize: 15),
              ),
              const SizedBox(height: 34),
              FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: _gold,
                  foregroundColor: _darkGreen,
                  minimumSize: const Size(220, 52),
                ),
                onPressed: () => Navigator.of(context).pushReplacement(
                  MaterialPageRoute(builder: (_) => const LoginScreen()),
                ),
                child: const Text(
                  'ابدأ الآن',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
                ),
              ),
              const SizedBox(height: 38),
            ],
          ),
        ),
      ),
    );
  }
}

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _loading = false;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit({required bool createAccount}) async {
    final email = _emailController.text.trim();
    final password = _passwordController.text.trim();
    if (_loading) return;
    if (email.isEmpty || password.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('اكتب البريد الإلكتروني وكلمة السر أولاً')),
      );
      return;
    }
    if (password.length < 6) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('كلمة السر يجب أن تكون 6 أحرف على الأقل')),
      );
      return;
    }

    setState(() => _loading = true);
    try {
      final auth = FirebaseAuth.instance;
      final credential = createAccount
          ? await auth.createUserWithEmailAndPassword(
              email: email,
              password: password,
            )
          : await auth.signInWithEmailAndPassword(
              email: email,
              password: password,
            );

      final uid = credential.user?.uid;
      if (uid != null) {
        try {
          await FirebaseFirestore.instance.collection('members').doc(uid).set({
            'email': email,
            'updatedAt': FieldValue.serverTimestamp(),
          }, SetOptions(merge: true));
        } catch (_) {
          // الدخول أهم من تحديث ملف العضو، ونستطيع إصلاح بيانات العضو لاحقاً.
        }
      }

      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const MainShell()),
      );
    } on FirebaseAuthException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(_authMessage(error.code))),
      );
    } on FirebaseException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('تعذر الاتصال بـ Firebase: ${error.code}')),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('تعذر تسجيل الدخول، حاول مرة أخرى')),
      );
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  String _authMessage(String code) {
    switch (code) {
      case 'email-already-in-use':
        return 'هذا البريد مسجل من قبل';
      case 'invalid-email':
        return 'البريد الإلكتروني غير صحيح';
      case 'weak-password':
        return 'كلمة السر يجب أن تكون 6 أحرف على الأقل';
      case 'operation-not-allowed':
        return 'يجب تفعيل تسجيل البريد وكلمة السر من Firebase Authentication';
      case 'user-not-found':
      case 'wrong-password':
      case 'invalid-credential':
        return 'بيانات الدخول غير صحيحة';
      default:
        return 'تعذر تسجيل الدخول';
    }
  }

  Future<void> _resetPassword() async {
    final email = _emailController.text.trim();
    if (email.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('اكتب البريد الإلكتروني أولاً')),
      );
      return;
    }

    try {
      await FirebaseAuth.instance.sendPasswordResetEmail(email: email);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('تم إرسال رابط إعادة كلمة السر إلى بريدك')),
      );
    } on FirebaseAuthException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(_authMessage(error.code))),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar:
          AppBar(backgroundColor: Colors.white, leading: const BackButton()),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'مرحبا بك',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 30, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 8),
              const Text(
                'نسعد بعودتك',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 17, color: Colors.black54),
              ),
              const SizedBox(height: 44),
              const Text('البريد الإلكتروني',
                  style: TextStyle(color: Colors.black54)),
              const SizedBox(height: 8),
              TextField(
                controller: _emailController,
                keyboardType: TextInputType.emailAddress,
                decoration: InputDecoration(
                  hintText: 'name@example.com',
                  prefixIcon: const Icon(Icons.email_outlined),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _passwordController,
                obscureText: true,
                decoration: InputDecoration(
                  hintText: 'كلمة السر',
                  prefixIcon: const Icon(Icons.lock_outline),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              const _LoginHelpCard(),
              const SizedBox(height: 12),
              FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: _green,
                  minimumSize: const Size.fromHeight(54),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                onPressed:
                    _loading ? null : () => _submit(createAccount: false),
                child: Text(
                  _loading ? 'جاري الدخول...' : 'تسجيل الدخول',
                  style: const TextStyle(
                      fontSize: 17, fontWeight: FontWeight.bold),
                ),
              ),
              const SizedBox(height: 26),
              const Row(
                children: [
                  Expanded(child: Divider()),
                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: 16),
                    child: Text('أو'),
                  ),
                  Expanded(child: Divider()),
                ],
              ),
              const SizedBox(height: 26),
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(54),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                onPressed: _loading ? null : () => _submit(createAccount: true),
                icon: const Icon(Icons.person_add_alt_1_outlined),
                label: const Text('إنشاء حساب جديد'),
              ),
              const SizedBox(height: 10),
              TextButton(
                onPressed: _loading ? null : _resetPassword,
                child: const Text('نسيت كلمة المرور؟'),
              ),
              const SizedBox(height: 28),
              TextButton(
                onPressed: _loading ? null : () => _submit(createAccount: true),
                child: const Text('إذا لم يكن لديك حساب اضغط هنا للإنشاء'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LoginHelpCard extends StatelessWidget {
  const _LoginHelpCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFEAF5E9),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _green.withValues(alpha: 0.18)),
      ),
      child: const Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.info_outline, color: _green),
          SizedBox(width: 10),
          Expanded(
            child: Text(
              'للدخول استخدم الزر الأخضر. لإنشاء حساب جديد استخدم زر إنشاء حساب جديد. إذا نسيت كلمة المرور اكتب بريدك أولاً ثم اضغط نسيت كلمة المرور.',
              style: TextStyle(height: 1.45),
            ),
          ),
        ],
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
  int _index = 0;

  final _pages = const [
    HomeScreen(),
    TribeTreeScreen(),
    SizedBox.shrink(),
    FamilyChatScreen(),
    ProfileScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    final keyboardOpen = MediaQuery.viewInsetsOf(context).bottom > 0;
    final showComposeButton = _index != 3 && !keyboardOpen;

    return Scaffold(
      body: _pages[_index == 2 ? 0 : _index],
      floatingActionButton: showComposeButton
          ? FloatingActionButton(
              backgroundColor: _green,
              foregroundColor: Colors.white,
        tooltip: 'نشر منشور',
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const SubmitPostScreen()),
              ),
              child: const Icon(Icons.edit_note_outlined, size: 30),
            )
          : null,
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (value) {
          if (value == 2) {
            Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const SubmitPostScreen()),
            );
            return;
          }
          setState(() => _index = value);
        },
        destinations: const [
          NavigationDestination(
              icon: Icon(Icons.home_outlined),
              selectedIcon: Icon(Icons.home),
              label: 'الرئيسية'),
          NavigationDestination(
              icon: Icon(Icons.account_tree_outlined),
              selectedIcon: Icon(Icons.account_tree),
              label: 'الشجرة'),
          NavigationDestination(
              icon: SizedBox(width: 24, height: 24), label: ''),
          NavigationDestination(
              icon: Icon(Icons.forum_outlined),
              selectedIcon: Icon(Icons.forum),
              label: 'المراسلات'),
          NavigationDestination(
              icon: Icon(Icons.person_outline),
              selectedIcon: Icon(Icons.person),
              label: 'حسابي'),
        ],
      ),
    );
  }
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  String _feedFilter = 'all';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: _green,
        foregroundColor: Colors.white,
        title: const Text('رابطة العائلة',
            style: TextStyle(fontWeight: FontWeight.bold)),
        centerTitle: true,
        leading: IconButton(
          onPressed: () => Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => const MoreMenuScreen()),
          ),
          icon: const Icon(Icons.menu),
        ),
        actions: [
          IconButton(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const SearchScreen()),
            ),
            icon: const Icon(Icons.search),
          ),
          IconButton(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const NotificationsScreen()),
            ),
            icon: const Icon(Icons.notifications_none),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const _Composer(),
          const SizedBox(height: 16),
          HomeFeedHeader(
            selected: _feedFilter,
            onChanged: (value) => setState(() => _feedFilter = value),
          ),
          const SizedBox(height: 16),
          FirebasePostsList(filter: _feedFilter),
        ],
      ),
    );
  }
}

// ignore: unused_element
class _HomeWelcomeCard extends StatelessWidget {
  const _HomeWelcomeCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: [_green, _darkGreen],
        ),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(Icons.groups_2_outlined,
                    color: Colors.white, size: 30),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'رابطة العائلة',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    SizedBox(height: 4),
                    Text(
                      'منصة التواصل وشجرة القبيلة والمراسلات',
                      style: TextStyle(color: Color(0xFFE5D38D)),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: _darkGreen,
                  ),
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const TribeTreeScreen()),
                  ),
                  icon: const Icon(Icons.account_tree_outlined),
                  label: const Text('الشجرة'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.white,
                    side: const BorderSide(color: Colors.white70),
                  ),
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const FamilyChatScreen()),
                  ),
                  icon: const Icon(Icons.forum_outlined),
                  label: const Text('المراسلات'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class HomeFeedHeader extends StatelessWidget {
  const HomeFeedHeader({
    required this.selected,
    required this.onChanged,
    super.key,
  });

  final String selected;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Expanded(
          child: Text(
            'آخر المنشورات',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: _darkGreen,
            ),
          ),
        ),
            IconButton(
          onPressed: () => Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => const MoreMenuScreen()),
          ),
          icon: const Icon(Icons.apps_outlined),
          style: TextButton.styleFrom(
            foregroundColor: _green,
            textStyle: const TextStyle(fontSize: 0),
            padding: EdgeInsets.zero,
            minimumSize: const Size(40, 40),
          ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              _FeedFilterChip(
                value: 'all',
                label: 'الكل',
                icon: Icons.dynamic_feed_outlined,
                selected: selected,
                onChanged: onChanged,
              ),
              _FeedFilterChip(
                value: 'text',
                label: 'كتابة',
                icon: Icons.notes_outlined,
                selected: selected,
                onChanged: onChanged,
              ),
              _FeedFilterChip(
                value: 'image',
                label: 'صور',
                icon: Icons.image_outlined,
                selected: selected,
                onChanged: onChanged,
              ),
              _FeedFilterChip(
                value: 'video',
                label: 'فيديو',
                icon: Icons.play_circle_outline,
                selected: selected,
                onChanged: onChanged,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _FeedFilterChip extends StatelessWidget {
  const _FeedFilterChip({
    required this.value,
    required this.label,
    required this.icon,
    required this.selected,
    required this.onChanged,
  });

  final String value;
  final String label;
  final IconData icon;
  final String selected;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final isSelected = selected == value;
    return Padding(
      padding: const EdgeInsetsDirectional.only(end: 8),
      child: ChoiceChip(
        selected: isSelected,
        onSelected: (_) => onChanged(value),
        avatar: Icon(icon, size: 18, color: isSelected ? _green : Colors.black54),
        label: Text(label),
        selectedColor: const Color(0xFFE2F1EA),
        backgroundColor: Colors.white,
        side: BorderSide(color: isSelected ? _green : Colors.black12),
        labelStyle: TextStyle(
          color: isSelected ? _darkGreen : Colors.black87,
          fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
        ),
      ),
    );
  }
}

// ignore: unused_element
class _HomeQuickServices extends StatelessWidget {
  const _HomeQuickServices();

  static const _items = [
    _HomeQuickServiceItem(
      icon: Icons.account_tree_outlined,
      label: 'شجرة القبيلة',
      color: Color(0xFFEAF5E9),
    ),
    _HomeQuickServiceItem(
      icon: Icons.groups_outlined,
      label: 'دليل الأعضاء',
      color: Color(0xFFEDEBFF),
    ),
    _HomeQuickServiceItem(
      icon: Icons.forum_outlined,
      label: 'المراسلات',
      color: Color(0xFFEAF5FF),
    ),
    _HomeQuickServiceItem(
      icon: Icons.campaign_outlined,
      label: 'الإعلانات',
      color: Color(0xFFFFF4DF),
    ),
    _HomeQuickServiceItem(
      icon: Icons.event_available_outlined,
      label: 'المناسبات',
      color: Color(0xFFFFEEF0),
    ),
  ];

  void _open(BuildContext context, int index) {
    final Widget screen = switch (index) {
      0 => const TribeTreeScreen(),
      1 => const SearchScreen(),
      2 => const FamilyChatScreen(),
      3 => const AllAnnouncementsScreen(),
      _ => const AllEventsScreen(),
    };
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => screen));
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'الأقسام الرئيسية',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: _darkGreen,
          ),
        ),
        const SizedBox(height: 12),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: _items.length,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 3,
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            childAspectRatio: 1.05,
          ),
          itemBuilder: (context, index) {
            final item = _items[index];
            return InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: () => _open(context, index),
              child: Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.black12),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: item.color,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(item.icon, color: _green),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      item.label,
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ],
    );
  }
}

class _HomeQuickServiceItem {
  const _HomeQuickServiceItem({
    required this.icon,
    required this.label,
    required this.color,
  });

  final IconData icon;
  final String label;
  final Color color;
}

class FirebasePostsList extends StatelessWidget {
  const FirebasePostsList({this.filter = 'all', super.key});

  final String filter;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('posts')
          .orderBy('createdAt', descending: true)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const _InfoBanner(
            icon: Icons.error_outline,
            text: 'تعذر تحميل المنشورات من Firebase',
          );
        }

        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: CircularProgressIndicator(),
            ),
          );
        }

        final docs = snapshot.data?.docs.where((doc) {
              final data = doc.data();
              if (data['status'] != 'approved') return false;
              if (filter == 'all') return true;
              final mediaType = data['mediaType'] as String? ?? 'text';
              return mediaType == filter;
            }).toList() ??
            [];
        if (docs.isEmpty) {
          return const _InfoBanner(
            icon: Icons.post_add,
            text: 'لا توجد منشورات بعد. أضف أول منشور من لوحة الإدارة.',
          );
        }

        return Column(
          children: [
            for (final doc in docs)
              PostCard(
                postId: doc.id,
                name: doc.data()['authorName'] as String? ?? 'إدارة الرابطة',
                subtitle: [
                  doc.data()['postType'] as String? ??
                      doc.data()['authorTitle'] as String? ??
                      'منشور',
                  doc.data()['title'] as String? ?? '',
                ].where((item) => item.isNotEmpty).join(' - '),
                text: doc.data()['text'] as String? ?? '',
                mediaType: doc.data()['mediaType'] as String? ?? 'text',
                mediaUrl: doc.data()['mediaUrl'] as String? ?? '',
                imageIcon: _postTypeIcon(doc.data()['postType'] as String?),
                likedBy: List<String>.from(doc.data()['likedBy'] ?? []),
                savedBy: List<String>.from(doc.data()['savedBy'] ?? []),
              ),
          ],
        );
      },
    );
  }
}

IconData _postTypeIcon(String? type) {
  switch (type) {
    case 'مناسبة':
      return Icons.event_outlined;
    case 'طلب مساعدة':
      return Icons.volunteer_activism_outlined;
    case 'إعلان عائلي':
      return Icons.campaign_outlined;
    default:
      return Icons.article_outlined;
  }
}

class SavedPostsScreen extends StatelessWidget {
  const SavedPostsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(title: const Text('المحفوظات'), centerTitle: true),
        body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: FirebaseFirestore.instance
              .collection('posts')
              .where('savedBy', arrayContains: _currentMemberId)
              .snapshots(),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }
            if (snapshot.hasError) {
              return const Padding(
                padding: EdgeInsets.all(16),
                child: _InfoBanner(
                  icon: Icons.error_outline,
                  text: 'تعذر تحميل المحفوظات',
                ),
              );
            }

            final docs = snapshot.data?.docs
                    .where((doc) => doc.data()['status'] == 'approved')
                    .toList() ??
                [];
            if (docs.isEmpty) {
              return const Padding(
                padding: EdgeInsets.all(16),
                child: _InfoBanner(
                  icon: Icons.bookmark_border,
                  text: 'لا توجد منشورات محفوظة بعد',
                ),
              );
            }

            docs.sort((a, b) {
              final aTime = a.data()['createdAt'] as Timestamp?;
              final bTime = b.data()['createdAt'] as Timestamp?;
              return (bTime?.millisecondsSinceEpoch ?? 0)
                  .compareTo(aTime?.millisecondsSinceEpoch ?? 0);
            });

            return ListView(
              padding: const EdgeInsets.all(16),
              children: [
                for (final doc in docs)
                  PostCard(
                    postId: doc.id,
                    name:
                        doc.data()['authorName'] as String? ?? 'إدارة الرابطة',
                    subtitle: [
                      doc.data()['postType'] as String? ??
                          doc.data()['authorTitle'] as String? ??
                          'منشور',
                      doc.data()['title'] as String? ?? '',
                    ].where((item) => item.isNotEmpty).join(' - '),
                    text: doc.data()['text'] as String? ?? '',
                    mediaType: doc.data()['mediaType'] as String? ?? 'text',
                    mediaUrl: doc.data()['mediaUrl'] as String? ?? '',
                    imageIcon: _postTypeIcon(doc.data()['postType'] as String?),
                    likedBy: List<String>.from(doc.data()['likedBy'] ?? []),
                    savedBy: List<String>.from(doc.data()['savedBy'] ?? []),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class HomeOverviewStrip extends StatelessWidget {
  const HomeOverviewStrip({super.key});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: const [
        Expanded(
          child: _CollectionCountBox(
            collection: 'announcements',
            label: 'إعلانات',
            icon: Icons.campaign_outlined,
          ),
        ),
        SizedBox(width: 8),
        Expanded(
          child: _CollectionCountBox(
            collection: 'events',
            label: 'مناسبات',
            icon: Icons.event_outlined,
          ),
        ),
        SizedBox(width: 8),
        Expanded(
          child: _CollectionCountBox(
            collection: 'chatMessages',
            label: 'رسائل',
            icon: Icons.chat_bubble_outline,
          ),
        ),
      ],
    );
  }
}

class _CollectionCountBox extends StatelessWidget {
  const _CollectionCountBox({
    required this.collection,
    required this.label,
    required this.icon,
  });

  final String collection;
  final String label;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance.collection(collection).snapshots(),
      builder: (context, snapshot) {
        final docs = snapshot.data?.docs ?? [];
        final count = docs.where((doc) {
          final data = doc.data();
          if (data['active'] == false) return false;
          return true;
        }).length;

        return Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.black12),
          ),
          child: Column(
            children: [
              Icon(icon, color: _green),
              const SizedBox(height: 6),
              Text(
                '$count',
                style:
                    const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              Text(
                label,
                style: const TextStyle(fontSize: 12, color: Colors.black54),
              ),
            ],
          ),
        );
      },
    );
  }
}

class AdminOnly extends StatelessWidget {
  const AdminOnly({required this.child, super.key});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return const SizedBox.shrink();
    if (!_isOwnerAdminEmail) return const SizedBox.shrink();
    return child;
  }
}

class AnnouncementsList extends StatelessWidget {
  const AnnouncementsList({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('announcements')
          .orderBy('createdAt', descending: true)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const SizedBox.shrink();
        }

        final announcements = snapshot.data?.docs
                .where((doc) => doc.data()['active'] != false)
                .take(3)
                .toList() ??
            [];

        if (announcements.isEmpty) return const SizedBox.shrink();

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _SectionHeader(
              title: 'إعلانات',
              onViewAll: () => Navigator.of(context).push(
                MaterialPageRoute(
                    builder: (_) => const AllAnnouncementsScreen()),
              ),
            ),
            const SizedBox(height: 10),
            for (final doc in announcements)
              _AnnouncementTile(data: doc.data()),
          ],
        );
      },
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.title, required this.onViewAll});

  final String title;
  final VoidCallback onViewAll;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            title,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: _darkGreen,
            ),
          ),
        ),
        TextButton(
          onPressed: onViewAll,
          child: const Text('عرض الكل'),
        ),
      ],
    );
  }
}

class _AnnouncementTile extends StatelessWidget {
  const _AnnouncementTile({required this.data});

  final Map<String, dynamic> data;

  @override
  Widget build(BuildContext context) {
    return Card(
      color: const Color(0xFFFFF8E6),
      elevation: 0,
      child: ListTile(
        onTap: () => _showInfoSheet(
          context,
          title: data['title'] as String? ?? 'إعلان',
          icon: Icons.campaign,
          rows: [
            ('نص الإعلان', data['body'] as String? ?? ''),
          ],
        ),
        leading: const CircleAvatar(
          backgroundColor: Colors.white,
          child: Icon(Icons.campaign, color: _green),
        ),
        title: Text(data['title'] as String? ?? 'إعلان'),
        subtitle: Text(data['body'] as String? ?? ''),
      ),
    );
  }
}

class AllAnnouncementsScreen extends StatelessWidget {
  const AllAnnouncementsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(title: const Text('كل الإعلانات'), centerTitle: true),
        body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: FirebaseFirestore.instance
              .collection('announcements')
              .orderBy('createdAt', descending: true)
              .snapshots(),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }
            final docs = snapshot.data?.docs
                    .where((doc) => doc.data()['active'] != false)
                    .toList() ??
                [];
            if (docs.isEmpty) {
              return const Padding(
                padding: EdgeInsets.all(16),
                child: _InfoBanner(
                  icon: Icons.campaign_outlined,
                  text: 'لا توجد إعلانات حالياً',
                ),
              );
            }
            return ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: docs.length,
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (context, index) {
                final doc = docs[index];
                return _AnnouncementTile(data: doc.data());
              },
            );
          },
        ),
      ),
    );
  }
}

class EventsList extends StatelessWidget {
  const EventsList({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('events')
          .orderBy('eventDateText')
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const SizedBox.shrink();
        }

        final events = snapshot.data?.docs
                .where((doc) => doc.data()['active'] != false)
                .take(3)
                .toList() ??
            [];

        if (events.isEmpty) return const SizedBox.shrink();

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _SectionHeader(
              title: 'المناسبات القادمة',
              onViewAll: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const AllEventsScreen()),
              ),
            ),
            const SizedBox(height: 10),
            for (final doc in events) _EventTile(data: doc.data()),
          ],
        );
      },
    );
  }
}

class _EventTile extends StatelessWidget {
  const _EventTile({required this.data});

  final Map<String, dynamic> data;

  @override
  Widget build(BuildContext context) {
    return Card(
      color: Colors.white,
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 10),
      child: ListTile(
        onTap: () => _showInfoSheet(
          context,
          title: data['title'] as String? ?? 'مناسبة',
          icon: Icons.event,
          rows: [
            ('التاريخ', data['eventDateText'] as String? ?? ''),
            ('المكان', data['location'] as String? ?? ''),
            ('التفاصيل', data['details'] as String? ?? ''),
          ],
        ),
        leading: const CircleAvatar(
          backgroundColor: Color(0xFFFFECEC),
          child: Icon(Icons.event, color: _green),
        ),
        title: Text(data['title'] as String? ?? 'مناسبة'),
        subtitle: Text(
          '${data['eventDateText'] as String? ?? ''}\n${data['location'] as String? ?? ''}',
        ),
        isThreeLine: true,
      ),
    );
  }
}

class AllEventsScreen extends StatelessWidget {
  const AllEventsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(title: const Text('كل المناسبات'), centerTitle: true),
        body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: FirebaseFirestore.instance
              .collection('events')
              .orderBy('eventDateText')
              .snapshots(),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }
            final docs = snapshot.data?.docs
                    .where((doc) => doc.data()['active'] != false)
                    .toList() ??
                [];
            if (docs.isEmpty) {
              return const Padding(
                padding: EdgeInsets.all(16),
                child: _InfoBanner(
                  icon: Icons.event_outlined,
                  text: 'لا توجد مناسبات حالياً',
                ),
              );
            }
            return ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: docs.length,
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (context, index) => _EventTile(
                data: docs[index].data(),
              ),
            );
          },
        ),
      ),
    );
  }
}

class HomeUpdatesSummary extends StatelessWidget {
  const HomeUpdatesSummary({super.key});

  @override
  Widget build(BuildContext context) {
    return Card(
      color: Colors.white,
      elevation: 0,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'آخر التحديثات',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: _darkGreen,
                    ),
                  ),
                ),
                TextButton(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(
                        builder: (_) => const AllAnnouncementsScreen()),
                  ),
                  child: const Text('الإعلانات'),
                ),
                TextButton(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const AllEventsScreen()),
                  ),
                  child: const Text('المناسبات'),
                ),
              ],
            ),
            const SizedBox(height: 8),
            const _LatestAnnouncementSummary(),
            const SizedBox(height: 10),
            const _LatestEventSummary(),
          ],
        ),
      ),
    );
  }
}

class _LatestAnnouncementSummary extends StatelessWidget {
  const _LatestAnnouncementSummary();

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('announcements')
          .orderBy('createdAt', descending: true)
          .limit(5)
          .snapshots(),
      builder: (context, snapshot) {
        final docs = snapshot.data?.docs
                .where((doc) => doc.data()['active'] != false)
                .toList() ??
            [];
        if (docs.isEmpty) {
          return const _CompactUpdateTile(
            icon: Icons.campaign_outlined,
            title: 'لا توجد إعلانات حالياً',
            subtitle: 'ستظهر هنا آخر إعلانات الرابطة',
            color: Color(0xFFFFF4DF),
          );
        }

        final data = docs.first.data();
        return _CompactUpdateTile(
          icon: Icons.campaign_outlined,
          title: data['title'] as String? ?? 'إعلان',
          subtitle: data['body'] as String? ?? '',
          color: const Color(0xFFFFF4DF),
          onTap: () => _showInfoSheet(
            context,
            title: data['title'] as String? ?? 'إعلان',
            icon: Icons.campaign,
            rows: [
              ('نص الإعلان', data['body'] as String? ?? ''),
            ],
          ),
        );
      },
    );
  }
}

class _LatestEventSummary extends StatelessWidget {
  const _LatestEventSummary();

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('events')
          .orderBy('eventDateText')
          .limit(5)
          .snapshots(),
      builder: (context, snapshot) {
        final docs = snapshot.data?.docs
                .where((doc) => doc.data()['active'] != false)
                .toList() ??
            [];
        if (docs.isEmpty) {
          return const _CompactUpdateTile(
            icon: Icons.event_available_outlined,
            title: 'لا توجد مناسبات حالياً',
            subtitle: 'ستظهر هنا أقرب مناسبة مسجلة',
            color: Color(0xFFFFEEF0),
          );
        }

        final data = docs.first.data();
        final date = data['eventDateText'] as String? ?? '';
        final location = data['location'] as String? ?? '';
        return _CompactUpdateTile(
          icon: Icons.event_available_outlined,
          title: data['title'] as String? ?? 'مناسبة',
          subtitle: [date, location].where((part) => part.isNotEmpty).join(' - '),
          color: const Color(0xFFFFEEF0),
          onTap: () => _showInfoSheet(
            context,
            title: data['title'] as String? ?? 'مناسبة',
            icon: Icons.event,
            rows: [
              ('التاريخ', date),
              ('المكان', location),
              ('التفاصيل', data['details'] as String? ?? ''),
            ],
          ),
        );
      },
    );
  }
}

class _CompactUpdateTile extends StatelessWidget {
  const _CompactUpdateTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.color,
    this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final Color color;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.6),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.black12),
        ),
        child: Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: _green),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    subtitle,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: Colors.black54, fontSize: 12),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class FamilyChatPreview extends StatelessWidget {
  const FamilyChatPreview({super.key});

  @override
  Widget build(BuildContext context) {
    return Card(
      color: Colors.white,
      elevation: 0,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: const Color(0xFFEAF5FF),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(Icons.forum_outlined, color: _green),
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'المراسلات',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                      SizedBox(height: 3),
                      Text(
                        'غرفة عامة للتواصل بين أبناء العائلة',
                        style: TextStyle(color: Colors.black54, fontSize: 12),
                      ),
                    ],
                  ),
                ),
                FilledButton(
                  style: FilledButton.styleFrom(backgroundColor: _green),
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const FamilyChatScreen()),
                  ),
                  child: const Text('دخول'),
                ),
              ],
            ),
            const SizedBox(height: 12),
            StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: FirebaseFirestore.instance
                  .collection('chatMessages')
                  .orderBy('createdAt', descending: true)
                  .limit(2)
                  .snapshots(),
              builder: (context, snapshot) {
                final messages = snapshot.data?.docs ?? [];
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const SizedBox.shrink();
                }
                if (messages.isEmpty) {
                  return const Text(
                    'لا توجد رسائل بعد',
                    style: TextStyle(color: Colors.black54),
                  );
                }

                return Column(
                  children: [
                    for (final message in messages)
                      ListTile(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        leading: const Icon(Icons.chat_bubble_outline,
                            color: _green),
                        title: Text(
                          message.data()['senderName'] as String? ??
                              'عضو من العائلة',
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        subtitle: Text(message.data()['text'] as String? ?? ''),
                      ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class FamilyChatScreen extends StatelessWidget {
  const FamilyChatScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const Directionality(
      textDirection: TextDirection.rtl,
      child: DefaultTabController(
        length: 2,
        child: Scaffold(
          appBar: _ChatAppBar(),
          body: TabBarView(
            children: [
              FamilyPublicChatTab(),
              PrivateChatsTab(),
            ],
          ),
        ),
      ),
    );
  }
}

class _ChatAppBar extends StatelessWidget implements PreferredSizeWidget {
  const _ChatAppBar();

  @override
  Size get preferredSize => const Size.fromHeight(104);

  @override
  Widget build(BuildContext context) {
    return AppBar(
      title: const Text('المراسلات'),
      centerTitle: true,
      bottom: const TabBar(
        tabs: [
          Tab(icon: Icon(Icons.forum_outlined), text: 'غرفة العائلة'),
          Tab(icon: Icon(Icons.chat_outlined), text: 'محادثاتي'),
        ],
      ),
    );
  }
}

class FamilyPublicChatTab extends StatefulWidget {
  const FamilyPublicChatTab({super.key});

  @override
  State<FamilyPublicChatTab> createState() => _FamilyPublicChatTabState();
}

class _FamilyPublicChatTabState extends State<FamilyPublicChatTab> {
  final _messageController = TextEditingController();
  bool _sending = false;

  @override
  void dispose() {
    _messageController.dispose();
    super.dispose();
  }

  Future<void> _sendMessage() async {
    final text = _messageController.text.trim();
    if (text.isEmpty || _sending) return;
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('سجل الدخول أولاً')),
      );
      return;
    }

    setState(() => _sending = true);
    try {
      Map<String, dynamic> memberData = {};
      try {
        final member = await FirebaseFirestore.instance
            .collection('members')
            .doc(user.uid)
            .get();
        memberData = member.data() ?? {};
      } catch (_) {
        memberData = {};
      }
      final name = (memberData['name'] as String?)?.trim();

      await FirebaseFirestore.instance.collection('chatMessages').add({
        'text': text,
        'senderId': user.uid,
        'senderName': name == null || name.isEmpty
            ? user.email ?? 'عضو من العائلة'
            : name,
        'createdAt': FieldValue.serverTimestamp(),
      });

      _messageController.clear();
    } on FirebaseException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('تعذر إرسال الرسالة: ${error.code}')),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('تعذر إرسال الرسالة: $error')),
      );
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Expanded(
          child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: FirebaseFirestore.instance
                .collection('chatMessages')
                .orderBy('createdAt', descending: true)
                .snapshots(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }
              if (snapshot.hasError) {
                return const Padding(
                  padding: EdgeInsets.all(16),
                  child: _InfoBanner(
                    icon: Icons.error_outline,
                    text: 'تعذر تحميل الرسائل',
                  ),
                );
              }

              final messages = snapshot.data?.docs ?? [];
              if (messages.isEmpty) {
                return const Center(
                  child: Text('ابدأ أول رسالة في غرفة العائلة'),
                );
              }

              return ChatMessagesList(messages: messages);
            },
          ),
        ),
        ChatInputBar(
          controller: _messageController,
          sending: _sending,
          onSend: _sendMessage,
        ),
      ],
    );
  }
}

class ChatMessagesList extends StatelessWidget {
  const ChatMessagesList({required this.messages, super.key});

  final List<QueryDocumentSnapshot<Map<String, dynamic>>> messages;

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      reverse: true,
      padding: const EdgeInsets.all(16),
      itemCount: messages.length,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        final document = messages[index];
        final data = document.data();
        final isMine = data['senderId'] == _currentMemberId;
        return ChatBubble(document: document, data: data, isMine: isMine);
      },
    );
  }
}

class ChatBubble extends StatelessWidget {
  const ChatBubble({
    required this.document,
    required this.data,
    required this.isMine,
    super.key,
  });

  final QueryDocumentSnapshot<Map<String, dynamic>> document;
  final Map<String, dynamic> data;
  final bool isMine;

  Future<void> _editMessage(BuildContext context) async {
    final controller =
        TextEditingController(text: data['text'] as String? ?? '');
    final newText = await showDialog<String>(
      context: context,
      builder: (dialogContext) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          title: const Text('تعديل الرسالة'),
          content: TextField(
            controller: controller,
            autofocus: true,
            minLines: 2,
            maxLines: 5,
            decoration: const InputDecoration(
              border: OutlineInputBorder(),
              labelText: 'نص الرسالة',
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('إلغاء'),
            ),
            FilledButton(
              onPressed: () =>
                  Navigator.of(dialogContext).pop(controller.text.trim()),
              child: const Text('حفظ'),
            ),
          ],
        ),
      ),
    );
    controller.dispose();
    if (newText == null || newText.isEmpty) return;

    await document.reference.update({
      'text': newText,
      'editedAt': FieldValue.serverTimestamp(),
    });

    final parentChat = document.reference.parent.parent;
    if (parentChat != null) {
      await parentChat.set({
        'lastMessage': newText,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    }
  }

  Future<void> _deleteMessage(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          title: const Text('حذف الرسالة'),
          content: const Text('هل تريد حذف هذه الرسالة؟'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('إلغاء'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: Colors.red),
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('حذف'),
            ),
          ],
        ),
      ),
    );
    if (confirmed == true) {
      await document.reference.delete();
    }
  }

  void _showActions(BuildContext context) {
    final canManage = isMine || _isOwnerAdminEmail;
    if (!canManage) return;

    showModalBottomSheet<void>(
      context: context,
      builder: (sheetContext) => Directionality(
        textDirection: TextDirection.rtl,
        child: SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.edit_outlined),
                title: const Text('تعديل الرسالة'),
                onTap: () {
                  Navigator.of(sheetContext).pop();
                  _editMessage(context);
                },
              ),
              ListTile(
                leading: const Icon(Icons.delete_outline, color: Colors.red),
                title: const Text('حذف الرسالة'),
                textColor: Colors.red,
                onTap: () {
                  Navigator.of(sheetContext).pop();
                  _deleteMessage(context);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: isMine ? Alignment.centerRight : Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.78,
        ),
        child: GestureDetector(
          onLongPress: () => _showActions(context),
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: isMine ? const Color(0xFFEAF5E9) : Colors.white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: Colors.black12),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  data['senderName'] as String? ?? 'عضو من العائلة',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                    color: _darkGreen,
                  ),
                ),
                const SizedBox(height: 4),
                Text(data['text'] as String? ?? ''),
                if (data['editedAt'] != null)
                  const Padding(
                    padding: EdgeInsets.only(top: 4),
                    child: Text(
                      'تم التعديل',
                      style: TextStyle(color: Colors.black45, fontSize: 11),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class ChatInputBar extends StatelessWidget {
  const ChatInputBar({
    required this.controller,
    required this.sending,
    required this.onSend,
    super.key,
  });

  final TextEditingController controller;
  final bool sending;
  final VoidCallback onSend;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            Expanded(
              child: TextField(
                controller: controller,
                minLines: 1,
                maxLines: 4,
                decoration: InputDecoration(
                  hintText: 'اكتب رسالة',
                  filled: true,
                  fillColor: Colors.white,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            IconButton.filled(
              style: IconButton.styleFrom(backgroundColor: _green),
              onPressed: sending ? null : onSend,
              icon: sending
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.send),
            ),
          ],
        ),
      ),
    );
  }
}

class PrivateChatsTab extends StatelessWidget {
  const PrivateChatsTab({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance
            .collection('privateChats')
            .where('participantIds', arrayContains: _currentMemberId)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return const Padding(
              padding: EdgeInsets.all(16),
              child: _InfoBanner(
                icon: Icons.error_outline,
                text: 'تعذر تحميل المحادثات الخاصة',
              ),
            );
          }

          final chats = snapshot.data?.docs ?? [];
          if (chats.isEmpty) {
            return const Padding(
              padding: EdgeInsets.all(16),
              child: _InfoBanner(
                icon: Icons.chat_outlined,
                text: 'لا توجد محادثات خاصة بعد',
              ),
            );
          }

          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: chats.length,
            separatorBuilder: (_, __) => const SizedBox(height: 10),
            itemBuilder: (context, index) {
              final chat = chats[index];
              final data = chat.data();
              final names =
                  Map<String, dynamic>.from(data['participantNames'] ?? {});
              final unreadCounts =
                  Map<String, dynamic>.from(data['unreadCounts'] ?? {});
              final unread =
                  (unreadCounts[_currentMemberId] as num?)?.toInt() ?? 0;
              final otherName = names.entries
                  .firstWhere(
                    (entry) => entry.key != _currentMemberId,
                    orElse: () => const MapEntry('unknown', 'عضو من العائلة'),
                  )
                  .value
                  .toString();

              return Card(
                color: Colors.white,
                elevation: 0,
                child: ListTile(
                  leading: const CircleAvatar(
                    backgroundColor: Color(0xFFEAF5E9),
                    child: Icon(Icons.person_outline, color: _green),
                  ),
                  title: Text(otherName),
                  subtitle: Text(data['lastMessage'] as String? ?? ''),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (unread > 0)
                        CircleAvatar(
                          radius: 13,
                          backgroundColor: _gold,
                          child: Text(
                            unread > 99 ? '99+' : '$unread',
                            style: const TextStyle(
                              color: _darkGreen,
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      const SizedBox(width: 6),
                      const Icon(Icons.chevron_left),
                    ],
                  ),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => PrivateChatScreen(
                        chatId: chat.id,
                        title: otherName,
                      ),
                    ),
                  ),
                ),
              );
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: _green,
        foregroundColor: Colors.white,
        onPressed: () => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => const StartPrivateChatScreen()),
        ),
        icon: const Icon(Icons.add_comment_outlined),
        label: const Text('محادثة جديدة'),
      ),
    );
  }
}

class StartPrivateChatScreen extends StatelessWidget {
  const StartPrivateChatScreen({super.key});

  Future<void> _openChat(
    BuildContext context,
    QueryDocumentSnapshot<Map<String, dynamic>> member,
  ) async {
    final otherId = member.id;
    if (otherId == _currentMemberId) return;
    final ids = [_currentMemberId, otherId]..sort();
    final chatId = ids.join('_');
    final otherData = member.data();
    final otherName =
        otherData['name'] as String? ?? otherData['email'] as String? ?? 'عضو';
    final current = await FirebaseFirestore.instance
        .collection('members')
        .doc(_currentMemberId)
        .get();
    final currentData = current.data() ?? {};
    final currentName = currentData['name'] as String? ??
        FirebaseAuth.instance.currentUser?.email ??
        'أنا';

    await FirebaseFirestore.instance
        .collection('privateChats')
        .doc(chatId)
        .set({
      'participantIds': ids,
      'participantNames': {
        _currentMemberId: currentName,
        otherId: otherName,
      },
      'unreadCounts': {
        _currentMemberId: 0,
        otherId: 0,
      },
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));

    if (!context.mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => PrivateChatScreen(chatId: chatId, title: otherName),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(title: const Text('محادثة جديدة'), centerTitle: true),
        body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: FirebaseFirestore.instance.collection('members').snapshots(),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }
            final members = snapshot.data?.docs
                    .where((doc) => doc.id != _currentMemberId)
                    .toList() ??
                [];
            if (members.isEmpty) {
              return const Padding(
                padding: EdgeInsets.all(16),
                child: _InfoBanner(
                  icon: Icons.people_outline,
                  text: 'لا يوجد أعضاء لبدء محادثة',
                ),
              );
            }

            return ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: members.length,
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (context, index) {
                final member = members[index];
                final data = member.data();
                return Card(
                  color: Colors.white,
                  elevation: 0,
                  child: ListTile(
                    leading: const CircleAvatar(
                      backgroundColor: Color(0xFFEAF5E9),
                      child: Icon(Icons.person_outline, color: _green),
                    ),
                    title: Text(
                      data['name'] as String? ??
                          data['email'] as String? ??
                          'عضو',
                    ),
                    subtitle: Text(data['city'] as String? ?? ''),
                    trailing: const Icon(Icons.chat_outlined),
                    onTap: () => _openChat(context, member),
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }
}

class PrivateChatScreen extends StatefulWidget {
  const PrivateChatScreen(
      {required this.chatId, required this.title, super.key});

  final String chatId;
  final String title;

  @override
  State<PrivateChatScreen> createState() => _PrivateChatScreenState();
}

class _PrivateChatScreenState extends State<PrivateChatScreen> {
  final _messageController = TextEditingController();
  bool _sending = false;

  @override
  void initState() {
    super.initState();
    _markRead();
  }

  @override
  void dispose() {
    _messageController.dispose();
    super.dispose();
  }

  Future<void> _markRead() {
    return FirebaseFirestore.instance
        .collection('privateChats')
        .doc(widget.chatId)
        .set({
      'unreadCounts.$_currentMemberId': 0,
    }, SetOptions(merge: true));
  }

  Future<void> _sendMessage() async {
    final text = _messageController.text.trim();
    if (text.isEmpty || _sending) return;
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('سجل الدخول أولاً')),
      );
      return;
    }

    setState(() => _sending = true);
    try {
      Map<String, dynamic> memberData = {};
      try {
        final member = await FirebaseFirestore.instance
            .collection('members')
            .doc(user.uid)
            .get();
        memberData = member.data() ?? {};
      } catch (_) {
        memberData = {};
      }
      final senderName = memberData['name'] as String? ?? user.email ?? 'عضو';

      final chatRef = FirebaseFirestore.instance
          .collection('privateChats')
          .doc(widget.chatId);
      final chatDoc = await chatRef.get();
      final participantIds =
          List<String>.from(chatDoc.data()?['participantIds'] ?? []);
      final unreadUpdates = <String, Object>{
        'unreadCounts.${user.uid}': 0,
      };
      for (final id in participantIds.where((id) => id != user.uid)) {
        unreadUpdates['unreadCounts.$id'] = FieldValue.increment(1);
      }
      await chatRef.collection('messages').add({
        'text': text,
        'senderId': user.uid,
        'senderName': senderName,
        'createdAt': FieldValue.serverTimestamp(),
      });
      await chatRef.set({
        'lastMessage': text,
        'updatedAt': FieldValue.serverTimestamp(),
        ...unreadUpdates,
      }, SetOptions(merge: true));
      _messageController.clear();
    } on FirebaseException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('تعذر إرسال الرسالة: ${error.code}')),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('تعذر إرسال الرسالة: $error')),
      );
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(title: Text(widget.title), centerTitle: true),
        body: Column(
          children: [
            Expanded(
              child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                stream: FirebaseFirestore.instance
                    .collection('privateChats')
                    .doc(widget.chatId)
                    .collection('messages')
                    .orderBy('createdAt', descending: true)
                    .snapshots(),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  final messages = snapshot.data?.docs ?? [];
                  if (messages.isEmpty) {
                    return const Center(child: Text('ابدأ المحادثة'));
                  }
                  return ChatMessagesList(messages: messages);
                },
              ),
            ),
            ChatInputBar(
              controller: _messageController,
              sending: _sending,
              onSend: _sendMessage,
            ),
          ],
        ),
      ),
    );
  }
}

class JobActionsPanel extends StatelessWidget {
  const JobActionsPanel({super.key});

  @override
  Widget build(BuildContext context) {
    return Card(
      color: Colors.white,
      elevation: 0,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: const Color(0xFFFFF4DF),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(Icons.work_outline, color: _green),
            ),
            const SizedBox(width: 12),
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('فرص العمل',
                      style: TextStyle(fontWeight: FontWeight.bold)),
                  SizedBox(height: 3),
                  Text('أرسل فرصة عمل ليوافق عليها المدير',
                      style: TextStyle(color: Colors.black54, fontSize: 12)),
                ],
              ),
            ),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: _green),
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const SubmitJobScreen()),
              ),
              child: const Text('إرسال'),
            ),
          ],
        ),
      ),
    );
  }
}

class ApprovedJobsList extends StatelessWidget {
  const ApprovedJobsList({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('jobs')
          .orderBy('createdAt', descending: true)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const _InfoBanner(
            icon: Icons.error_outline,
            text: 'تعذر تحميل فرص العمل',
          );
        }

        final jobs = snapshot.data?.docs
                .where((doc) => doc.data()['status'] == 'approved')
                .take(3)
                .toList() ??
            [];

        if (snapshot.connectionState == ConnectionState.waiting) {
          return const SizedBox.shrink();
        }

        if (jobs.isEmpty) {
          return const SizedBox.shrink();
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _SectionHeader(
              title: 'فرص عمل معتمدة',
              onViewAll: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const AllJobsScreen()),
              ),
            ),
            const SizedBox(height: 10),
            for (final job in jobs) JobCard(data: job.data()),
          ],
        );
      },
    );
  }
}

class AllJobsScreen extends StatelessWidget {
  const AllJobsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(title: const Text('كل فرص العمل'), centerTitle: true),
        body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: FirebaseFirestore.instance
              .collection('jobs')
              .orderBy('createdAt', descending: true)
              .snapshots(),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }
            if (snapshot.hasError) {
              return const Padding(
                padding: EdgeInsets.all(16),
                child: _InfoBanner(
                  icon: Icons.error_outline,
                  text: 'تعذر تحميل فرص العمل',
                ),
              );
            }
            final jobs = snapshot.data?.docs
                    .where((doc) => doc.data()['status'] == 'approved')
                    .toList() ??
                [];
            if (jobs.isEmpty) {
              return const Padding(
                padding: EdgeInsets.all(16),
                child: _InfoBanner(
                  icon: Icons.work_outline,
                  text: 'لا توجد فرص عمل معتمدة حالياً',
                ),
              );
            }
            return ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: jobs.length,
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (context, index) =>
                  JobCard(data: jobs[index].data()),
            );
          },
        ),
      ),
    );
  }
}

class JobCard extends StatelessWidget {
  const JobCard({required this.data, super.key});
  final Map<String, dynamic> data;

  @override
  Widget build(BuildContext context) {
    return Card(
      color: Colors.white,
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 10),
      child: ListTile(
        onTap: () => _showInfoSheet(
          context,
          title: data['title'] as String? ?? 'فرصة عمل',
          icon: Icons.work_outline,
          rows: [
            ('الشركة', data['company'] as String? ?? ''),
            ('المدينة', data['city'] as String? ?? ''),
            ('التفاصيل', data['details'] as String? ?? ''),
            ('أرسلها', data['submittedBy'] as String? ?? ''),
          ],
        ),
        leading: const CircleAvatar(
          backgroundColor: Color(0xFFFFF4DF),
          child: Icon(Icons.work_outline, color: _green),
        ),
        title: Text(data['title'] as String? ?? 'فرصة عمل'),
        subtitle: Text(
          '${data['company'] as String? ?? ''}\n${data['city'] as String? ?? ''}',
        ),
        isThreeLine: true,
      ),
    );
  }
}

void _showInfoSheet(
  BuildContext context, {
  required String title,
  required IconData icon,
  required List<(String, String)> rows,
}) {
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (sheetContext) => Directionality(
      textDirection: TextDirection.rtl,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  CircleAvatar(
                    backgroundColor: const Color(0xFFEAF5E9),
                    child: Icon(icon, color: _green),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      title,
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              for (final row in rows)
                if (row.$2.trim().isNotEmpty)
                  _ProfileDetailRow(
                    icon: Icons.info_outline,
                    title: row.$1,
                    value: row.$2,
                  ),
            ],
          ),
        ),
      ),
    ),
  );
}

class SubmitJobScreen extends StatefulWidget {
  const SubmitJobScreen({super.key});

  @override
  State<SubmitJobScreen> createState() => _SubmitJobScreenState();
}

class _SubmitJobScreenState extends State<SubmitJobScreen> {
  final _titleController = TextEditingController();
  final _companyController = TextEditingController();
  final _cityController = TextEditingController();
  final _detailsController = TextEditingController();
  bool _saving = false;

  @override
  void dispose() {
    _titleController.dispose();
    _companyController.dispose();
    _cityController.dispose();
    _detailsController.dispose();
    super.dispose();
  }

  Future<void> _sendJob() async {
    final title = _titleController.text.trim();
    if (title.isEmpty || _saving) return;

    setState(() => _saving = true);
    try {
      final member = await FirebaseFirestore.instance
          .collection('members')
          .doc(_currentMemberId)
          .get();
      final memberData = member.data() ?? {};

      await FirebaseFirestore.instance.collection('jobs').add({
        'title': title,
        'company': _companyController.text.trim(),
        'city': _cityController.text.trim(),
        'details': _detailsController.text.trim(),
        'status': 'pending',
        'submittedBy': memberData['name'] as String? ?? 'عضو من العائلة',
        'memberId': _currentMemberId,
        'createdAt': FieldValue.serverTimestamp(),
      });

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('تم إرسال فرصة العمل للمدير')),
      );
      Navigator.of(context).pop();
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('تعذر إرسال فرصة العمل')),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(title: const Text('إرسال فرصة عمل'), centerTitle: true),
        body: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            const Text('تفاصيل فرصة العمل',
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
            const SizedBox(height: 14),
            _ProfileTextField(
                controller: _titleController,
                label: 'المسمى الوظيفي',
                icon: Icons.work_outline),
            _ProfileTextField(
                controller: _companyController,
                label: 'الشركة أو الجهة',
                icon: Icons.business_outlined),
            _ProfileTextField(
                controller: _cityController,
                label: 'المدينة',
                icon: Icons.location_on_outlined),
            TextField(
              controller: _detailsController,
              minLines: 4,
              maxLines: 7,
              decoration: InputDecoration(
                labelText: 'التفاصيل وطريقة التقديم',
                filled: true,
                fillColor: Colors.white,
                border:
                    OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
            const SizedBox(height: 18),
            FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: _green,
                minimumSize: const Size.fromHeight(54),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
              ),
              onPressed: _saving ? null : _sendJob,
              icon: _saving
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2))
                  : const Icon(Icons.send),
              label: Text(_saving ? 'جاري الإرسال...' : 'إرسال للمدير'),
            ),
          ],
        ),
      ),
    );
  }
}

class AdminPostScreen extends StatefulWidget {
  const AdminPostScreen({super.key});

  @override
  State<AdminPostScreen> createState() => _AdminPostScreenState();
}

class _AdminPostScreenState extends State<AdminPostScreen> {
  final _textController = TextEditingController();
  bool _saving = false;

  @override
  void dispose() {
    _textController.dispose();
    super.dispose();
  }

  Future<void> _savePost() async {
    final text = _textController.text.trim();
    if (text.isEmpty || _saving) return;

    setState(() => _saving = true);
    try {
      await FirebaseFirestore.instance.collection('posts').add({
        'authorName': 'إدارة الرابطة',
        'authorTitle': 'لوحة الإدارة',
        'text': text,
        'createdAt': FieldValue.serverTimestamp(),
      });

      if (!mounted) return;
      _textController.clear();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('تم نشر المنشور')),
      );
      Navigator.of(context).pop();
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('تعذر حفظ المنشور')),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('لوحة الإدارة'),
          centerTitle: true,
        ),
        body: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            const Text(
              'إضافة منشور',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _textController,
              minLines: 5,
              maxLines: 8,
              textInputAction: TextInputAction.newline,
              decoration: InputDecoration(
                hintText: 'اكتب نص المنشور الذي سيظهر في الرئيسية',
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
            const SizedBox(height: 18),
            FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: _green,
                minimumSize: const Size.fromHeight(54),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              onPressed: _saving ? null : _savePost,
              icon: _saving
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.publish),
              label: Text(_saving ? 'جاري النشر...' : 'نشر الآن'),
            ),
          ],
        ),
      ),
    );
  }
}

class _InfoBanner extends StatelessWidget {
  const _InfoBanner({required this.icon, required this.text});
  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.black12),
      ),
      child: Row(
        children: [
          Icon(icon, color: _green),
          const SizedBox(width: 10),
          Expanded(child: Text(text)),
        ],
      ),
    );
  }
}

class _PostMediaPickerIntro extends StatelessWidget {
  const _PostMediaPickerIntro();

  @override
  Widget build(BuildContext context) {
    return const Text(
      'نوع المحتوى',
      style: TextStyle(fontWeight: FontWeight.bold),
    );
  }
}

class SelectedPostMediaPreview extends StatelessWidget {
  const SelectedPostMediaPreview({
    required this.file,
    required this.mediaType,
    required this.onRemove,
    this.text,
    super.key,
  });

  final XFile file;
  final String mediaType;
  final VoidCallback onRemove;
  final String? text;

  @override
  Widget build(BuildContext context) {
    final isVideo = mediaType == 'video';
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFD8E5DF)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ClipRRect(
            borderRadius: const BorderRadius.vertical(top: Radius.circular(14)),
            child: isVideo
                ? Container(
                    height: 180,
                    color: const Color(0xFFE9F2F0),
                    child: const Icon(
                      Icons.play_circle_outline,
                      size: 64,
                      color: _green,
                    ),
                  )
                : FutureBuilder<Uint8List>(
                    future: file.readAsBytes(),
                    builder: (context, snapshot) {
                      if (!snapshot.hasData) {
                        return const SizedBox(
                          height: 180,
                          child: Center(child: CircularProgressIndicator()),
                        );
                      }
                      return Image.memory(
                        snapshot.data!,
                        height: 180,
                        fit: BoxFit.cover,
                      );
                    },
                  ),
          ),
          ListTile(
            leading: Icon(
              isVideo ? Icons.movie_outlined : Icons.image_outlined,
              color: _green,
            ),
            title: Text(
              isVideo ? 'فيديو جاهز للنشر' : 'صورة جاهزة للنشر',
              style: const TextStyle(fontWeight: FontWeight.w800),
            ),
            subtitle: Text(
              file.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            trailing: IconButton(
              tooltip: 'حذف',
              onPressed: onRemove,
              icon: const Icon(Icons.close),
            ),
          ),
        ],
      ),
    );
  }
}

class SubmitPostScreen extends StatefulWidget {
  const SubmitPostScreen({super.key});

  @override
  State<SubmitPostScreen> createState() => _SubmitPostScreenState();
}

class _SubmitPostScreenState extends State<SubmitPostScreen> {
  final _nameController = TextEditingController();
  final _titleController = TextEditingController();
  final _textController = TextEditingController();
  final _picker = ImagePicker();
  final _postTypes = const ['خبر', 'مناسبة', 'إعلان عائلي', 'طلب مساعدة'];
  String _selectedType = 'خبر';
  String _mediaType = 'text';
  XFile? _mediaFile;
  bool _saving = false;

  @override
  void dispose() {
    _nameController.dispose();
    _titleController.dispose();
    _textController.dispose();
    super.dispose();
  }

  Future<void> _sendRequest() async {
    final text = _textController.text.trim();
    if ((text.isEmpty && _mediaFile == null) || _saving) return;
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('سجل الدخول أولاً ثم أرسل المنشور')),
      );
      return;
    }

    setState(() => _saving = true);
    try {
      Map<String, dynamic> memberData = {};
      try {
        final member = await FirebaseFirestore.instance
            .collection('members')
            .doc(user.uid)
            .get();
        memberData = member.data() ?? {};
      } catch (_) {
        memberData = {};
      }

      final name = (memberData['name'] as String?)?.trim();
      final specialty = (memberData['specialty'] as String?)?.trim();
      final city = (memberData['city'] as String?)?.trim();
      final typedName = _nameController.text.trim();
      final title = _titleController.text.trim();
      String mediaUrl = '';
      if (_mediaFile != null) {
        try {
          final extension = _mediaFile!.name.split('.').last;
          final ref = FirebaseStorage.instance.ref(
            'posts/${user.uid}/${DateTime.now().millisecondsSinceEpoch}.$extension',
          );
          await ref.putData(await _mediaFile!.readAsBytes());
          mediaUrl = await ref.getDownloadURL();
        } on FirebaseException catch (error) {
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'رفع الصور والفيديو يحتاج تفعيل Firebase Storage لاحقاً: ${error.code}',
              ),
            ),
          );
          return;
        }
      }

      await FirebaseFirestore.instance.collection('posts').add({
        'authorName': name == null || name.isEmpty
            ? (typedName.isEmpty ? 'عضو من العائلة' : typedName)
            : name,
        'authorTitle':
            specialty == null || specialty.isEmpty ? 'طلب منشور' : specialty,
        'authorCity': city ?? '',
        'memberId': user.uid,
        'postType': _selectedType,
        'mediaType': _mediaType,
        'mediaUrl': mediaUrl,
        'title': title,
        'text': text,
        'status': 'pending',
        'createdAt': FieldValue.serverTimestamp(),
      });

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('تم إرسال طلب المنشور للمدير')),
      );
      Navigator.of(context).pop();
    } on FirebaseException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('تعذر إرسال الطلب: ${error.code}')),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('تعذر إرسال الطلب: $error')),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _pickMedia(String type) async {
    final picked = type == 'video'
        ? await _picker.pickVideo(source: ImageSource.gallery)
        : await _picker.pickImage(
            source: ImageSource.gallery,
            imageQuality: 72,
            maxWidth: 1400,
          );
    if (picked == null) return;
    setState(() {
      _mediaType = type;
      _mediaFile = picked;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(title: const Text('طلب نشر'), centerTitle: true),
        body: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            const Text(
              'منشور جديد',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            const _InfoBanner(
              icon: Icons.verified_outlined,
              text:
                  'سيتم إرسال المنشور للمدير للمراجعة قبل ظهوره في الصفحة الرئيسية.',
            ),
            const SizedBox(height: 14),
            const Text(
              'نوع المنشور',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final type in _postTypes)
                  ChoiceChip(
                    label: Text(type),
                    selected: _selectedType == type,
                    onSelected: (_) => setState(() => _selectedType = type),
                    selectedColor: const Color(0xFFEAF5E9),
                    checkmarkColor: _green,
                  ),
              ],
            ),
            const SizedBox(height: 14),
            const _PostMediaPickerIntro(),
            const SizedBox(height: 8),
            SegmentedButton<String>(
              segments: const [
                ButtonSegment(
                  value: 'text',
                  icon: Icon(Icons.notes_outlined),
                  label: Text('كتابة'),
                ),
                ButtonSegment(
                  value: 'image',
                  icon: Icon(Icons.image_outlined),
                  label: Text('صورة'),
                ),
                ButtonSegment(
                  value: 'video',
                  icon: Icon(Icons.play_circle_outline),
                  label: Text('فيديو'),
                ),
              ],
              selected: {_mediaType},
              onSelectionChanged: (selection) {
                final type = selection.first;
                if (type == 'text') {
                  setState(() {
                    _mediaType = 'text';
                    _mediaFile = null;
                  });
                } else {
                  _pickMedia(type);
                }
              },
            ),
            if (_mediaFile != null) ...[
              const SizedBox(height: 10),
              SelectedPostMediaPreview(
                file: _mediaFile!,
                mediaType: _mediaType,
                onRemove: () => setState(() {
                  _mediaType = 'text';
                  _mediaFile = null;
                }),
                text: 'تم اختيار: ${_mediaFile!.name}',
              ),
            ],
            const SizedBox(height: 14),
            TextField(
              controller: _nameController,
              decoration: InputDecoration(
                labelText: 'اسمك، اختياري إذا كانت بياناتك مكتملة',
                prefixIcon: const Icon(Icons.person_outline),
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _titleController,
              decoration: InputDecoration(
                labelText: 'عنوان مختصر، اختياري',
                prefixIcon: const Icon(Icons.title),
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _textController,
              minLines: 5,
              maxLines: 8,
              textInputAction: TextInputAction.newline,
              decoration: InputDecoration(
                labelText: 'نص المنشور',
                hintText: 'اكتب المنشور المطلوب مراجعته',
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
            const SizedBox(height: 18),
            FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: _green,
                minimumSize: const Size.fromHeight(54),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              onPressed: _saving ? null : _sendRequest,
              icon: _saving
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.send),
              label: Text(_saving ? 'جاري الإرسال...' : 'إرسال الطلب'),
            ),
          ],
        ),
      ),
    );
  }
}

class AdminReviewScreen extends StatelessWidget {
  const AdminReviewScreen({super.key});

  Future<void> _setStatus(
    DocumentReference<Map<String, dynamic>> reference,
    String status,
  ) {
    return reference.update({
      'status': status,
      'reviewedAt': FieldValue.serverTimestamp(),
      if (status == 'approved') 'approvedAt': FieldValue.serverTimestamp(),
      if (status == 'rejected') 'rejectedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> _deletePost(
    BuildContext context,
    DocumentReference<Map<String, dynamic>> reference,
  ) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          title: const Text('حذف المنشور'),
          content: const Text('هل تريد حذف هذا المنشور نهائياً؟'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('إلغاء'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: Colors.red),
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('حذف'),
            ),
          ],
        ),
      ),
    );
    if (confirm == true) {
      await reference.delete();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(title: const Text('إدارة المنشورات'), centerTitle: true),
        body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: FirebaseFirestore.instance
              .collection('posts')
              .orderBy('createdAt', descending: true)
              .snapshots(),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }

            if (snapshot.hasError) {
              return const Padding(
                padding: EdgeInsets.all(16),
                child: _InfoBanner(
                  icon: Icons.error_outline,
                  text: 'تعذر تحميل المنشورات',
                ),
              );
            }

            final posts = snapshot.data?.docs ?? [];

            if (posts.isEmpty) {
              return const Padding(
                padding: EdgeInsets.all(16),
                child: _InfoBanner(
                  icon: Icons.check_circle_outline,
                  text: 'لا توجد منشورات حالياً',
                ),
              );
            }

            return ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: posts.length,
              separatorBuilder: (_, __) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                final doc = posts[index];
                final data = doc.data();
                final status = data['status'] as String? ?? 'approved';
                final likedBy = List<String>.from(data['likedBy'] ?? []);
                final savedBy = List<String>.from(data['savedBy'] ?? []);

                return Card(
                  color: Colors.white,
                  elevation: 0,
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          data['authorName'] as String? ?? 'عضو من العائلة',
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 4),
                        Wrap(
                          spacing: 8,
                          runSpacing: 6,
                          children: [
                            _PostStatusChip(status: status),
                            Chip(
                              avatar: Icon(
                                _postTypeIcon(data['postType'] as String?),
                                color: _green,
                                size: 18,
                              ),
                              label:
                                  Text(data['postType'] as String? ?? 'منشور'),
                            ),
                            if ((data['title'] as String? ?? '').isNotEmpty)
                              Chip(
                                avatar: const Icon(Icons.title, size: 18),
                                label: Text(data['title'] as String),
                              ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(data['text'] as String? ?? ''),
                        const SizedBox(height: 12),
                        _AdminPostStats(
                          postId: doc.id,
                          likes: likedBy.length,
                          saves: savedBy.length,
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            if (status != 'approved')
                              Expanded(
                                child: FilledButton.icon(
                                  style: FilledButton.styleFrom(
                                    backgroundColor: _green,
                                  ),
                                  onPressed: () =>
                                      _setStatus(doc.reference, 'approved'),
                                  icon: const Icon(Icons.check),
                                  label: const Text('قبول'),
                                ),
                              ),
                            if (status != 'approved' && status != 'rejected')
                              const SizedBox(width: 10),
                            if (status != 'rejected')
                              Expanded(
                                child: OutlinedButton.icon(
                                  onPressed: () =>
                                      _setStatus(doc.reference, 'rejected'),
                                  icon: const Icon(Icons.close),
                                  label: const Text('رفض'),
                                ),
                              ),
                            if (status == 'approved' || status == 'rejected')
                              Expanded(
                                child: OutlinedButton.icon(
                                  onPressed: () =>
                                      _setStatus(doc.reference, 'pending'),
                                  icon: const Icon(Icons.undo),
                                  label: const Text('تعليق'),
                                ),
                              ),
                            const SizedBox(width: 10),
                            IconButton.outlined(
                              tooltip: 'حذف المنشور',
                              onPressed: () =>
                                  _deletePost(context, doc.reference),
                              icon: const Icon(Icons.delete_outline,
                                  color: Colors.red),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }
}

class _PostStatusChip extends StatelessWidget {
  const _PostStatusChip({required this.status});

  final String status;

  @override
  Widget build(BuildContext context) {
    final label = switch (status) {
      'approved' => 'مقبول',
      'rejected' => 'مرفوض',
      _ => 'معلق',
    };
    final color = switch (status) {
      'approved' => _green,
      'rejected' => Colors.red,
      _ => _gold,
    };

    return Chip(
      avatar: Icon(Icons.circle, color: color, size: 12),
      label: Text(label),
    );
  }
}

class _AdminPostStats extends StatelessWidget {
  const _AdminPostStats({
    required this.postId,
    required this.likes,
    required this.saves,
  });

  final String postId;
  final int likes;
  final int saves;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('posts')
          .doc(postId)
          .collection('comments')
          .snapshots(),
      builder: (context, snapshot) {
        final comments = snapshot.data?.docs.length ?? 0;
        return Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            _MiniStat(icon: Icons.thumb_up_alt_outlined, value: '$likes'),
            _MiniStat(icon: Icons.comment_outlined, value: '$comments'),
            _MiniStat(icon: Icons.bookmark_border, value: '$saves'),
          ],
        );
      },
    );
  }
}

class _MiniStat extends StatelessWidget {
  const _MiniStat({required this.icon, required this.value});

  final IconData icon;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: _softBg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.black12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 17, color: _green),
          const SizedBox(width: 5),
          Text(value, style: const TextStyle(fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }
}

class AdminJobsScreen extends StatelessWidget {
  const AdminJobsScreen({super.key});

  Future<void> _approve(DocumentReference<Map<String, dynamic>> reference) {
    return reference.update({
      'status': 'approved',
      'approvedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> _reject(DocumentReference<Map<String, dynamic>> reference) {
    return reference.update({
      'status': 'rejected',
      'rejectedAt': FieldValue.serverTimestamp(),
    });
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(title: const Text('طلبات فرص العمل'), centerTitle: true),
        body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: FirebaseFirestore.instance
              .collection('jobs')
              .orderBy('createdAt', descending: true)
              .snapshots(),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }

            if (snapshot.hasError) {
              return const Padding(
                padding: EdgeInsets.all(16),
                child: _InfoBanner(
                  icon: Icons.error_outline,
                  text: 'تعذر تحميل طلبات فرص العمل',
                ),
              );
            }

            final pending = snapshot.data?.docs
                    .where((doc) => doc.data()['status'] == 'pending')
                    .toList() ??
                [];

            if (pending.isEmpty) {
              return const Padding(
                padding: EdgeInsets.all(16),
                child: _InfoBanner(
                  icon: Icons.check_circle_outline,
                  text: 'لا توجد فرص عمل معلقة الآن',
                ),
              );
            }

            return ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: pending.length,
              separatorBuilder: (_, __) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                final doc = pending[index];
                final data = doc.data();

                return Card(
                  color: Colors.white,
                  elevation: 0,
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          data['title'] as String? ?? 'فرصة عمل',
                          style: const TextStyle(
                              fontSize: 17, fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 6),
                        Text(data['company'] as String? ?? ''),
                        Text(data['city'] as String? ?? '',
                            style: const TextStyle(color: Colors.black54)),
                        const SizedBox(height: 8),
                        Text(data['details'] as String? ?? ''),
                        const SizedBox(height: 8),
                        Text(
                          'أرسلها: ${data['submittedBy'] as String? ?? 'عضو من العائلة'}',
                          style: const TextStyle(
                              color: Colors.black54, fontSize: 12),
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: FilledButton.icon(
                                style: FilledButton.styleFrom(
                                    backgroundColor: _green),
                                onPressed: () => _approve(doc.reference),
                                icon: const Icon(Icons.check),
                                label: const Text('قبول'),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: () => _reject(doc.reference),
                                icon: const Icon(Icons.close),
                                label: const Text('رفض'),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }
}

class AdminMembersScreen extends StatelessWidget {
  const AdminMembersScreen({super.key});

  Future<void> _setVerified(
    DocumentReference<Map<String, dynamic>> reference,
    bool verified,
  ) {
    return reference.set({
      'verified': verified,
      'verifiedAt': verified ? FieldValue.serverTimestamp() : null,
    }, SetOptions(merge: true));
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(title: const Text('إدارة الأعضاء'), centerTitle: true),
        body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: FirebaseFirestore.instance.collection('members').snapshots(),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }

            if (snapshot.hasError) {
              return const Padding(
                padding: EdgeInsets.all(16),
                child: _InfoBanner(
                  icon: Icons.error_outline,
                  text: 'تعذر تحميل الأعضاء',
                ),
              );
            }

            final members = snapshot.data?.docs ?? [];
            if (members.isEmpty) {
              return const Padding(
                padding: EdgeInsets.all(16),
                child: _InfoBanner(
                  icon: Icons.groups_outlined,
                  text: 'لا يوجد أعضاء بعد',
                ),
              );
            }

            return ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: members.length,
              separatorBuilder: (_, __) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                final doc = members[index];
                final data = doc.data();
                final verified = data['verified'] == true;
                final isAdmin = data['role'] == 'admin';

                return Card(
                  color: Colors.white,
                  elevation: 0,
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            CircleAvatar(
                              backgroundColor: verified
                                  ? const Color(0xFFEAF5E9)
                                  : const Color(0xFFF2F2F2),
                              child: Icon(
                                verified
                                    ? Icons.verified
                                    : Icons.person_outline,
                                color: verified ? _green : Colors.black54,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    data['name'] as String? ??
                                        data['email'] as String? ??
                                        'عضو',
                                    style: const TextStyle(
                                        fontWeight: FontWeight.bold),
                                  ),
                                  const SizedBox(height: 3),
                                  Text(
                                    data['email'] as String? ?? '',
                                    style: const TextStyle(
                                        color: Colors.black54, fontSize: 12),
                                  ),
                                ],
                              ),
                            ),
                            if (isAdmin)
                              const Chip(label: Text('مدير'))
                            else
                              Chip(label: Text(verified ? 'موثق' : 'غير موثق')),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Text(data['specialty'] as String? ?? '',
                            style: const TextStyle(color: Colors.black87)),
                        Text(data['city'] as String? ?? '',
                            style: const TextStyle(color: Colors.black54)),
                        const SizedBox(height: 12),
                        if (!isAdmin)
                          SizedBox(
                            width: double.infinity,
                            child: verified
                                ? OutlinedButton.icon(
                                    onPressed: () =>
                                        _setVerified(doc.reference, false),
                                    icon:
                                        const Icon(Icons.remove_circle_outline),
                                    label: const Text('إلغاء التوثيق'),
                                  )
                                : FilledButton.icon(
                                    style: FilledButton.styleFrom(
                                        backgroundColor: _green),
                                    onPressed: () =>
                                        _setVerified(doc.reference, true),
                                    icon: const Icon(Icons.verified),
                                    label: const Text('توثيق العضو'),
                                  ),
                          ),
                      ],
                    ),
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }
}

class AdminAnnouncementsScreen extends StatefulWidget {
  const AdminAnnouncementsScreen({super.key});

  @override
  State<AdminAnnouncementsScreen> createState() =>
      _AdminAnnouncementsScreenState();
}

class _AdminAnnouncementsScreenState extends State<AdminAnnouncementsScreen> {
  final _titleController = TextEditingController();
  final _bodyController = TextEditingController();
  bool _saving = false;

  @override
  void dispose() {
    _titleController.dispose();
    _bodyController.dispose();
    super.dispose();
  }

  Future<void> _addAnnouncement() async {
    final title = _titleController.text.trim();
    final body = _bodyController.text.trim();
    if (title.isEmpty || body.isEmpty || _saving) return;

    setState(() => _saving = true);
    try {
      await FirebaseFirestore.instance.collection('announcements').add({
        'title': title,
        'body': body,
        'active': true,
        'createdAt': FieldValue.serverTimestamp(),
        'createdBy':
            FirebaseAuth.instance.currentUser?.email ?? _ownerAdminEmail,
      });

      _titleController.clear();
      _bodyController.clear();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('تم نشر الإعلان')),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('تعذر نشر الإعلان')),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(title: const Text('إدارة الإعلانات'), centerTitle: true),
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Card(
              color: Colors.white,
              elevation: 0,
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('إعلان جديد',
                        style: TextStyle(
                            fontSize: 18, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 12),
                    _ProfileTextField(
                        controller: _titleController,
                        label: 'عنوان الإعلان',
                        icon: Icons.campaign_outlined),
                    TextField(
                      controller: _bodyController,
                      minLines: 3,
                      maxLines: 6,
                      decoration: InputDecoration(
                        labelText: 'نص الإعلان',
                        filled: true,
                        fillColor: Colors.white,
                        border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12)),
                      ),
                    ),
                    const SizedBox(height: 12),
                    FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: _green,
                        minimumSize: const Size.fromHeight(50),
                      ),
                      onPressed: _saving ? null : _addAnnouncement,
                      icon: _saving
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2))
                          : const Icon(Icons.publish),
                      label: Text(_saving ? 'جاري النشر...' : 'نشر الإعلان'),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            const Text('الإعلانات الحالية',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 10),
            StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: FirebaseFirestore.instance
                  .collection('announcements')
                  .orderBy('createdAt', descending: true)
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                final docs = snapshot.data?.docs ?? [];
                if (docs.isEmpty) {
                  return const _InfoBanner(
                    icon: Icons.campaign_outlined,
                    text: 'لا توجد إعلانات بعد',
                  );
                }

                return Column(
                  children: [
                    for (final doc in docs)
                      AdminAnnouncementCard(document: doc),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class AdminEventsScreen extends StatefulWidget {
  const AdminEventsScreen({super.key});

  @override
  State<AdminEventsScreen> createState() => _AdminEventsScreenState();
}

class _AdminEventsScreenState extends State<AdminEventsScreen> {
  final _titleController = TextEditingController();
  final _dateController = TextEditingController();
  final _locationController = TextEditingController();
  final _detailsController = TextEditingController();
  bool _saving = false;

  @override
  void dispose() {
    _titleController.dispose();
    _dateController.dispose();
    _locationController.dispose();
    _detailsController.dispose();
    super.dispose();
  }

  Future<void> _addEvent() async {
    final title = _titleController.text.trim();
    final date = _dateController.text.trim();
    if (title.isEmpty || date.isEmpty || _saving) return;

    setState(() => _saving = true);
    try {
      await FirebaseFirestore.instance.collection('events').add({
        'title': title,
        'eventDateText': date,
        'location': _locationController.text.trim(),
        'details': _detailsController.text.trim(),
        'active': true,
        'createdAt': FieldValue.serverTimestamp(),
        'createdBy':
            FirebaseAuth.instance.currentUser?.email ?? _ownerAdminEmail,
      });

      _titleController.clear();
      _dateController.clear();
      _locationController.clear();
      _detailsController.clear();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('تمت إضافة المناسبة')),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('تعذر إضافة المناسبة')),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(title: const Text('إدارة المناسبات'), centerTitle: true),
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Card(
              color: Colors.white,
              elevation: 0,
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('مناسبة جديدة',
                        style: TextStyle(
                            fontSize: 18, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 12),
                    _ProfileTextField(
                        controller: _titleController,
                        label: 'عنوان المناسبة',
                        icon: Icons.event_outlined),
                    _ProfileTextField(
                        controller: _dateController,
                        label: 'التاريخ',
                        icon: Icons.calendar_today_outlined),
                    _ProfileTextField(
                        controller: _locationController,
                        label: 'المكان',
                        icon: Icons.location_on_outlined),
                    TextField(
                      controller: _detailsController,
                      minLines: 3,
                      maxLines: 6,
                      decoration: InputDecoration(
                        labelText: 'التفاصيل',
                        filled: true,
                        fillColor: Colors.white,
                        border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12)),
                      ),
                    ),
                    const SizedBox(height: 12),
                    FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: _green,
                        minimumSize: const Size.fromHeight(50),
                      ),
                      onPressed: _saving ? null : _addEvent,
                      icon: _saving
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2))
                          : const Icon(Icons.add),
                      label:
                          Text(_saving ? 'جاري الإضافة...' : 'إضافة المناسبة'),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            const Text('المناسبات الحالية',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 10),
            StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: FirebaseFirestore.instance
                  .collection('events')
                  .orderBy('eventDateText')
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                final docs = snapshot.data?.docs ?? [];
                if (docs.isEmpty) {
                  return const _InfoBanner(
                    icon: Icons.event_outlined,
                    text: 'لا توجد مناسبات بعد',
                  );
                }

                return Column(
                  children: [
                    for (final doc in docs) AdminEventCard(document: doc),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class AdminEventCard extends StatelessWidget {
  const AdminEventCard({required this.document, super.key});
  final QueryDocumentSnapshot<Map<String, dynamic>> document;

  @override
  Widget build(BuildContext context) {
    final data = document.data();
    final active = data['active'] != false;

    return Card(
      color: Colors.white,
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    data['title'] as String? ?? 'مناسبة',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
                Chip(label: Text(active ? 'نشطة' : 'مخفية')),
              ],
            ),
            const SizedBox(height: 8),
            Text(data['eventDateText'] as String? ?? ''),
            Text(data['location'] as String? ?? '',
                style: const TextStyle(color: Colors.black54)),
            const SizedBox(height: 8),
            Text(data['details'] as String? ?? ''),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => document.reference.set({
                      'active': !active,
                    }, SetOptions(merge: true)),
                    icon:
                        Icon(active ? Icons.visibility_off : Icons.visibility),
                    label: Text(active ? 'إخفاء' : 'إظهار'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => document.reference.delete(),
                    icon: const Icon(Icons.delete_outline),
                    label: const Text('حذف'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class AdminAnnouncementCard extends StatelessWidget {
  const AdminAnnouncementCard({required this.document, super.key});
  final QueryDocumentSnapshot<Map<String, dynamic>> document;

  @override
  Widget build(BuildContext context) {
    final data = document.data();
    final active = data['active'] != false;

    return Card(
      color: Colors.white,
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    data['title'] as String? ?? 'إعلان',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
                Chip(label: Text(active ? 'نشط' : 'مخفي')),
              ],
            ),
            const SizedBox(height: 8),
            Text(data['body'] as String? ?? ''),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => document.reference.set({
                      'active': !active,
                    }, SetOptions(merge: true)),
                    icon:
                        Icon(active ? Icons.visibility_off : Icons.visibility),
                    label: Text(active ? 'إخفاء' : 'إظهار'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => document.reference.delete(),
                    icon: const Icon(Icons.delete_outline),
                    label: const Text('حذف'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// ignore: unused_element
Future<void> _openAdminReview(BuildContext context) async {
  final allowed = await _ensureAdmin(context);

  if (!context.mounted) return;
  if (allowed == true) {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const AdminReviewScreen()),
    );
  } else if (allowed == false) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('كلمة سر المدير غير صحيحة')),
    );
  }
}

// ignore: unused_element
Future<void> _openAdminJobs(BuildContext context) async {
  final allowed = await _ensureAdmin(context);
  if (!context.mounted) return;

  if (allowed == true) {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const AdminJobsScreen()),
    );
  } else if (allowed == false) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('كلمة سر المدير غير صحيحة')),
    );
  }
}

Future<bool?> _ensureAdmin(BuildContext context) async {
  final uid = FirebaseAuth.instance.currentUser?.uid;
  if (uid == null) return false;
  if (!_isOwnerAdminEmail) return false;
  await _markCurrentUserAdmin();
  return true;
}

Future<void> _markCurrentUserAdmin() async {
  final uid = FirebaseAuth.instance.currentUser?.uid;
  if (uid == null) return;
  if (!_isOwnerAdminEmail) return;

  try {
    await FirebaseFirestore.instance.collection('members').doc(uid).set({
      'role': 'admin',
      'adminActivatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  } catch (_) {
    // صلاحية المدير في التطبيق تعتمد على الإيميل، والحفظ في Firestore دعم إضافي.
  }
}

class TribeNode {
  const TribeNode({
    required this.name,
    required this.subtitle,
    required this.children,
  });

  final String name;
  final String subtitle;
  final List<TribeNode> children;
}

const _tribeRoot = TribeNode(
  name: 'البوشعبان',
  subtitle: 'القبيلة',
  children: [
    TribeNode(
      name: 'العفادلة',
      subtitle: 'فخذ من البوشعبان',
      children: [
        TribeNode(
          name: 'الغانم الضاهر',
          subtitle: 'فخذ من العفادلة',
          children: [
            TribeNode(
              name: 'الناصر',
              subtitle: 'فخذ من الغانم الضاهر',
              children: [],
            ),
          ],
        ),
      ],
    ),
  ],
);

class TribeTreeScreen extends StatefulWidget {
  const TribeTreeScreen({super.key});

  @override
  State<TribeTreeScreen> createState() => _TribeTreeScreenState();
}

class _TribeTreeScreenState extends State<TribeTreeScreen> {
  final List<TribeNode> _path = [_tribeRoot];

  TribeNode get _current => _path.last;
  List<String> get _pathNames => _path.map((node) => node.name).toList();

  void _openNode(TribeNode node) {
    setState(() => _path.add(node));
  }

  void _goBackTo(int index) {
    setState(() => _path.removeRange(index + 1, _path.length));
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(title: const Text('شجرة القبيلة'), centerTitle: true),
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _TribeHeader(path: _pathNames),
            const SizedBox(height: 14),
            _TribePathCard(path: _path, onTap: _goBackTo),
            const SizedBox(height: 16),
            if (_current.children.isNotEmpty) ...[
              Text(
                'اختر الفخذ التالي من ${_current.name}',
                style:
                    const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 10),
              for (final node in _current.children)
                Card(
                  elevation: 0,
                  color: Colors.white,
                  child: ListTile(
                    leading: const CircleAvatar(
                      backgroundColor: Color(0xFFEAF5E9),
                      child: Icon(Icons.hub_outlined, color: _green),
                    ),
                    title: Text(
                      node.name,
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    subtitle: Text(node.subtitle),
                    trailing: const Icon(Icons.chevron_left),
                    onTap: () => _openNode(node),
                  ),
                ),
            ] else ...[
              _TribeTerminalIntro(path: _pathNames),
              const SizedBox(height: 12),
              _InfoBanner(
                icon: Icons.edit_note,
                text:
                    'أنت الآن داخل ${_pathNames.join(' ← ')}. سجل نسبك هنا وسيتم ربط الإخوة تلقائياً عند تطابق اسم الأب.',
              ),
              const SizedBox(height: 12),
              FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: _green,
                  minimumSize: const Size.fromHeight(52),
                ),
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => RegisterLineageScreen(path: _pathNames),
                  ),
                ),
                icon: const Icon(Icons.person_add_alt_1),
                label: const Text('تسجيل نسبي في هذا الفخذ'),
              ),
              const SizedBox(height: 10),
              MyLineageRequests(path: _pathNames),
              const SizedBox(height: 10),
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(50),
                ),
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => TribeTreeDiagramScreen(path: _pathNames),
                  ),
                ),
                icon: const Icon(Icons.account_tree_outlined),
                label: const Text('عرض رسم الشجرة'),
              ),
              const SizedBox(height: 16),
              if (_isOwnerAdminEmail) ...[
                _PendingLineageCountCard(path: _pathNames),
                const SizedBox(height: 16),
              ],
              TribeLineageGroups(path: _pathNames),
            ],
          ],
        ),
      ),
    );
  }
}

class _TribeHeader extends StatelessWidget {
  const _TribeHeader({required this.path});

  final List<String> path;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(colors: [_green, _darkGreen]),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          const CircleAvatar(
            radius: 28,
            backgroundColor: Colors.white,
            child: Icon(Icons.account_tree, color: _green, size: 30),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'شجرة قبيلة البوشعبان',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 21,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  path.join(' â†گ '),
                  style: const TextStyle(color: Color(0xFFE5D38D)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _TribePathCard extends StatelessWidget {
  const _TribePathCard({required this.path, required this.onTap});

  final List<TribeNode> path;
  final ValueChanged<int> onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      color: Colors.white,
      elevation: 0,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(Icons.route_outlined, color: _green),
                SizedBox(width: 8),
                Text(
                  'مسار الشجرة الحالي',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (var index = 0; index < path.length; index++)
                  ActionChip(
                    label: Text(path[index].name),
                    avatar: Icon(
                      index == 0
                          ? Icons.account_tree
                          : Icons.arrow_back_ios_new,
                      size: 16,
                    ),
                    onPressed: () => onTap(index),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _TribeTerminalIntro extends StatelessWidget {
  const _TribeTerminalIntro({required this.path});

  final List<String> path;

  @override
  Widget build(BuildContext context) {
    final branchName = path.isEmpty ? 'هذا الفخذ' : path.last;
    return Card(
      color: const Color(0xFFEAF5E9),
      elevation: 0,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const CircleAvatar(
              backgroundColor: Colors.white,
              child: Icon(Icons.verified_outlined, color: _green),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'وصلت إلى فخذ $branchName',
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 5),
                  const Text(
                    'سجل نسبك الكامل هنا، وسيبقى الطلب قيد المراجعة حتى يعتمد من كبار القبيلة. بعد القبول سيظهر الاسم في الرسم الشجري.',
                    style: TextStyle(height: 1.45, color: Colors.black87),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PendingLineageCountCard extends StatelessWidget {
  const _PendingLineageCountCard({required this.path});

  final List<String> path;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance.collection('familyMembers').snapshots(),
      builder: (context, snapshot) {
        final docs = snapshot.data?.docs ?? [];
        final count = docs.where((doc) {
          final data = doc.data();
          final savedPath = List<String>.from(data['tribePath'] ?? []);
          return data['status'] == 'pending' && savedPath.join('|') == path.join('|');
        }).length;

        return Card(
          color: Colors.white,
          elevation: 0,
          child: ListTile(
            leading: const CircleAvatar(
              backgroundColor: Color(0xFFFFF4DF),
              child: Icon(Icons.fact_check_outlined, color: _green),
            ),
            title: const Text(
              'طلبات نسب بانتظار المراجعة',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            subtitle: Text('$count طلب في هذا الفخذ'),
            trailing: const Icon(Icons.chevron_left),
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => const AdminLineageRequestsScreen(),
              ),
            ),
          ),
        );
      },
    );
  }
}

List<String> _lineageListFromData(Map<String, dynamic> data) {
  return List<String>.from(data['lineageNames'] ?? [])
      .map((name) => name.trim())
      .where((name) => name.isNotEmpty)
      .toList();
}

List<String> _lineageWithAnchor(List<String> names, String anchorName) {
  final cleaned = names
      .map((name) => name.trim())
      .where((name) => name.isNotEmpty)
      .toList();
  if (cleaned.isEmpty) return cleaned;

  final normalizedAnchor = anchorName.trim();
  if (normalizedAnchor.isEmpty) return cleaned;
  if (cleaned.last == normalizedAnchor) return cleaned;

  return [...cleaned, normalizedAnchor];
}

String _fatherIdentityKey(Map<String, dynamic> data) {
  final lineage = _lineageListFromData(data);
  if (lineage.length >= 2) return lineage.skip(1).join('|');

  final fatherName = (data['fatherName'] as String?)?.trim();
  return fatherName == null || fatherName.isEmpty ? 'غير محدد' : fatherName;
}

String _fatherIdentityLabel(Map<String, dynamic> data) {
  final lineage = _lineageListFromData(data);
  if (lineage.length >= 2) return lineage.skip(1).join(' بن ');

  final fatherName = (data['fatherName'] as String?)?.trim();
  return fatherName == null || fatherName.isEmpty ? 'غير محدد' : fatherName;
}

String _cleanPhoneNumber(String value) {
  return value.replaceAll(RegExp(r'[^0-9+]'), '');
}

Future<void> _openPhoneContact(BuildContext context, String phone) async {
  final cleaned = _cleanPhoneNumber(phone);
  if (cleaned.isEmpty) return;
  final uri = Uri(scheme: 'tel', path: cleaned);
  if (!await launchUrl(uri)) {
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('تعذر فتح الاتصال')),
    );
  }
}

Future<void> _openWhatsAppContact(BuildContext context, String phone) async {
  final cleaned = _cleanPhoneNumber(phone);
  if (cleaned.isEmpty) return;
  final uri = Uri.parse('https://wa.me/${cleaned.replaceFirst('+', '')}');
  if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('تعذر فتح واتساب')),
    );
  }
}

void _showLineageProfile(
  BuildContext context,
  Map<String, dynamic> data, {
  VoidCallback? onDelete,
}) {
  final lineage = _lineageListFromData(data);
  final path = List<String>.from(data['tribePath'] ?? []);
  final status = data['status'] as String? ?? 'approved';
  final residence = data['residence'] as String? ?? '';
  final rejectionReason = data['rejectionReason'] as String? ?? '';
  final notes = data['notes'] as String? ?? '';
  final profileImageUrl = (data['profileImageUrl'] as String?)?.trim() ?? '';
  final bio = (data['bio'] as String?)?.trim() ?? '';
  final profession = (data['profession'] as String?)?.trim() ?? '';
  final phone = (data['phone'] as String?)?.trim() ?? '';
  final whatsapp = (data['whatsapp'] as String?)?.trim() ?? '';
  final showPrivate = _isOwnerAdminEmail || data['ownerId'] == _currentMemberId;

  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (sheetContext) => Directionality(
      textDirection: TextDirection.rtl,
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          20,
          20,
          20 + MediaQuery.of(sheetContext).viewInsets.bottom,
        ),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  CircleAvatar(
                    radius: 26,
                    backgroundColor: const Color(0xFFEAF5E9),
                    backgroundImage: profileImageUrl.isEmpty
                        ? null
                        : NetworkImage(profileImageUrl),
                    child: profileImageUrl.isEmpty
                        ? const Icon(Icons.person_outline, color: _green)
                        : null,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      data['memberName'] as String? ?? 'عضو',
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  Chip(
                    label: Text(
                      status == 'approved'
                          ? 'مقبول'
                          : status == 'rejected'
                              ? 'مرفوض'
                              : 'قيد المراجعة',
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              _ProfileDetailRow(
                icon: Icons.account_tree_outlined,
                title: 'النسب الكامل',
                value: lineage.isEmpty ? 'غير محدد' : lineage.join(' بن '),
              ),
              _ProfileDetailRow(
                icon: Icons.hub_outlined,
                title: 'المسار',
                value: path.isEmpty ? 'غير محدد' : path.join(' ← '),
              ),
              _ProfileDetailRow(
                icon: Icons.verified_outlined,
                title: 'نوع الاسم',
                value: status == 'approved'
                    ? 'شخص مسجل ومعتمد'
                    : 'طلب غير معتمد بعد',
              ),
              if (showPrivate && residence.isNotEmpty)
                _ProfileDetailRow(
                  icon: Icons.location_on_outlined,
                  title: 'مكان الإقامة',
                  value: residence,
                ),
              if (profession.isNotEmpty)
                _ProfileDetailRow(
                  icon: Icons.work_outline,
                  title: 'المهنة',
                  value: profession,
                ),
              if (bio.isNotEmpty)
                _ProfileDetailRow(
                  icon: Icons.badge_outlined,
                  title: 'نبذة عنه',
                  value: bio,
                ),
              if (phone.isNotEmpty || whatsapp.isNotEmpty) ...[
                const SizedBox(height: 4),
                Row(
                  children: [
                    if (phone.isNotEmpty)
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => _openPhoneContact(context, phone),
                          icon: const Icon(Icons.call_outlined),
                          label: const Text('اتصال'),
                        ),
                      ),
                    if (phone.isNotEmpty && whatsapp.isNotEmpty)
                      const SizedBox(width: 8),
                    if (whatsapp.isNotEmpty)
                      Expanded(
                        child: FilledButton.icon(
                          style: FilledButton.styleFrom(
                            backgroundColor: _green,
                          ),
                          onPressed: () =>
                              _openWhatsAppContact(context, whatsapp),
                          icon: const Icon(Icons.chat_outlined),
                          label: const Text('واتساب'),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
              ],
              if (status == 'rejected' && rejectionReason.isNotEmpty)
                _ProfileDetailRow(
                  icon: Icons.info_outline,
                  title: 'سبب الرفض',
                  value: rejectionReason,
                ),
              if (notes.isNotEmpty)
                _ProfileDetailRow(
                  icon: Icons.notes_outlined,
                  title: 'ملاحظات',
                  value: notes,
                ),
              if (onDelete != null) ...[
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.red,
                    minimumSize: const Size.fromHeight(48),
                  ),
                  onPressed: () {
                    Navigator.of(sheetContext).pop();
                    onDelete();
                  },
                  icon: const Icon(Icons.delete_outline),
                  label: const Text('حذف التسجيل'),
                ),
              ],
            ],
          ),
        ),
      ),
    ),
  );
}

class _ProfileDetailRow extends StatelessWidget {
  const _ProfileDetailRow({
    required this.icon,
    required this.title,
    required this.value,
  });

  final IconData icon;
  final String title;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: _green, size: 22),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: Colors.black54,
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  value,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class TribeLineageGroups extends StatelessWidget {
  const TribeLineageGroups({required this.path, super.key});

  final List<String> path;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream:
          FirebaseFirestore.instance.collection('familyMembers').snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        if (snapshot.hasError) {
          return const _InfoBanner(
            icon: Icons.error_outline,
            text: 'تعذر تحميل المسجلين في هذا الفخذ',
          );
        }

        final docs = snapshot.data?.docs ?? [];
        final filtered = docs.where((doc) {
          final data = doc.data();
          final savedPath = List<String>.from(data['tribePath'] ?? []);
          return data['status'] == 'approved' &&
              data['terminalBranch'] == path.last &&
              savedPath.join('|') == path.join('|');
        }).toList();

        if (filtered.isEmpty) {
          return const _InfoBanner(
            icon: Icons.people_outline,
            text: 'لا يوجد أعضاء مسجلون في هذا الفخذ بعد',
          );
        }

        final groups =
            <String, List<QueryDocumentSnapshot<Map<String, dynamic>>>>{};
        final groupLabels = <String, String>{};
        for (final doc in filtered) {
          final data = doc.data();
          final groupKey = _fatherIdentityKey(data);
          groupLabels[groupKey] = _fatherIdentityLabel(data);
          groups.putIfAbsent(groupKey, () => []).add(doc);
        }

        final fathers = groups.keys.toList()
          ..sort((a, b) => groupLabels[a]!.compareTo(groupLabels[b]!));

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'المسجلون حسب الأب',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),
            for (final fatherKey in fathers)
              Card(
                elevation: 0,
                color: Colors.white,
                margin: const EdgeInsets.only(bottom: 12),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const CircleAvatar(
                            backgroundColor: Color(0xFFEAF5E9),
                            child: Icon(Icons.family_restroom, color: _green),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'أبناء ${groupLabels[fatherKey]}',
                              style: const TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          Chip(label: Text('${groups[fatherKey]!.length}')),
                        ],
                      ),
                      const SizedBox(height: 8),
                      for (final doc in groups[fatherKey]!)
                        _LineageMemberTile(document: doc),
                    ],
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

class MyLineageRequests extends StatelessWidget {
  const MyLineageRequests({required this.path, super.key});

  final List<String> path;

  String _statusText(String status) {
    switch (status) {
      case 'approved':
        return 'تم قبول طلب نسبك';
      case 'rejected':
        return 'تم رفض طلب نسبك';
      default:
        return 'طلبك قيد المراجعة من قبل كبار القبيلة';
    }
  }

  IconData _statusIcon(String status) {
    switch (status) {
      case 'approved':
        return Icons.verified_outlined;
      case 'rejected':
        return Icons.cancel_outlined;
      default:
        return Icons.hourglass_top;
    }
  }

  Color _statusColor(String status) {
    switch (status) {
      case 'approved':
        return _green;
      case 'rejected':
        return Colors.red;
      default:
        return _gold;
    }
  }

  Future<void> _deleteRequest(
    BuildContext context,
    DocumentReference<Map<String, dynamic>> reference,
  ) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          title: const Text('حذف طلب النسب'),
          content: const Text('هل تريد حذف هذا الطلب؟'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('إلغاء'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: Colors.red),
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('حذف'),
            ),
          ],
        ),
      ),
    );
    if (confirm == true) {
      await reference.delete();
    }
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('familyMembers')
          .where('ownerId', isEqualTo: _currentMemberId)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const SizedBox.shrink();
        }

        final docs = snapshot.data?.docs.where((doc) {
              final savedPath =
                  List<String>.from(doc.data()['tribePath'] ?? []);
              return savedPath.join('|') == path.join('|');
            }).toList() ??
            [];

        if (docs.isEmpty) return const SizedBox.shrink();

        docs.sort((a, b) {
          final aStatus = a.data()['status'] as String? ?? 'pending';
          final bStatus = b.data()['status'] as String? ?? 'pending';
          return aStatus.compareTo(bStatus);
        });

        return Column(
          children: [
            for (final doc in docs)
              Builder(
                builder: (context) {
                  final data = doc.data();
                  final status = data['status'] as String? ?? 'pending';
                  final reason = data['rejectionReason'] as String? ?? '';
                  final lineage = _lineageListFromData(data);

                  return Card(
                    elevation: 0,
                    color: Colors.white,
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(
                                _statusIcon(status),
                                color: _statusColor(status),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  _statusText(status),
                                  style: const TextStyle(
                                      fontWeight: FontWeight.bold),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          _ProfileDetailRow(
                            icon: Icons.account_tree_outlined,
                            title: 'النسب المسجل',
                            value: lineage.isEmpty
                                ? 'غير محدد'
                                : lineage.join(' بن '),
                          ),
                          _ProfileDetailRow(
                            icon: Icons.location_on_outlined,
                            title: 'مكان الإقامة',
                            value: data['residence'] as String? ?? 'غير محدد',
                          ),
                          if (status == 'rejected' && reason.isNotEmpty)
                            _ProfileDetailRow(
                              icon: Icons.info_outline,
                              title: 'سبب الرفض',
                              value: reason,
                            ),
                          if (status == 'pending') ...[
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                Expanded(
                                  child: OutlinedButton.icon(
                                    onPressed: () => Navigator.of(context).push(
                                      MaterialPageRoute(
                                        builder: (_) => RegisterLineageScreen(
                                          path: path,
                                          document: doc,
                                        ),
                                      ),
                                    ),
                                    icon: const Icon(Icons.edit_outlined),
                                    label: const Text('تعديل الطلب'),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: OutlinedButton.icon(
                                    style: OutlinedButton.styleFrom(
                                      foregroundColor: Colors.red,
                                    ),
                                    onPressed: () =>
                                        _deleteRequest(context, doc.reference),
                                    icon: const Icon(Icons.delete_outline),
                                    label: const Text('حذف'),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ],
                      ),
                    ),
                  );
                },
              ),
          ],
        );
      },
    );
  }
}

class _LineageMemberTile extends StatelessWidget {
  const _LineageMemberTile({required this.document});

  final QueryDocumentSnapshot<Map<String, dynamic>> document;

  @override
  Widget build(BuildContext context) {
    final data = document.data();
    final lineage = List<String>.from(data['lineageNames'] ?? []);
    final ownerId = data['ownerId'] as String?;
    final canEdit = ownerId == _currentMemberId || _isOwnerAdminEmail;

    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: const Icon(Icons.person_outline, color: _green),
      title: Text(data['memberName'] as String? ?? 'عضو'),
      subtitle: Text(lineage.isEmpty ? '' : lineage.join(' بن ')),
      onTap: () => _showLineageProfile(
        context,
        data,
        onDelete: canEdit ? () => document.reference.delete() : null,
      ),
      trailing: canEdit
          ? IconButton(
              tooltip: 'حذف التسجيل',
              onPressed: () => document.reference.delete(),
              icon: const Icon(Icons.delete_outline),
            )
          : null,
    );
  }
}

class TribeTreeDiagramScreen extends StatefulWidget {
  const TribeTreeDiagramScreen({required this.path, super.key});

  final List<String> path;

  @override
  State<TribeTreeDiagramScreen> createState() => _TribeTreeDiagramScreenState();
}

class _TribeTreeDiagramScreenState extends State<TribeTreeDiagramScreen> {
  final _treeController = TransformationController();
  double _treeScale = 1;

  @override
  void dispose() {
    _treeController.dispose();
    super.dispose();
  }

  void _setTreeScale(double scale) {
    final next = scale.clamp(0.25, 2.6).toDouble();
    setState(() => _treeScale = next);
    _treeController.value = Matrix4.identity()
      ..setEntry(0, 0, next)
      ..setEntry(1, 1, next);
  }

  void _resetTreeView() {
    setState(() => _treeScale = 1);
    _treeController.value = Matrix4.identity();
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(title: const Text('رسم الشجرة'), centerTitle: true),
        body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: FirebaseFirestore.instance
              .collection('familyMembers')
              .snapshots(),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }

            if (snapshot.hasError) {
              return const Padding(
                padding: EdgeInsets.all(16),
                child: _InfoBanner(
                  icon: Icons.error_outline,
                  text: 'تعذر تحميل رسم الشجرة',
                ),
              );
            }

            final docs = snapshot.data?.docs ?? [];
            final filtered = docs.where((doc) {
              final data = doc.data();
              final savedPath = List<String>.from(data['tribePath'] ?? []);
              return data['status'] == 'approved' &&
                  data['terminalBranch'] == widget.path.last &&
                  savedPath.join('|') == widget.path.join('|');
            }).toList();

            final root = _DiagramNode(widget.path.last);
            for (final doc in filtered) {
              final data = doc.data();
              final lineage = List<String>.from(data['lineageNames'] ?? []);
              root.addLineage(_lineageWithAnchor(lineage, widget.path.last), data);
            }

            final canvasWidth = math.max(900.0, root.leafCount * 230.0 + 260);
            final canvasHeight = math.max(760.0, 390.0 + root.depth * 92.0);
            final layout = _DiagramLayout.calculate(
              path: widget.path,
              root: root,
              width: canvasWidth,
            );

            return Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                  child: _InfoBanner(
                    icon: Icons.touch_app_outlined,
                    text:
                        'حرّك الرسم بإصبعك وكبّره بإصبعين. عند زيادة العدد إلى مئات الأشخاص سيبقى الرسم قابلاً للتحريك والقراءة.',
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                  child: Row(
                    children: [
                      IconButton.filledTonal(
                        tooltip: 'تكبير',
                        onPressed: () => _setTreeScale(_treeScale + 0.2),
                        icon: const Icon(Icons.add),
                      ),
                      const SizedBox(width: 8),
                      IconButton.filledTonal(
                        tooltip: 'تصغير',
                        onPressed: () => _setTreeScale(_treeScale - 0.2),
                        icon: const Icon(Icons.remove),
                      ),
                      const SizedBox(width: 8),
                      OutlinedButton.icon(
                        onPressed: _resetTreeView,
                        icon: const Icon(Icons.center_focus_strong_outlined),
                        label: const Text('إعادة الضبط'),
                      ),
                      const Spacer(),
                      Text('${(_treeScale * 100).round()}%'),
                    ],
                  ),
                ),
                Expanded(
                  child: InteractiveViewer(
                    transformationController: _treeController,
                    constrained: false,
                    minScale: 0.18,
                    maxScale: 3,
                    boundaryMargin: const EdgeInsets.all(600),
                    child: SizedBox(
                      width: canvasWidth,
                      height: canvasHeight,
                      child: Stack(
                        children: [
                          CustomPaint(
                            size: Size(canvasWidth, canvasHeight),
                            painter: _TribeDiagramPainter(
                              path: widget.path,
                              root: root,
                              layout: layout,
                            ),
                          ),
                          for (final entry in layout.positions.entries)
                            if (entry.key.profileData != null)
                              Positioned(
                                left: entry.value.dx - 90,
                                top: entry.value.dy - 36,
                                width: 180,
                                height: 72,
                                child: _DiagramPersonCard(
                                  node: entry.key,
                                  onTap: () => _showLineageProfile(
                                    context,
                                    entry.key.profileData!,
                                  ),
                                ),
                              ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _DiagramPersonCard extends StatelessWidget {
  const _DiagramPersonCard({
    required this.node,
    required this.onTap,
  });

  final _DiagramNode node;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final data = node.profileData ?? {};
    final imageUrl = (data['profileImageUrl'] as String?)?.trim() ?? '';
    final profession = (data['profession'] as String?)?.trim() ?? '';
    return Material(
      color: Colors.white,
      elevation: 2,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: _gold),
          ),
          child: Row(
            children: [
              CircleAvatar(
                radius: 20,
                backgroundColor: const Color(0xFFEAF5E9),
                backgroundImage: imageUrl.isEmpty ? null : NetworkImage(imageUrl),
                child: imageUrl.isEmpty
                    ? const Icon(Icons.person_outline, color: _green, size: 20)
                    : null,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      node.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 12,
                      ),
                    ),
                    Text(
                      profession.isEmpty
                          ? 'اضغط للتفاصيل'
                          : profession,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.black54,
                        fontSize: 10,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DiagramNode {
  _DiagramNode(this.name);

  final String name;
  final Map<String, _DiagramNode> children = {};
  int registeredCount = 0;
  Map<String, dynamic>? profileData;

  List<_DiagramNode> get sortedChildren {
    return children.values.toList()..sort((a, b) => a.name.compareTo(b.name));
  }

  int get leafCount {
    if (children.isEmpty) return 1;
    return children.values.fold(0, (total, child) => total + child.leafCount);
  }

  int get depth {
    if (children.isEmpty) return 1;
    return 1 +
        children.values.fold(0, (maxDepth, child) {
          return math.max(maxDepth, child.depth);
        });
  }

  void addLineage(List<String> lineage, Map<String, dynamic> data) {
    if (lineage.isEmpty) return;

    final fromAnchorToMember = lineage.reversed.toList();
    var node = this;
    for (final name in fromAnchorToMember.skip(1)) {
      node = node.children.putIfAbsent(name, () => _DiagramNode(name));
    }
    node.registeredCount++;
    node.profileData ??= data;
  }
}

class _DiagramLayout {
  const _DiagramLayout({
    required this.positions,
    required this.branchStart,
  });

  final Map<_DiagramNode, Offset> positions;
  final Offset branchStart;

  static _DiagramLayout calculate({
    required List<String> path,
    required _DiagramNode root,
    required double width,
  }) {
    final centerX = width / 2;
    final treeTop = 38.0 + path.length * 78.0 + 34.0;
    final branchStart = Offset(centerX, treeTop - 72);
    final positions = <_DiagramNode, Offset>{};
    var leafIndex = 0;
    const leafSpacing = 220.0;
    const levelSpacing = 92.0;
    final totalTreeWidth = (root.leafCount - 1) * leafSpacing;
    final firstLeafX = centerX - totalTreeWidth / 2;

    double place(_DiagramNode node, int level) {
      final children = node.sortedChildren;
      final yPosition = treeTop + level * levelSpacing;
      if (children.isEmpty) {
        final xPosition = firstLeafX + leafIndex * leafSpacing;
        leafIndex++;
        positions[node] = Offset(xPosition, yPosition);
        return xPosition;
      }

      final childXs = <double>[
        for (final child in children) place(child, level + 1),
      ];
      final xPosition = (childXs.first + childXs.last) / 2;
      positions[node] = Offset(xPosition, yPosition);
      return xPosition;
    }

    place(root, 0);
    return _DiagramLayout(positions: positions, branchStart: branchStart);
  }
}

class _TribeDiagramPainter extends CustomPainter {
  _TribeDiagramPainter({
    required this.path,
    required this.root,
    required this.layout,
  });

  final List<String> path;
  final _DiagramNode root;
  final _DiagramLayout layout;

  final _linePaint = Paint()
    ..color = const Color(0xFFB8C8BF)
    ..strokeWidth = 2
    ..style = PaintingStyle.stroke;

  final _branchPaint = Paint()
    ..color = _green
    ..strokeWidth = 3
    ..style = PaintingStyle.stroke;

  @override
  void paint(Canvas canvas, Size size) {
    final centerX = size.width / 2;
    var y = 38.0;
    Offset? previous;

    for (var index = 0; index < path.length; index++) {
      final node = Offset(centerX, y);
      if (previous != null) {
        canvas.drawLine(previous, node, _branchPaint);
      }
      _drawNode(
        canvas,
        center: node,
        width: index == 0 ? 190 : 170,
        height: 50,
        text: path[index],
        fill: index == 0 ? _darkGreen : _green,
        textColor: Colors.white,
      );
      previous = Offset(centerX, y + 25);
      y += 78;
    }

    final branchStart = layout.branchStart;
    final positions = layout.positions;

    if (root.children.isEmpty) {
      canvas.drawLine(branchStart, positions[root]!, _linePaint);
      _drawNode(
        canvas,
        center: positions[root]!,
        width: 260,
        height: 58,
        text: 'لا يوجد مسجلون بعد',
        fill: Colors.white,
        textColor: Colors.black87,
        border: _green,
      );
      return;
    }

    canvas.drawLine(branchStart, positions[root]!, _linePaint);
    _drawTreeLines(canvas, root, positions);
    _drawTreeNodes(canvas, root, positions, isRoot: true);
  }

  void _drawTreeLines(
    Canvas canvas,
    _DiagramNode node,
    Map<_DiagramNode, Offset> positions,
  ) {
    final parent = positions[node]!;
    for (final child in node.sortedChildren) {
      final childOffset = positions[child]!;
      final start = Offset(parent.dx, parent.dy + 25);
      final end = Offset(childOffset.dx, childOffset.dy - 25);
      final midY = (start.dy + end.dy) / 2;
      canvas.drawLine(start, Offset(start.dx, midY), _linePaint);
      canvas.drawLine(Offset(start.dx, midY), Offset(end.dx, midY), _linePaint);
      canvas.drawLine(Offset(end.dx, midY), end, _linePaint);
      _drawTreeLines(canvas, child, positions);
    }
  }

  void _drawTreeNodes(
    Canvas canvas,
    _DiagramNode node,
    Map<_DiagramNode, Offset> positions, {
    required bool isRoot,
  }) {
    final offset = positions[node]!;
    _drawNode(
      canvas,
      center: offset,
      width: isRoot ? 176 : 160,
      height: 50,
      text: node.registeredCount > 0 && !isRoot ? '${node.name} ✓' : node.name,
      fill: isRoot
          ? _green
          : node.registeredCount > 0
              ? const Color(0xFFFFF8E6)
              : Colors.white,
      textColor: isRoot ? Colors.white : Colors.black87,
      border: isRoot
          ? null
          : node.registeredCount > 0
              ? _gold
              : const Color(0xFFD8E4DD),
    );

    for (final child in node.sortedChildren) {
      _drawTreeNodes(canvas, child, positions, isRoot: false);
    }
  }

  void _drawNode(
    Canvas canvas, {
    required Offset center,
    required double width,
    required double height,
    required String text,
    required Color fill,
    required Color textColor,
    Color? border,
  }) {
    final rect = Rect.fromCenter(center: center, width: width, height: height);
    final rrect = RRect.fromRectAndRadius(rect, const Radius.circular(14));
    canvas.drawRRect(
      rrect,
      Paint()
        ..color = fill
        ..style = PaintingStyle.fill,
    );
    if (border != null) {
      canvas.drawRRect(
        rrect,
        Paint()
          ..color = border
          ..strokeWidth = 1.4
          ..style = PaintingStyle.stroke,
      );
    }

    final painter = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          color: textColor,
          fontSize: 15,
          fontWeight: FontWeight.bold,
        ),
      ),
      textAlign: TextAlign.center,
      textDirection: TextDirection.rtl,
      maxLines: 2,
      ellipsis: '...',
    )..layout(maxWidth: width - 18);
    painter.paint(
      canvas,
      Offset(center.dx - painter.width / 2, center.dy - painter.height / 2),
    );
  }

  @override
  bool shouldRepaint(covariant _TribeDiagramPainter oldDelegate) {
    return oldDelegate.path != path || oldDelegate.root != root;
  }
}

class RegisterLineageScreen extends StatefulWidget {
  const RegisterLineageScreen({required this.path, this.document, super.key});

  final List<String> path;
  final QueryDocumentSnapshot<Map<String, dynamic>>? document;

  @override
  State<RegisterLineageScreen> createState() => _RegisterLineageScreenState();
}

class _RegisterLineageScreenState extends State<RegisterLineageScreen> {
  final _controllers = <TextEditingController>[
    TextEditingController(),
    TextEditingController(),
    TextEditingController(),
    TextEditingController(),
  ];
  final _residenceController = TextEditingController();
  final _profileImageUrlController = TextEditingController();
  final _bioController = TextEditingController();
  final _professionController = TextEditingController();
  final _phoneController = TextEditingController();
  final _whatsappController = TextEditingController();
  final _notesController = TextEditingController();
  String? _proofImageBase64;
  String? _proofImageName;
  bool _saving = false;
  bool get _editing => widget.document != null;

  @override
  void initState() {
    super.initState();
    final data = widget.document?.data();
    if (data == null) return;
    final lineage = _lineageListFromData(data);
    final editableLineage =
        lineage.isNotEmpty && lineage.last == widget.path.last
            ? lineage.take(lineage.length - 1).toList()
            : lineage;
    for (var i = 0; i < editableLineage.length; i++) {
      if (i >= _controllers.length) _controllers.add(TextEditingController());
      _controllers[i].text = editableLineage[i];
    }
    _residenceController.text = data['residence'] as String? ?? '';
    _profileImageUrlController.text = data['profileImageUrl'] as String? ?? '';
    _bioController.text = data['bio'] as String? ?? '';
    _professionController.text = data['profession'] as String? ?? '';
    _phoneController.text = data['phone'] as String? ?? '';
    _whatsappController.text = data['whatsapp'] as String? ?? '';
    _notesController.text = data['notes'] as String? ?? '';
    _proofImageBase64 = data['proofImageBase64'] as String?;
    _proofImageName = data['proofImageName'] as String?;
  }

  @override
  void dispose() {
    for (final controller in _controllers) {
      controller.dispose();
    }
    _residenceController.dispose();
    _profileImageUrlController.dispose();
    _bioController.dispose();
    _professionController.dispose();
    _phoneController.dispose();
    _whatsappController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  void _addGrandfatherField() {
    setState(() => _controllers.add(TextEditingController()));
  }

  String _labelFor(int index) {
    if (index == 0) return 'اسمك';
    if (index == 1) return 'اسم الأب';
    if (index == 2) return 'اسم الجد';
    return 'اسم الجد رقم ${index - 1}';
  }

  Future<void> _pickProofImage() async {
    final picked = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      imageQuality: 22,
      maxWidth: 650,
    );
    if (picked == null) return;

    final bytes = await picked.readAsBytes();
    final encoded = base64Encode(bytes);
    if (encoded.length > 750000) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('الصورة كبيرة جداً. اختر صورة أوضح وأصغر من المعرض.'),
        ),
      );
      return;
    }
    if (!mounted) return;
    setState(() {
      _proofImageBase64 = encoded;
      _proofImageName = picked.name;
    });
  }

  Future<void> _save() async {
    final names = _controllers
        .map((controller) => controller.text.trim())
        .where((name) => name.isNotEmpty)
        .toList();

    if (names.length < 2 || _saving) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('اكتب اسمك واسم الأب على الأقل')),
      );
      return;
    }
    final residence = _residenceController.text.trim();
    if (residence.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('اكتب مكان الإقامة للتحقق من الطلب')),
      );
      return;
    }
    if (_proofImageBase64 == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('أرفق صورة الهوية الشخصية أو دفتر العائلة أولاً'),
        ),
      );
      return;
    }
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('سجل الدخول أولاً ثم أرسل طلب النسب')),
      );
      return;
    }

    final fullLineage = _lineageWithAnchor(names, widget.path.last);

    setState(() => _saving = true);
    try {
      final payload = {
        'kind': 'tribeLineage',
        'tribePath': widget.path,
        'terminalBranch': widget.path.last,
        'anchorName': widget.path.last,
        'memberName': fullLineage.first,
        'fatherName': fullLineage.length > 1 ? fullLineage[1] : '',
        'lineageNames': fullLineage,
        'residence': residence,
        'profileImageUrl': _profileImageUrlController.text.trim(),
        'bio': _bioController.text.trim(),
        'profession': _professionController.text.trim(),
        'phone': _phoneController.text.trim(),
        'whatsapp': _whatsappController.text.trim(),
        'proofImageBase64': _proofImageBase64,
        'proofImageName': _proofImageName ?? 'proof.jpg',
        'status': 'pending',
        'notes': _notesController.text.trim(),
        'ownerId': user.uid,
        'updatedAt': FieldValue.serverTimestamp(),
      };

      if (_editing) {
        await widget.document!.reference.set(payload, SetOptions(merge: true));
      } else {
        await FirebaseFirestore.instance.collection('familyMembers').add({
          ...payload,
          'createdAt': FieldValue.serverTimestamp(),
        });
      }

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(_editing
              ? 'تم تعديل طلب النسب'
              : 'طلبك قيد المراجعة من قبل كبار القبيلة'),
        ),
      );
      Navigator.of(context).pop();
    } on FirebaseException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('تعذر تسجيل النسب: ${error.code}')),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('تعذر تسجيل النسب: $error')),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(title: const Text('تسجيل النسب'), centerTitle: true),
        body: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            _InfoBanner(
              icon: Icons.account_tree,
              text:
                  'المسار: ${widget.path.join(' ← ')}. اكتب السلسلة من اسمك ثم الأب ثم الجد، وسيتم ربطها تلقائياً بالثابت ${widget.path.last}.',
            ),
            const SizedBox(height: 14),
            for (var index = 0; index < _controllers.length; index++)
              _ProfileTextField(
                controller: _controllers[index],
                label: _labelFor(index),
                icon: index == 0 ? Icons.person_outline : Icons.man,
              ),
            OutlinedButton.icon(
              onPressed: _addGrandfatherField,
              icon: const Icon(Icons.add),
              label: const Text('إضافة جد آخر'),
            ),
            const SizedBox(height: 12),
            _ProfileTextField(
              controller: _residenceController,
              label: 'مكان الإقامة الحالي',
              icon: Icons.location_on_outlined,
            ),
            _ProfileTextField(
              controller: _professionController,
              label: 'المهنة',
              icon: Icons.work_outline,
            ),
            _ProfileTextField(
              controller: _phoneController,
              label: 'رقم الاتصال',
              icon: Icons.call_outlined,
            ),
            _ProfileTextField(
              controller: _whatsappController,
              label: 'رقم واتساب',
              icon: Icons.chat_outlined,
            ),
            _ProfileTextField(
              controller: _profileImageUrlController,
              label: 'رابط صورة الشخص، اختياري حالياً',
              icon: Icons.image_outlined,
            ),
            TextField(
              controller: _bioController,
              minLines: 3,
              maxLines: 5,
              decoration: InputDecoration(
                labelText: 'نبذة عنه: السيرة، المهنة، مكان السكن',
                prefixIcon: const Icon(Icons.badge_outlined),
                filled: true,
                fillColor: Colors.white,
                border:
                    OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                minimumSize: const Size.fromHeight(52),
              ),
              onPressed: _pickProofImage,
              icon: Icon(
                _proofImageBase64 == null
                    ? Icons.image_outlined
                    : Icons.check_circle,
              ),
              label: Text(
                _proofImageBase64 == null
                    ? 'إرفاق الهوية الشخصية أو دفتر العائلة'
                    : 'تم إرفاق الهوية الشخصية أو دفتر العائلة',
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _notesController,
              minLines: 3,
              maxLines: 5,
              decoration: InputDecoration(
                labelText: 'ملاحظات اختيارية',
                filled: true,
                fillColor: Colors.white,
                border:
                    OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
            const SizedBox(height: 18),
            FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: _green,
                minimumSize: const Size.fromHeight(54),
              ),
              onPressed: _saving ? null : _save,
              icon: _saving
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.save_outlined),
              label: Text(_saving ? 'جاري الحفظ...' : 'تسجيل'),
            ),
          ],
        ),
      ),
    );
  }
}

class FamilyTreeScreen extends StatelessWidget {
  const FamilyTreeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('شجرة العائلة'),
          centerTitle: true,
          actions: [
            AdminOnly(
              child: IconButton(
                tooltip: 'إضافة فرد',
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => const AddFamilyMemberScreen(),
                  ),
                ),
                icon: const Icon(Icons.person_add_alt_1),
              ),
            ),
          ],
        ),
        body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: FirebaseFirestore.instance
              .collection('familyMembers')
              .snapshots(),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }

            if (snapshot.hasError) {
              return const Padding(
                padding: EdgeInsets.all(16),
                child: _InfoBanner(
                  icon: Icons.error_outline,
                  text: 'تعذر تحميل شجرة العائلة',
                ),
              );
            }

            final members = [...snapshot.data?.docs ?? []];
            members.sort((a, b) {
              final aYear = a.data()['birthYear'] as int? ?? 9999;
              final bYear = b.data()['birthYear'] as int? ?? 9999;
              final yearCompare = aYear.compareTo(bYear);
              if (yearCompare != 0) return yearCompare;
              final aName = a.data()['name'] as String? ?? '';
              final bName = b.data()['name'] as String? ?? '';
              return aName.compareTo(bName);
            });

            if (members.isEmpty) {
              return ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  const _FamilyTreeHeader(total: 0),
                  const SizedBox(height: 14),
                  const _InfoBanner(
                    icon: Icons.account_tree_outlined,
                    text: 'لم نضف أفراداً إلى شجرة العائلة بعد',
                  ),
                  const SizedBox(height: 14),
                  AdminOnly(
                    child: FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: _green,
                        minimumSize: const Size.fromHeight(52),
                      ),
                      onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => const AddFamilyMemberScreen(),
                        ),
                      ),
                      icon: const Icon(Icons.person_add_alt_1),
                      label: const Text('إضافة أول فرد'),
                    ),
                  ),
                ],
              );
            }

            return ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: members.length + 1,
              separatorBuilder: (_, __) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                if (index == 0) {
                  return _FamilyTreeHeader(total: members.length);
                }

                final doc = members[index - 1];
                return FamilyMemberCard(document: doc);
              },
            );
          },
        ),
        floatingActionButton: AdminOnly(
          child: FloatingActionButton.extended(
            backgroundColor: _green,
            foregroundColor: Colors.white,
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const AddFamilyMemberScreen()),
            ),
            icon: const Icon(Icons.person_add_alt_1),
            label: const Text('إضافة'),
          ),
        ),
      ),
    );
  }
}

class _FamilyTreeHeader extends StatelessWidget {
  const _FamilyTreeHeader({required this.total});

  final int total;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(colors: [_green, _darkGreen]),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          const CircleAvatar(
            radius: 28,
            backgroundColor: Colors.white,
            child: Icon(Icons.account_tree, color: _green, size: 30),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'شجرة العائلة',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  total == 0 ? 'ابدأ بإضافة الجيل الأول' : '$total فرد مسجل',
                  style: const TextStyle(color: Color(0xFFE5D38D)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class FamilyMemberCard extends StatelessWidget {
  const FamilyMemberCard({required this.document, super.key});

  final QueryDocumentSnapshot<Map<String, dynamic>> document;

  String _yearText(Map<String, dynamic> data) {
    final birthYear = data['birthYear'] as int?;
    final deathYear = data['deathYear'] as int?;
    if (birthYear == null && deathYear == null) return 'السنة غير محددة';
    if (birthYear != null && deathYear != null) {
      return '$birthYear - $deathYear';
    }
    if (birthYear != null) return 'مواليد $birthYear';
    return 'توفي $deathYear';
  }

  @override
  Widget build(BuildContext context) {
    final data = document.data();
    final gender = data['gender'] as String? ?? 'male';
    final name = data['name'] as String? ?? 'فرد من العائلة';
    final relation = data['relation'] as String? ?? 'فرد';
    final fatherName = data['fatherName'] as String? ?? '';
    final motherName = data['motherName'] as String? ?? '';
    final spouseName = data['spouseName'] as String? ?? '';
    final notes = data['notes'] as String? ?? '';

    return Card(
      elevation: 0,
      color: Colors.white,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  backgroundColor: const Color(0xFFEAF5E9),
                  child: Icon(
                    gender == 'female'
                        ? Icons.person_2_outlined
                        : Icons.person_outline,
                    color: _green,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        name,
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        '$relation â€¢ ${_yearText(data)}',
                        style: const TextStyle(
                          color: Colors.black54,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                AdminOnly(
                  child: PopupMenuButton<String>(
                    onSelected: (value) {
                      if (value == 'edit') {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) =>
                                AddFamilyMemberScreen(document: document),
                          ),
                        );
                      } else if (value == 'delete') {
                        document.reference.delete();
                      }
                    },
                    itemBuilder: (_) => const [
                      PopupMenuItem(value: 'edit', child: Text('تعديل')),
                      PopupMenuItem(value: 'delete', child: Text('حذف')),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                if (fatherName.isNotEmpty)
                  _FamilyRelationChip(
                    icon: Icons.man,
                    label: 'الأب: $fatherName',
                  ),
                if (motherName.isNotEmpty)
                  _FamilyRelationChip(
                    icon: Icons.woman,
                    label: 'الأم: $motherName',
                  ),
                if (spouseName.isNotEmpty)
                  _FamilyRelationChip(
                    icon: Icons.favorite_border,
                    label: 'الزوج/الزوجة: $spouseName',
                  ),
              ],
            ),
            if (notes.isNotEmpty) ...[
              const SizedBox(height: 10),
              Text(notes, style: const TextStyle(color: Colors.black87)),
            ],
          ],
        ),
      ),
    );
  }
}

class _FamilyRelationChip extends StatelessWidget {
  const _FamilyRelationChip({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Chip(
      avatar: Icon(icon, size: 18, color: _green),
      label: Text(label),
      backgroundColor: const Color(0xFFF4F7F3),
      side: BorderSide.none,
    );
  }
}

class AddFamilyMemberScreen extends StatefulWidget {
  const AddFamilyMemberScreen({this.document, super.key});

  final QueryDocumentSnapshot<Map<String, dynamic>>? document;

  @override
  State<AddFamilyMemberScreen> createState() => _AddFamilyMemberScreenState();
}

class _AddFamilyMemberScreenState extends State<AddFamilyMemberScreen> {
  final _nameController = TextEditingController();
  final _relationController = TextEditingController();
  final _birthYearController = TextEditingController();
  final _deathYearController = TextEditingController();
  final _fatherController = TextEditingController();
  final _motherController = TextEditingController();
  final _spouseController = TextEditingController();
  final _notesController = TextEditingController();
  String _gender = 'male';
  bool _saving = false;

  bool get _editing => widget.document != null;

  @override
  void initState() {
    super.initState();
    final data = widget.document?.data();
    if (data == null) return;

    _nameController.text = data['name'] as String? ?? '';
    _relationController.text = data['relation'] as String? ?? '';
    _birthYearController.text = (data['birthYear'] as int?)?.toString() ?? '';
    _deathYearController.text = (data['deathYear'] as int?)?.toString() ?? '';
    _fatherController.text = data['fatherName'] as String? ?? '';
    _motherController.text = data['motherName'] as String? ?? '';
    _spouseController.text = data['spouseName'] as String? ?? '';
    _notesController.text = data['notes'] as String? ?? '';
    _gender = data['gender'] as String? ?? 'male';
  }

  @override
  void dispose() {
    _nameController.dispose();
    _relationController.dispose();
    _birthYearController.dispose();
    _deathYearController.dispose();
    _fatherController.dispose();
    _motherController.dispose();
    _spouseController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  int? _parseYear(String value) {
    final trimmed = value.trim();
    if (trimmed.isEmpty) return null;
    return int.tryParse(trimmed);
  }

  Future<void> _save() async {
    final name = _nameController.text.trim();
    if (name.isEmpty || _saving) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('اكتب اسم الفرد أولاً')),
      );
      return;
    }

    setState(() => _saving = true);
    try {
      final data = {
        'name': name,
        'gender': _gender,
        'relation': _relationController.text.trim().isEmpty
            ? 'فرد'
            : _relationController.text.trim(),
        'birthYear': _parseYear(_birthYearController.text),
        'deathYear': _parseYear(_deathYearController.text),
        'fatherName': _fatherController.text.trim(),
        'motherName': _motherController.text.trim(),
        'spouseName': _spouseController.text.trim(),
        'notes': _notesController.text.trim(),
        'updatedAt': FieldValue.serverTimestamp(),
        'updatedBy': _currentMemberId,
      };

      if (_editing) {
        await widget.document!.reference.set(data, SetOptions(merge: true));
      } else {
        await FirebaseFirestore.instance.collection('familyMembers').add({
          ...data,
          'createdAt': FieldValue.serverTimestamp(),
          'createdBy': _currentMemberId,
        });
      }

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(_editing ? 'تم تعديل الفرد' : 'تم إضافة الفرد')),
      );
      Navigator.of(context).pop();
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('تعذر حفظ بيانات الفرد')),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(
          title: Text(_editing ? 'تعديل فرد' : 'إضافة فرد'),
          centerTitle: true,
        ),
        body: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            const Text(
              'بيانات الفرد',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 14),
            _ProfileTextField(
              controller: _nameController,
              label: 'الاسم الكامل',
              icon: Icons.person_outline,
            ),
            DropdownButtonFormField<String>(
              initialValue: _gender,
              decoration: InputDecoration(
                labelText: 'الجنس',
                prefixIcon: const Icon(Icons.wc),
                filled: true,
                fillColor: Colors.white,
                border:
                    OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              ),
              items: const [
                DropdownMenuItem(value: 'male', child: Text('ذكر')),
                DropdownMenuItem(value: 'female', child: Text('أنثى')),
              ],
              onChanged: (value) => setState(() => _gender = value ?? 'male'),
            ),
            const SizedBox(height: 12),
            _ProfileTextField(
              controller: _relationController,
              label: 'الصفة داخل العائلة',
              icon: Icons.badge_outlined,
            ),
            Row(
              children: [
                Expanded(
                  child: _ProfileTextField(
                    controller: _birthYearController,
                    label: 'سنة الميلاد',
                    icon: Icons.cake_outlined,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _ProfileTextField(
                    controller: _deathYearController,
                    label: 'سنة الوفاة',
                    icon: Icons.event_busy_outlined,
                  ),
                ),
              ],
            ),
            _ProfileTextField(
              controller: _fatherController,
              label: 'اسم الأب',
              icon: Icons.man,
            ),
            _ProfileTextField(
              controller: _motherController,
              label: 'اسم الأم',
              icon: Icons.woman,
            ),
            _ProfileTextField(
              controller: _spouseController,
              label: 'اسم الزوج/الزوجة',
              icon: Icons.favorite_border,
            ),
            TextField(
              controller: _notesController,
              minLines: 3,
              maxLines: 5,
              decoration: InputDecoration(
                labelText: 'ملاحظات',
                filled: true,
                fillColor: Colors.white,
                border:
                    OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
            const SizedBox(height: 18),
            FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: _green,
                minimumSize: const Size.fromHeight(54),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              onPressed: _saving ? null : _save,
              icon: _saving
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.save_outlined),
              label: Text(_saving ? 'جاري الحفظ...' : 'حفظ'),
            ),
          ],
        ),
      ),
    );
  }
}

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final _searchController = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('دليل الأعضاء'), centerTitle: true),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance.collection('members').snapshots(),
        builder: (context, snapshot) {
          final docs = snapshot.data?.docs ?? [];
          final members = docs.where((doc) {
            final data = doc.data();
            final name = (data['name'] as String?)?.trim() ?? '';
            final city = (data['city'] as String?)?.trim() ?? '';
            final specialty = (data['specialty'] as String?)?.trim() ?? '';
            if (name.isEmpty) return false;
            if (city.isEmpty || specialty.isEmpty) return false;
            final haystack = [
              name,
              data['specialty'],
              data['city'],
            ].join(' ').toLowerCase();
            return haystack.contains(_query.toLowerCase());
          }).toList()
            ..sort((a, b) {
              final aName = a.data()['name'] as String? ?? '';
              final bName = b.data()['name'] as String? ?? '';
              return aName.compareTo(bName);
            });

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              TextField(
                controller: _searchController,
                onChanged: (value) => setState(() => _query = value.trim()),
                decoration: InputDecoration(
                  hintText: 'ابحث عن اسم أو تخصص أو مدينة',
                  prefixIcon: const Icon(Icons.search),
                  filled: true,
                  fillColor: Colors.white,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              const _InfoBanner(
                icon: Icons.groups_outlined,
                text:
                    'هذا الدليل يعرض الأعضاء الذين أكملوا بياناتهم الأساسية. رقم الهاتف لا يظهر هنا حفاظاً على الخصوصية.',
              ),
              const SizedBox(height: 12),
              if (snapshot.connectionState == ConnectionState.waiting)
                const Center(child: CircularProgressIndicator())
              else if (snapshot.hasError)
                const _InfoBanner(
                  icon: Icons.error_outline,
                  text: 'تعذر تحميل دليل الأعضاء',
                )
              else if (members.isEmpty)
                const _InfoBanner(
                  icon: Icons.person_search_outlined,
                  text: 'لا توجد نتائج مطابقة',
                )
              else
                for (final member in members)
                  MemberCard(
                    memberId: member.id,
                    name: member.data()['name'] as String? ?? 'عضو',
                    role: member.data()['specialty'] as String? ?? 'عضو',
                    city: member.data()['city'] as String? ?? '',
                    verified: member.data()['verified'] == true,
                  ),
            ],
          );
        },
      ),
    );
  }
}

class MoreMenuScreen extends StatelessWidget {
  const MoreMenuScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(title: const Text('الأقسام'), centerTitle: true),
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _MenuTile(
              icon: Icons.account_tree_outlined,
              title: 'شجرة القبيلة',
              subtitle: 'تسجيل النسب ومراجعة الرسم الشجري',
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const TribeTreeScreen()),
              ),
            ),
            _MenuTile(
              icon: Icons.groups_outlined,
              title: 'دليل الأعضاء',
              subtitle: 'بحث سريع عن أعضاء الرابطة',
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const SearchScreen()),
              ),
            ),
            _MenuTile(
              icon: Icons.forum_outlined,
              title: 'المراسلات',
              subtitle: 'غرفة العائلة والرسائل الخاصة',
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const FamilyChatScreen()),
              ),
            ),
            _MenuTile(
              icon: Icons.bookmark_border,
              title: 'المحفوظات',
              subtitle: 'المنشورات التي حفظتها للرجوع إليها',
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const SavedPostsScreen()),
              ),
            ),
            _MenuTile(
              icon: Icons.school_outlined,
              title: 'الخريجون',
              subtitle: 'بيانات الخريجين المعتمدة',
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const GraduatesScreen()),
              ),
            ),
            _MenuTile(
              icon: Icons.campaign_outlined,
              title: 'الإعلانات',
              subtitle: 'كل إعلانات الرابطة',
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(
                    builder: (_) => const AllAnnouncementsScreen()),
              ),
            ),
            _MenuTile(
              icon: Icons.event_outlined,
              title: 'المناسبات',
              subtitle: 'كل المناسبات المسجلة',
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const AllEventsScreen()),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class NotificationsScreen extends StatelessWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(title: const Text('الإشعارات'), centerTitle: true),
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            if (_isOwnerAdminEmail) const _PendingLineageNotification(),
            if (_isOwnerAdminEmail) const _PendingGraduatesNotification(),
            if (_isOwnerAdminEmail) const _PendingPostsNotification(),
            const _MyLineageStatusNotification(),
            const _UnreadPrivateChatsNotification(),
          ],
        ),
      ),
    );
  }
}

class _PendingLineageNotification extends StatelessWidget {
  const _PendingLineageNotification();

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('familyMembers')
          .where('status', isEqualTo: 'pending')
          .snapshots(),
      builder: (context, snapshot) {
        final count = snapshot.data?.docs.length ?? 0;
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Padding(
            padding: EdgeInsets.only(bottom: 12),
            child: LinearProgressIndicator(),
          );
        }
        if (count == 0) {
          return const SizedBox.shrink();
        }

        return _NotificationTile(
          icon: Icons.account_tree_outlined,
          title: 'طلبات نسب قيد المراجعة',
          subtitle: 'لديك $count طلب يحتاج قبول أو رفض',
          badge: '$count',
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => const AdminLineageRequestsScreen(),
            ),
          ),
        );
      },
    );
  }
}

class _PendingGraduatesNotification extends StatelessWidget {
  const _PendingGraduatesNotification();

  @override
  Widget build(BuildContext context) {
    return _PendingCollectionNotification(
      collection: 'graduates',
      icon: Icons.school_outlined,
      title: 'طلبات خريجين قيد المراجعة',
      subtitlePrefix: 'طلب خريج يحتاج قبول أو رفض',
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => const AdminGraduatesScreen()),
      ),
    );
  }
}

class _PendingPostsNotification extends StatelessWidget {
  const _PendingPostsNotification();

  @override
  Widget build(BuildContext context) {
    return _PendingCollectionNotification(
      collection: 'posts',
      icon: Icons.post_add,
      title: 'منشورات تنتظر الموافقة',
      subtitlePrefix: 'منشور يحتاج مراجعة قبل الظهور',
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => const AdminReviewScreen()),
      ),
    );
  }
}

class _PendingCollectionNotification extends StatelessWidget {
  const _PendingCollectionNotification({
    required this.collection,
    required this.icon,
    required this.title,
    required this.subtitlePrefix,
    required this.onTap,
  });

  final String collection;
  final IconData icon;
  final String title;
  final String subtitlePrefix;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection(collection)
          .where('status', isEqualTo: 'pending')
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Padding(
            padding: EdgeInsets.only(bottom: 12),
            child: LinearProgressIndicator(),
          );
        }

        final count = snapshot.data?.docs.length ?? 0;
        if (count == 0) return const SizedBox.shrink();

        return _NotificationTile(
          icon: icon,
          title: title,
          subtitle: '$count $subtitlePrefix',
          badge: '$count',
          onTap: onTap,
        );
      },
    );
  }
}

class _MyLineageStatusNotification extends StatelessWidget {
  const _MyLineageStatusNotification();

  String _statusTitle(String status) {
    return switch (status) {
      'approved' => 'تم قبول طلب النسب',
      'rejected' => 'تم رفض طلب النسب',
      _ => 'طلب النسب قيد المراجعة',
    };
  }

  String _statusSubtitle(Map<String, dynamic> data) {
    final path = List<String>.from(data['tribePath'] ?? []);
    final branch = path.isEmpty ? 'شجرة القبيلة' : path.last;
    final reason = data['rejectionReason'] as String? ?? '';
    if ((data['status'] as String?) == 'rejected' && reason.isNotEmpty) {
      return reason;
    }
    return 'المسار: $branch';
  }

  IconData _statusIcon(String status) {
    return switch (status) {
      'approved' => Icons.verified_outlined,
      'rejected' => Icons.cancel_outlined,
      _ => Icons.hourglass_top,
    };
  }

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return const SizedBox.shrink();

    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('familyMembers')
          .where('ownerId', isEqualTo: uid)
          .snapshots(),
      builder: (context, snapshot) {
        final docs = snapshot.data?.docs ?? [];
        if (docs.isEmpty) return const SizedBox.shrink();

        docs.sort((a, b) {
          final aCreated = a.data()['createdAt'];
          final bCreated = b.data()['createdAt'];
          if (aCreated is Timestamp && bCreated is Timestamp) {
            return bCreated.compareTo(aCreated);
          }
          return 0;
        });

        final data = docs.first.data();
        final status = data['status'] as String? ?? 'pending';
        return _NotificationTile(
          icon: _statusIcon(status),
          title: _statusTitle(status),
          subtitle: _statusSubtitle(data),
          badge: status == 'approved'
              ? '✓'
              : status == 'rejected'
                  ? '!'
                  : '...',
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => const TribeTreeScreen()),
          ),
        );
      },
    );
  }
}

class _UnreadPrivateChatsNotification extends StatelessWidget {
  const _UnreadPrivateChatsNotification();

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('privateChats')
          .where('participantIds', arrayContains: _currentMemberId)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const LinearProgressIndicator();
        }

        final chats = snapshot.data?.docs ?? [];
        final unreadChats = chats.where((chat) {
          final unreadCounts =
              Map<String, dynamic>.from(chat.data()['unreadCounts'] ?? {});
          final unread = (unreadCounts[_currentMemberId] as num?)?.toInt() ?? 0;
          return unread > 0;
        }).toList();

        if (unreadChats.isEmpty) {
          return const _InfoBanner(
            icon: Icons.notifications_none,
            text: 'لا توجد إشعارات جديدة حالياً',
          );
        }

        return Column(
          children: [
            for (final chat in unreadChats) _UnreadChatTile(chat: chat),
          ],
        );
      },
    );
  }
}

class _UnreadChatTile extends StatelessWidget {
  const _UnreadChatTile({required this.chat});

  final QueryDocumentSnapshot<Map<String, dynamic>> chat;

  @override
  Widget build(BuildContext context) {
    final data = chat.data();
    final names = Map<String, dynamic>.from(data['participantNames'] ?? {});
    final unreadCounts = Map<String, dynamic>.from(data['unreadCounts'] ?? {});
    final unread = (unreadCounts[_currentMemberId] as num?)?.toInt() ?? 0;
    final otherName = names.entries
        .firstWhere(
          (entry) => entry.key != _currentMemberId,
          orElse: () => const MapEntry('unknown', 'عضو من العائلة'),
        )
        .value
        .toString();

    return _NotificationTile(
      icon: Icons.mark_chat_unread_outlined,
      title: 'رسالة خاصة من $otherName',
      subtitle: data['lastMessage'] as String? ?? 'لديك رسائل غير مقروءة',
      badge: unread > 99 ? '99+' : '$unread',
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => PrivateChatScreen(chatId: chat.id, title: otherName),
        ),
      ),
    );
  }
}

class _NotificationTile extends StatelessWidget {
  const _NotificationTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.badge,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final String badge;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      color: Colors.white,
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: const Color(0xFFEAF5E9),
          child: Icon(icon, color: _green),
        ),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
        subtitle: Text(subtitle, maxLines: 2, overflow: TextOverflow.ellipsis),
        trailing: CircleAvatar(
          radius: 14,
          backgroundColor: _gold,
          child: Text(
            badge,
            style: const TextStyle(
              color: _darkGreen,
              fontSize: 11,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        onTap: onTap,
      ),
    );
  }
}

class PrivacySettingsScreen extends StatelessWidget {
  const PrivacySettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar:
            AppBar(title: const Text('إعدادات الخصوصية'), centerTitle: true),
        body: const Padding(
          padding: EdgeInsets.all(16),
          child: _InfoBanner(
            icon: Icons.privacy_tip_outlined,
            text:
                'الخصوصية الأساسية مفعلة: أدوات الإدارة لا تظهر إلا للمدير، وطلبات النسب تبقى قيد المراجعة قبل الاعتماد.',
          ),
        ),
      ),
    );
  }
}

class SimpleModeScreen extends StatelessWidget {
  const SimpleModeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('الوضع البسيط'),
          centerTitle: true,
          backgroundColor: _green,
          foregroundColor: Colors.white,
        ),
        body: ListView(
          padding: const EdgeInsets.all(18),
          children: [
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: const Color(0xFFEAF5E9),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: _green.withValues(alpha: 0.18)),
              ),
              child: const Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.contrast, color: _green, size: 34),
                  SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'واجهة مختصرة بخط أكبر وأزرار واضحة للوصول السريع إلى أهم أقسام الرابطة.',
                      style: TextStyle(
                        fontSize: 19,
                        height: 1.45,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            _SimpleModeAction(
              icon: Icons.account_tree_outlined,
              title: 'شجرة القبيلة',
              subtitle: 'تسجيل النسب ومشاهدة الرسم',
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const TribeTreeScreen()),
              ),
            ),
            _SimpleModeAction(
              icon: Icons.forum_outlined,
              title: 'المراسلات',
              subtitle: 'غرفة العائلة والرسائل الخاصة',
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const FamilyChatScreen()),
              ),
            ),
            _SimpleModeAction(
              icon: Icons.groups_outlined,
              title: 'دليل الأعضاء',
              subtitle: 'البحث عن عضو ومراسلته',
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const SearchScreen()),
              ),
            ),
            _SimpleModeAction(
              icon: Icons.notifications_none,
              title: 'الإشعارات',
              subtitle: 'الرسائل وطلبات المراجعة المهمة',
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const NotificationsScreen()),
              ),
            ),
            _SimpleModeAction(
              icon: Icons.bookmark_border,
              title: 'المحفوظات',
              subtitle: 'منشورات مهمة حفظتها',
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const SavedPostsScreen()),
              ),
            ),
            _SimpleModeAction(
              icon: Icons.edit_note_outlined,
              title: 'نشر منشور',
              subtitle: 'اكتب شيئاً ليظهر بعد الموافقة',
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const SubmitPostScreen()),
              ),
            ),
            _SimpleModeAction(
              icon: Icons.person_outline,
              title: 'بياناتي',
              subtitle: 'تعديل الاسم والمدينة والتخصص',
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(
                    builder: (_) => const EditMemberProfileScreen()),
              ),
            ),
            if (_isOwnerAdminEmail)
              _SimpleModeAction(
                icon: Icons.dashboard_customize_outlined,
                title: 'لوحة المدير',
                subtitle: 'مراجعة الطلبات وإدارة المحتوى',
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(
                      builder: (_) => const AdminDashboardScreen()),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _SimpleModeAction extends StatelessWidget {
  const _SimpleModeAction({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      color: Colors.white,
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 14),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: Color(0xFFE1E7E2)),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                width: 58,
                height: 58,
                decoration: BoxDecoration(
                  color: const Color(0xFFEAF5E9),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(icon, color: _green, size: 32),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        fontSize: 16,
                        color: Colors.black54,
                        height: 1.35,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_left, size: 30),
            ],
          ),
        ),
      ),
    );
  }
}

class _MenuTile extends StatelessWidget {
  const _MenuTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      color: Colors.white,
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 10),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: const Color(0xFFEAF5E9),
          child: Icon(icon, color: _green),
        ),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
        subtitle: Text(subtitle),
        trailing: const Icon(Icons.chevron_left),
        onTap: onTap,
      ),
    );
  }
}

class GraduatesScreen extends StatefulWidget {
  const GraduatesScreen({super.key});

  @override
  State<GraduatesScreen> createState() => _GraduatesScreenState();
}

class _GraduatesScreenState extends State<GraduatesScreen> {
  final _searchController = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar:
          AppBar(title: const Text('الخريجين'), centerTitle: true, actions: [
        IconButton(
          onPressed: () => _showComingSoonSnack(context, 'إحصائيات الخريجين'),
          icon: const Icon(Icons.school),
        )
      ]),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance
            .collection('graduates')
            .where('status', isEqualTo: 'approved')
            .snapshots(),
        builder: (context, snapshot) {
          final docs = snapshot.data?.docs ?? [];
          final graduates = docs.where((doc) {
            final data = doc.data();
            final text = [
              data['name'],
              data['major'],
              data['university'],
              data['year'],
              data['city'],
            ].join(' ').toLowerCase();
            return text.contains(_query.toLowerCase());
          }).toList()
            ..sort((a, b) {
              final aYear = a.data()['year'] as String? ?? '';
              final bYear = b.data()['year'] as String? ?? '';
              return bYear.compareTo(aYear);
            });

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              TextField(
                controller: _searchController,
                onChanged: (value) => setState(() => _query = value.trim()),
                decoration: InputDecoration(
                  hintText: 'ابحث عن خريج أو تخصص أو جامعة',
                  prefixIcon: const Icon(Icons.search),
                  filled: true,
                  fillColor: Colors.white,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: _green,
                  minimumSize: const Size.fromHeight(52),
                ),
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => const SubmitGraduateScreen(),
                  ),
                ),
                icon: const Icon(Icons.school_outlined),
                label: const Text('إضافة بيانات تخرج'),
              ),
              const SizedBox(height: 14),
              const _Tabs(labels: ['الكل', 'التخصص', 'الجامعة', 'السنة']),
              const SizedBox(height: 6),
              if (snapshot.connectionState == ConnectionState.waiting)
                const Center(child: CircularProgressIndicator())
              else if (snapshot.hasError)
                const _InfoBanner(
                  icon: Icons.error_outline,
                  text: 'تعذر تحميل الخريجين',
                )
              else if (graduates.isEmpty)
                const _InfoBanner(
                  icon: Icons.school_outlined,
                  text: 'لا توجد بيانات خريجين معتمدة بعد',
                )
              else
                for (final doc in graduates) GraduateCard(data: doc.data()),
            ],
          );
        },
      ),
    );
  }
}

class SubmitGraduateScreen extends StatefulWidget {
  const SubmitGraduateScreen({super.key});

  @override
  State<SubmitGraduateScreen> createState() => _SubmitGraduateScreenState();
}

class _SubmitGraduateScreenState extends State<SubmitGraduateScreen> {
  final _nameController = TextEditingController();
  final _majorController = TextEditingController();
  final _universityController = TextEditingController();
  final _yearController = TextEditingController();
  final _cityController = TextEditingController();
  final _notesController = TextEditingController();
  bool _saving = false;

  @override
  void dispose() {
    _nameController.dispose();
    _majorController.dispose();
    _universityController.dispose();
    _yearController.dispose();
    _cityController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final name = _nameController.text.trim();
    final major = _majorController.text.trim();
    final university = _universityController.text.trim();
    if (_saving || name.isEmpty || major.isEmpty || university.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('اكتب الاسم والتخصص والجامعة')),
      );
      return;
    }

    setState(() => _saving = true);
    try {
      await FirebaseFirestore.instance.collection('graduates').add({
        'name': name,
        'major': major,
        'university': university,
        'year': _yearController.text.trim(),
        'city': _cityController.text.trim(),
        'notes': _notesController.text.trim(),
        'status': 'pending',
        'ownerId': _currentMemberId,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('تم إرسال بيانات التخرج للمراجعة')),
      );
      Navigator.of(context).pop();
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('تعذر إرسال بيانات التخرج')),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar:
            AppBar(title: const Text('إضافة بيانات تخرج'), centerTitle: true),
        body: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            const Text(
              'بيانات الخريج',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 14),
            _ProfileTextField(
              controller: _nameController,
              label: 'الاسم الكامل',
              icon: Icons.person_outline,
            ),
            _ProfileTextField(
              controller: _majorController,
              label: 'التخصص',
              icon: Icons.menu_book_outlined,
            ),
            _ProfileTextField(
              controller: _universityController,
              label: 'الجامعة',
              icon: Icons.account_balance_outlined,
            ),
            _ProfileTextField(
              controller: _yearController,
              label: 'سنة التخرج',
              icon: Icons.calendar_month_outlined,
            ),
            _ProfileTextField(
              controller: _cityController,
              label: 'المدينة / الدولة',
              icon: Icons.location_on_outlined,
            ),
            TextField(
              controller: _notesController,
              minLines: 3,
              maxLines: 5,
              decoration: InputDecoration(
                labelText: 'ملاحظات اختيارية',
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
            const SizedBox(height: 18),
            FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: _green,
                minimumSize: const Size.fromHeight(54),
              ),
              onPressed: _saving ? null : _save,
              icon: _saving
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.send),
              label: Text(_saving ? 'جاري الإرسال...' : 'إرسال للمراجعة'),
            ),
          ],
        ),
      ),
    );
  }
}

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    final uid = user?.uid;
    if (uid == null) {
      return const LoginScreen();
    }

    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream:
          FirebaseFirestore.instance.collection('members').doc(uid).snapshots(),
      builder: (context, snapshot) {
        final hasProfileError = snapshot.hasError;
        final data =
            hasProfileError ? <String, dynamic>{} : snapshot.data?.data() ?? {};
        final email = user?.email ?? '';
        final name = (data['name'] as String?)?.trim();
        final specialty = (data['specialty'] as String?)?.trim();
        final city = (data['city'] as String?)?.trim();
        final phone = (data['phone'] as String?)?.trim();
        final verified = data['verified'] == true;
        final isAdmin = data['role'] == 'admin' || _isOwnerAdminEmail;
        final displayName = name?.isNotEmpty == true ? name! : email;
        final subtitle = [
          if (specialty?.isNotEmpty == true) specialty,
          if (city?.isNotEmpty == true) city,
          if (phone?.isNotEmpty == true) phone,
          if (email.isNotEmpty) email,
        ].whereType<String>().join('\n');

        return Scaffold(
          body: ListView(
            padding: EdgeInsets.zero,
            children: [
              Container(
                padding: const EdgeInsets.fromLTRB(20, 56, 20, 24),
                decoration: const BoxDecoration(
                  gradient: LinearGradient(colors: [_green, _darkGreen]),
                ),
                child: Column(
                  children: [
                    Row(
                      children: [
                        IconButton(
                          onPressed: () => Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => const PrivacySettingsScreen(),
                            ),
                          ),
                          icon: const Icon(Icons.settings, color: Colors.white),
                        ),
                        const Spacer(),
                        IconButton(
                          onPressed: () => Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => const EditMemberProfileScreen(),
                            ),
                          ),
                          icon: const Icon(Icons.edit, color: Colors.white),
                        ),
                      ],
                    ),
                    CircleAvatar(
                      radius: 48,
                      backgroundColor: Colors.white,
                      child: Text(
                        displayName.isEmpty
                            ? '؟'
                            : displayName.characters.first,
                        style: const TextStyle(
                          color: _green,
                          fontSize: 34,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      displayName.isEmpty ? 'عضو في الرابطة' : displayName,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle.isEmpty
                          ? 'أكمل بياناتك من زر تعديل المعلومات'
                          : subtitle,
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: Colors.white70),
                    ),
                    const SizedBox(height: 8),
                    Chip(
                      avatar: Icon(
                        isAdmin
                            ? Icons.admin_panel_settings
                            : verified
                                ? Icons.verified
                                : Icons.pending_outlined,
                        color: _gold,
                        size: 18,
                      ),
                      label: Text(
                        isAdmin
                            ? 'مدير الرابطة'
                            : verified
                                ? 'عضو موثق'
                                : 'عضو غير موثق',
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    _ProfileStatsRow(uid: uid),
                    const SizedBox(height: 16),
                    ProfileStatusCard(
                      uid: uid,
                      hasProfileError: hasProfileError,
                      hasProfileData: snapshot.hasData,
                      name: name ?? '',
                      city: city ?? '',
                      specialty: specialty ?? '',
                    ),
                    const SizedBox(height: 12),
                    const MyLineageProfileStatusCard(),
                    const SizedBox(height: 12),
                    const ProfileQuickActions(),
                    const SizedBox(height: 16),
                    if (snapshot.connectionState == ConnectionState.waiting)
                      const LinearProgressIndicator(),
                    if (hasProfileError)
                      const Padding(
                        padding: EdgeInsets.only(bottom: 12),
                        child: _InfoBanner(
                          icon: Icons.error_outline,
                          text:
                              'تعذر تحميل بيانات الحساب من Firebase. يمكنك الدخول للصفحة وتعديل المعلومات، ثم سنراجع قواعد Firestore إن بقي الخطأ.',
                        ),
                      ),
                    if (!snapshot.hasData)
                      const Padding(
                        padding: EdgeInsets.only(bottom: 12),
                        child: _InfoBanner(
                          icon: Icons.info_outline,
                          text:
                              'لم تكمل بيانات حسابك بعد. اضغط تعديل المعلومات لإضافة الاسم والمدينة والتخصص.',
                        ),
                      ),
                    const ActivateAdminTile(),
                    const AdminDashboardTile(),
                    _SettingsTile(
                        icon: Icons.person_outline, title: 'تعديل المعلومات'),
                    _SettingsTile(
                        icon: Icons.privacy_tip_outlined,
                        title: 'إعدادات الخصوصية'),
                    _SettingsTile(
                        icon: Icons.notifications_none, title: 'الإشعارات'),
                    _SettingsTile(
                        icon: Icons.bookmark_border, title: 'المحفوظات'),
                    SwitchListTile(
                      value: false,
                      onChanged: (_) => Navigator.of(context).push(
                        MaterialPageRoute(
                            builder: (_) => const SimpleModeScreen()),
                      ),
                      title: const Text('الوضع البسيط'),
                      secondary: const Icon(Icons.contrast),
                    ),
                    _SettingsTile(
                        icon: Icons.logout,
                        title: 'تسجيل الخروج',
                        color: Colors.red),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class ProfileStatusCard extends StatelessWidget {
  const ProfileStatusCard({
    required this.uid,
    required this.hasProfileError,
    required this.hasProfileData,
    required this.name,
    required this.city,
    required this.specialty,
    super.key,
  });

  final String uid;
  final bool hasProfileError;
  final bool hasProfileData;
  final String name;
  final String city;
  final String specialty;

  @override
  Widget build(BuildContext context) {
    final complete =
        name.trim().isNotEmpty && city.trim().isNotEmpty && specialty.trim().isNotEmpty;
    final title = hasProfileError
        ? 'تعذر تحميل بيانات الحساب'
        : complete
            ? 'بيانات الحساب مكتملة'
            : 'بيانات الحساب ناقصة';
    final subtitle = hasProfileError
        ? 'يمكنك تعديل معلوماتك، وإذا بقي الخطأ سنراجع قواعد Firebase.'
        : complete
            ? 'اسمك ومدينتك وتخصصك جاهزة للظهور في دليل الأعضاء.'
            : 'أضف الاسم والمدينة والتخصص حتى يظهر حسابك بشكل أفضل.';

    return _ProfileStatusTile(
      icon: complete ? Icons.verified_user_outlined : Icons.info_outline,
      title: title,
      subtitle: subtitle,
      color: complete ? _green : _gold,
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => const EditMemberProfileScreen()),
      ),
    );
  }
}

class MyLineageProfileStatusCard extends StatelessWidget {
  const MyLineageProfileStatusCard({super.key});

  String _title(String status) {
    return switch (status) {
      'approved' => 'النسب معتمد',
      'rejected' => 'طلب النسب مرفوض',
      _ => 'النسب قيد المراجعة',
    };
  }

  String _subtitle(Map<String, dynamic> data) {
    final lineage = _lineageListFromData(data);
    final reason = data['rejectionReason'] as String? ?? '';
    if ((data['status'] as String?) == 'rejected' && reason.isNotEmpty) {
      return reason;
    }
    return lineage.isEmpty ? 'اضغط لفتح شجرة القبيلة' : lineage.join(' بن ');
  }

  Color _color(String status) {
    return switch (status) {
      'approved' => _green,
      'rejected' => Colors.red,
      _ => _gold,
    };
  }

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return const SizedBox.shrink();

    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('familyMembers')
          .where('ownerId', isEqualTo: uid)
          .snapshots(),
      builder: (context, snapshot) {
        final docs = snapshot.data?.docs ?? [];
        if (docs.isEmpty) {
          return _ProfileStatusTile(
            icon: Icons.account_tree_outlined,
            title: 'لم تسجل نسبك بعد',
            subtitle: 'افتح شجرة القبيلة وسجل نسبك ليتم مراجعته.',
            color: _gold,
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const TribeTreeScreen()),
            ),
          );
        }

        docs.sort((a, b) {
          final aCreated = a.data()['createdAt'];
          final bCreated = b.data()['createdAt'];
          if (aCreated is Timestamp && bCreated is Timestamp) {
            return bCreated.compareTo(aCreated);
          }
          return 0;
        });

        final data = docs.first.data();
        final status = data['status'] as String? ?? 'pending';
        return _ProfileStatusTile(
          icon: status == 'approved'
              ? Icons.verified_outlined
              : status == 'rejected'
                  ? Icons.cancel_outlined
                  : Icons.hourglass_top,
          title: _title(status),
          subtitle: _subtitle(data),
          color: _color(status),
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => const TribeTreeScreen()),
          ),
        );
      },
    );
  }
}

class ProfileQuickActions extends StatelessWidget {
  const ProfileQuickActions({super.key});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _ProfileQuickAction(
            icon: Icons.account_tree_outlined,
            label: 'الشجرة',
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const TribeTreeScreen()),
            ),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _ProfileQuickAction(
            icon: Icons.forum_outlined,
            label: 'المراسلات',
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const FamilyChatScreen()),
            ),
          ),
        ),
        if (_isOwnerAdminEmail) ...[
          const SizedBox(width: 8),
          Expanded(
            child: _ProfileQuickAction(
              icon: Icons.dashboard_customize_outlined,
              label: 'المدير',
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const AdminDashboardScreen()),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _ProfileQuickAction extends StatelessWidget {
  const _ProfileQuickAction({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: onTap,
      child: Container(
        height: 76,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.black12),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: _green),
            const SizedBox(height: 6),
            Text(label, style: const TextStyle(fontWeight: FontWeight.bold)),
          ],
        ),
      ),
    );
  }
}

class _ProfileStatusTile extends StatelessWidget {
  const _ProfileStatusTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.color,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      color: Colors.white,
      elevation: 0,
      child: ListTile(
        contentPadding: const EdgeInsets.all(14),
        leading: CircleAvatar(
          backgroundColor: color.withValues(alpha: 0.14),
          child: Icon(icon, color: color),
        ),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
        subtitle: Text(subtitle, maxLines: 2, overflow: TextOverflow.ellipsis),
        trailing: const Icon(Icons.chevron_left),
        onTap: onTap,
      ),
    );
  }
}

class _ProfileStatsRow extends StatelessWidget {
  const _ProfileStatsRow({required this.uid});

  final String uid;

  Future<Map<String, int>> _loadStats() async {
    try {
      final results = await Future.wait([
        FirebaseFirestore.instance
            .collection('posts')
            .where('memberId', isEqualTo: uid)
            .get(),
        FirebaseFirestore.instance
            .collection('familyMembers')
            .where('ownerId', isEqualTo: uid)
            .get(),
        FirebaseFirestore.instance
            .collection('privateChats')
            .where('participantIds', arrayContains: uid)
            .get(),
        FirebaseFirestore.instance
            .collection('graduates')
            .where('ownerId', isEqualTo: uid)
            .get(),
      ]);

      return {
        'posts': results[0].docs.length,
        'lineage': results[1].docs.length,
        'chats': results[2].docs.length,
        'graduates': results[3].docs.length,
      };
    } catch (_) {
      return const {
        'posts': 0,
        'lineage': 0,
        'chats': 0,
        'graduates': 0,
      };
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Map<String, int>>(
      future: _loadStats(),
      builder: (context, snapshot) {
        final stats = snapshot.data ??
            const {
              'posts': 0,
              'lineage': 0,
              'chats': 0,
              'graduates': 0,
            };
        return Row(
          children: [
            Expanded(
                child: _StatBox(
                    label: 'النسب', value: '${stats['lineage'] ?? 0}')),
            const SizedBox(width: 8),
            Expanded(
                child: _StatBox(
                    label: 'المحادثات', value: '${stats['chats'] ?? 0}')),
            const SizedBox(width: 8),
            Expanded(
                child: _StatBox(
                    label: 'الخريجين', value: '${stats['graduates'] ?? 0}')),
            const SizedBox(width: 8),
            Expanded(
                child: _StatBox(
                    label: 'المنشورات', value: '${stats['posts'] ?? 0}')),
          ],
        );
      },
    );
  }
}

class EditMemberProfileScreen extends StatefulWidget {
  const EditMemberProfileScreen({super.key});

  @override
  State<EditMemberProfileScreen> createState() =>
      _EditMemberProfileScreenState();
}

class _EditMemberProfileScreenState extends State<EditMemberProfileScreen> {
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _cityController = TextEditingController();
  final _specialtyController = TextEditingController();
  final _graduationYearController = TextEditingController();
  bool _loading = true;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _cityController.dispose();
    _specialtyController.dispose();
    _graduationYearController.dispose();
    super.dispose();
  }

  Future<void> _loadProfile() async {
    final doc = await FirebaseFirestore.instance
        .collection('members')
        .doc(_currentMemberId)
        .get();
    final data = doc.data() ?? {};

    _nameController.text = data['name'] as String? ?? '';
    _phoneController.text = data['phone'] as String? ?? '';
    _cityController.text = data['city'] as String? ?? '';
    _specialtyController.text = data['specialty'] as String? ?? '';
    _graduationYearController.text = data['graduationYear'] as String? ?? '';

    if (mounted) setState(() => _loading = false);
  }

  Future<void> _saveProfile() async {
    if (_saving) return;

    setState(() => _saving = true);
    try {
      await FirebaseFirestore.instance
          .collection('members')
          .doc(_currentMemberId)
          .set({
        'name': _nameController.text.trim(),
        'phone': _phoneController.text.trim(),
        'city': _cityController.text.trim(),
        'specialty': _specialtyController.text.trim(),
        'graduationYear': _graduationYearController.text.trim(),
        'verified': false,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('تم حفظ بيانات العضو')),
      );
      Navigator.of(context).pop();
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('تعذر حفظ البيانات')),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(title: const Text('بياناتي'), centerTitle: true),
        body: _loading
            ? const Center(child: CircularProgressIndicator())
            : ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  const Text(
                    'بيانات العضو',
                    style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 14),
                  _ProfileTextField(
                      controller: _nameController,
                      label: 'الاسم الكامل',
                      icon: Icons.person_outline),
                  _ProfileTextField(
                      controller: _phoneController,
                      label: 'رقم الهاتف',
                      icon: Icons.phone_outlined),
                  _ProfileTextField(
                      controller: _cityController,
                      label: 'المدينة والدولة',
                      icon: Icons.location_on_outlined),
                  _ProfileTextField(
                      controller: _specialtyController,
                      label: 'التخصص أو المهنة',
                      icon: Icons.work_outline),
                  _ProfileTextField(
                      controller: _graduationYearController,
                      label: 'سنة التخرج',
                      icon: Icons.school_outlined),
                  const SizedBox(height: 18),
                  FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: _green,
                      minimumSize: const Size.fromHeight(54),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    onPressed: _saving ? null : _saveProfile,
                    icon: _saving
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.save),
                    label: Text(_saving ? 'جاري الحفظ...' : 'حفظ البيانات'),
                  ),
                ],
              ),
      ),
    );
  }
}

class _ProfileTextField extends StatelessWidget {
  const _ProfileTextField({
    required this.controller,
    required this.label,
    required this.icon,
  });

  final TextEditingController controller;
  final String label;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextField(
        controller: controller,
        decoration: InputDecoration(
          labelText: label,
          prefixIcon: Icon(icon),
          filled: true,
          fillColor: Colors.white,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
    );
  }
}

class ActivateAdminTile extends StatelessWidget {
  const ActivateAdminTile({super.key});

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return const SizedBox.shrink();
    if (!_isOwnerAdminEmail) return const SizedBox.shrink();

    return ListTile(
      tileColor: Colors.white,
      leading: const Icon(Icons.verified_user, color: _green),
      title: const Text('صلاحية المدير مفعلة'),
      subtitle: const Text('أنت تدخل كمدير لأن هذا هو إيميل مالك التطبيق'),
      trailing: const Icon(Icons.chevron_left),
      onTap: () async {
        await _markCurrentUserAdmin();
        if (!context.mounted) return;
        Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => const AdminDashboardScreen()),
        );
      },
    );
  }
}

class AdminDashboardTile extends StatelessWidget {
  const AdminDashboardTile({super.key});

  @override
  Widget build(BuildContext context) {
    return AdminOnly(
      child: ListTile(
        tileColor: Colors.white,
        leading: const Icon(Icons.dashboard_customize_outlined, color: _green),
        title: const Text('لوحة المدير'),
        subtitle: const Text('مراجعة الطلبات وإدارة المحتوى'),
        trailing: const Icon(Icons.chevron_left),
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => const AdminDashboardScreen()),
        ),
      ),
    );
  }
}

class AdminLineageRequestsScreen extends StatelessWidget {
  const AdminLineageRequestsScreen({super.key});

  Future<void> _setStatus(
      DocumentReference<Map<String, dynamic>> reference, String status,
      [String? reason]) {
    return reference.set({
      'status': status,
      'rejectionReason': status == 'rejected' ? (reason ?? '') : '',
      'reviewedAt': FieldValue.serverTimestamp(),
      'reviewedBy': _currentMemberId,
    }, SetOptions(merge: true));
  }

  Future<void> _rejectWithReason(
    BuildContext context,
    DocumentReference<Map<String, dynamic>> reference,
  ) async {
    final controller = TextEditingController();
    final reason = await showDialog<String>(
      context: context,
      builder: (dialogContext) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          title: const Text('سبب الرفض'),
          content: TextField(
            controller: controller,
            autofocus: true,
            minLines: 3,
            maxLines: 5,
            decoration: const InputDecoration(
              labelText: 'اكتب سبب الرفض ليظهر للعضو',
              border: OutlineInputBorder(),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('إلغاء'),
            ),
            FilledButton(
              onPressed: () =>
                  Navigator.of(dialogContext).pop(controller.text.trim()),
              child: const Text('رفض الطلب'),
            ),
          ],
        ),
      ),
    );
    controller.dispose();
    if (reason == null) return;
    await _setStatus(reference, 'rejected', reason);
  }

  void _showProofImage(BuildContext context, String proof) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => Directionality(
        textDirection: TextDirection.rtl,
        child: Dialog(
          insetPadding: const EdgeInsets.all(14),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AppBar(
                title: const Text('صورة الإثبات'),
                automaticallyImplyLeading: false,
                actions: [
                  IconButton(
                    onPressed: () => Navigator.of(dialogContext).pop(),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
              InteractiveViewer(
                minScale: 0.8,
                maxScale: 4,
                child: Image.memory(
                  base64Decode(proof),
                  fit: BoxFit.contain,
                  errorBuilder: (_, __, ___) => const Padding(
                    padding: EdgeInsets.all(20),
                    child: _InfoBanner(
                      icon: Icons.broken_image_outlined,
                      text: 'تعذر عرض صورة الإثبات',
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(title: const Text('طلبات النسب'), centerTitle: true),
        body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: FirebaseFirestore.instance
              .collection('familyMembers')
              .where('status', isEqualTo: 'pending')
              .snapshots(),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }

            if (snapshot.hasError) {
              return const Padding(
                padding: EdgeInsets.all(16),
                child: _InfoBanner(
                  icon: Icons.error_outline,
                  text: 'تعذر تحميل طلبات النسب',
                ),
              );
            }

            final requests = snapshot.data?.docs ?? [];
            if (requests.isEmpty) {
              return const Padding(
                padding: EdgeInsets.all(16),
                child: _InfoBanner(
                  icon: Icons.verified_outlined,
                  text: 'لا توجد طلبات نسب قيد المراجعة',
                ),
              );
            }

            return ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: requests.length + 1,
              separatorBuilder: (_, __) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                if (index == 0) {
                  return _InfoBanner(
                    icon: Icons.account_tree_outlined,
                    text:
                        'لديك ${requests.length} طلب نسب قيد المراجعة. تحقق من سلسلة النسب ومكان الإقامة وصورة الإثبات قبل القبول.',
                  );
                }

                final doc = requests[index - 1];
                final data = doc.data();
                final lineage = _lineageListFromData(data);
                final proof = data['proofImageBase64'] as String?;
                final path = List<String>.from(data['tribePath'] ?? []);
                final residence = data['residence'] as String? ?? 'غير محدد';
                final notes = data['notes'] as String? ?? '';
                final fullLineage =
                    lineage.isEmpty ? 'غير محدد' : lineage.join(' بن ');

                return Card(
                  elevation: 0,
                  color: Colors.white,
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          data['memberName'] as String? ?? 'طلب نسب',
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Wrap(
                          spacing: 8,
                          runSpacing: 6,
                          children: [
                            const Chip(
                              avatar: Icon(Icons.pending_actions, size: 18),
                              label: Text('قيد المراجعة'),
                            ),
                            Chip(
                              avatar: const Icon(Icons.location_on_outlined,
                                  size: 18),
                              label: Text(residence),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        _ProfileDetailRow(
                          icon: Icons.account_tree_outlined,
                          title: 'النسب الكامل',
                          value: fullLineage,
                        ),
                        _ProfileDetailRow(
                          icon: Icons.hub_outlined,
                          title: 'المسار داخل القبيلة',
                          value: path.isEmpty ? 'غير محدد' : path.join(' ← '),
                        ),
                        if (notes.isNotEmpty) ...[
                          const SizedBox(height: 8),
                          _ProfileDetailRow(
                            icon: Icons.notes_outlined,
                            title: 'ملاحظات العضو',
                            value: notes,
                          ),
                        ],
                        if (proof != null && proof.isNotEmpty) ...[
                          const SizedBox(height: 12),
                          InkWell(
                            borderRadius: BorderRadius.circular(12),
                            onTap: () => _showProofImage(context, proof),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(12),
                              child: Stack(
                                alignment: Alignment.center,
                                children: [
                                  Image.memory(
                                    base64Decode(proof),
                                    height: 190,
                                    width: double.infinity,
                                    fit: BoxFit.cover,
                                    errorBuilder: (_, __, ___) =>
                                        const _InfoBanner(
                                      icon: Icons.broken_image_outlined,
                                      text: 'تعذر عرض صورة الإثبات',
                                    ),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 12, vertical: 8),
                                    decoration: BoxDecoration(
                                      color:
                                          Colors.black.withValues(alpha: 0.55),
                                      borderRadius: BorderRadius.circular(20),
                                    ),
                                    child: const Text(
                                      'اضغط للتكبير',
                                      style: TextStyle(color: Colors.white),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ] else ...[
                          const SizedBox(height: 12),
                          const _InfoBanner(
                            icon: Icons.image_not_supported_outlined,
                            text: 'لا توجد صورة إثبات مرفقة',
                          ),
                        ],
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: FilledButton.icon(
                                style: FilledButton.styleFrom(
                                  backgroundColor: _green,
                                ),
                                onPressed: () =>
                                    _setStatus(doc.reference, 'approved'),
                                icon: const Icon(Icons.check),
                                label: const Text('قبول'),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: () =>
                                    _rejectWithReason(context, doc.reference),
                                icon: const Icon(Icons.close),
                                label: const Text('رفض'),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }
}

class AdminGraduatesScreen extends StatelessWidget {
  const AdminGraduatesScreen({super.key});

  Future<void> _setStatus(
    DocumentReference<Map<String, dynamic>> reference,
    String status,
  ) {
    return reference.set({
      'status': status,
      'reviewedAt': FieldValue.serverTimestamp(),
      'reviewedBy': _currentMemberId,
    }, SetOptions(merge: true));
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(title: const Text('طلبات الخريجين'), centerTitle: true),
        body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: FirebaseFirestore.instance
              .collection('graduates')
              .where('status', isEqualTo: 'pending')
              .snapshots(),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }

            if (snapshot.hasError) {
              return const Padding(
                padding: EdgeInsets.all(16),
                child: _InfoBanner(
                  icon: Icons.error_outline,
                  text: 'تعذر تحميل طلبات الخريجين',
                ),
              );
            }

            final requests = snapshot.data?.docs ?? [];
            if (requests.isEmpty) {
              return const Padding(
                padding: EdgeInsets.all(16),
                child: _InfoBanner(
                  icon: Icons.school_outlined,
                  text: 'لا توجد طلبات خريجين قيد المراجعة',
                ),
              );
            }

            return ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: requests.length,
              separatorBuilder: (_, __) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                final doc = requests[index];
                final data = doc.data();
                return Card(
                  color: Colors.white,
                  elevation: 0,
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          data['name'] as String? ?? 'خريج',
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(data['major'] as String? ?? ''),
                        Text(data['university'] as String? ?? ''),
                        Text(
                          [
                            data['year'] as String? ?? '',
                            data['city'] as String? ?? '',
                          ].where((item) => item.isNotEmpty).join(' - '),
                          style: const TextStyle(color: Colors.black54),
                        ),
                        if ((data['notes'] as String? ?? '').isNotEmpty) ...[
                          const SizedBox(height: 8),
                          Text(data['notes'] as String),
                        ],
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: FilledButton.icon(
                                style: FilledButton.styleFrom(
                                  backgroundColor: _green,
                                ),
                                onPressed: () =>
                                    _setStatus(doc.reference, 'approved'),
                                icon: const Icon(Icons.check),
                                label: const Text('قبول'),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: () =>
                                    _setStatus(doc.reference, 'rejected'),
                                icon: const Icon(Icons.close),
                                label: const Text('رفض'),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }
}

class AdminDashboardOverview extends StatelessWidget {
  const AdminDashboardOverview({super.key});

  @override
  Widget build(BuildContext context) {
    return Card(
      color: _green,
      elevation: 0,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(Icons.admin_panel_settings_outlined,
                    color: Colors.white, size: 30),
                SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'مركز التحكم',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            const Text(
              'راجع الطلبات المعلقة وأدر محتوى التطبيق من مكان واحد.',
              style: TextStyle(color: Color(0xFFE5D38D), height: 1.4),
            ),
            const SizedBox(height: 14),
            Row(
              children: const [
                Expanded(
                  child: _AdminOverviewCount(
                    collection: 'familyMembers',
                    label: 'النسب',
                    icon: Icons.fact_check_outlined,
                  ),
                ),
                SizedBox(width: 8),
                Expanded(
                  child: _AdminOverviewCount(
                    collection: 'graduates',
                    label: 'الخريجين',
                    icon: Icons.school_outlined,
                  ),
                ),
                SizedBox(width: 8),
                Expanded(
                  child: _AdminOverviewCount(
                    collection: 'posts',
                    label: 'المنشورات',
                    icon: Icons.post_add,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _AdminOverviewCount extends StatelessWidget {
  const _AdminOverviewCount({
    required this.collection,
    required this.label,
    required this.icon,
  });

  final String collection;
  final String label;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance.collection(collection).snapshots(),
      builder: (context, snapshot) {
        final count = (snapshot.data?.docs ?? [])
            .where((doc) => doc.data()['status'] == 'pending')
            .length;
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.white24),
          ),
          child: Column(
            children: [
              Icon(icon, color: Colors.white),
              const SizedBox(height: 5),
              Text(
                '$count',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: Colors.white70, fontSize: 12),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _AdminSectionTitle extends StatelessWidget {
  const _AdminSectionTitle(this.title);

  final String title;

  @override
  Widget build(BuildContext context) {
    return Text(
      title,
      style: const TextStyle(
        fontSize: 18,
        fontWeight: FontWeight.bold,
        color: _darkGreen,
      ),
    );
  }
}

class AdminDashboardScreen extends StatelessWidget {
  const AdminDashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(title: const Text('لوحة المدير'), centerTitle: true),
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            const AdminDashboardOverview(),
            const SizedBox(height: 18),
            const _AdminSectionTitle('طلبات تحتاج مراجعة'),
            const SizedBox(height: 12),
            const Text(
              'إدارة الطلبات',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 14),
            AdminDashboardCard(
              title: 'طلبات النسب',
              subtitle: 'مراجعة الهوية الشخصية أو دفتر العائلة ومكان الإقامة',
              icon: Icons.fact_check_outlined,
              collection: 'familyMembers',
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => const AdminLineageRequestsScreen(),
                ),
              ),
            ),
            const SizedBox(height: 12),
            AdminDashboardCard(
              title: 'طلبات الخريجين',
              subtitle: 'مراجعة بيانات الخريجين قبل ظهورها',
              icon: Icons.school_outlined,
              collection: 'graduates',
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => const AdminGraduatesScreen(),
                ),
              ),
            ),
            const SizedBox(height: 12),
            AdminDashboardCard(
              title: 'طلبات المنشورات',
              subtitle: 'مراجعة وقبول منشورات الأعضاء',
              icon: Icons.post_add,
              collection: 'posts',
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const AdminReviewScreen()),
              ),
            ),
            const SizedBox(height: 12),
            AdminDashboardCard(
              title: 'الأعضاء',
              subtitle: 'توثيق الأعضاء وإدارة بياناتهم',
              icon: Icons.groups_outlined,
              collection: 'members',
              countPendingOnly: false,
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const AdminMembersScreen()),
              ),
            ),
            const SizedBox(height: 12),
            AdminDashboardCard(
              title: 'المراسلات',
              subtitle: 'متابعة غرفة العائلة والمحادثات',
              icon: Icons.forum_outlined,
              collection: 'chatMessages',
              countPendingOnly: false,
              countLabel: 'رسالة',
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const FamilyChatScreen()),
              ),
            ),
            const SizedBox(height: 12),
            AdminDashboardCard(
              title: 'الإعلانات',
              subtitle: 'إضافة وإدارة إعلانات التطبيق',
              icon: Icons.campaign_outlined,
              collection: 'announcements',
              countPendingOnly: false,
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(
                    builder: (_) => const AdminAnnouncementsScreen()),
              ),
            ),
            const SizedBox(height: 12),
            AdminDashboardCard(
              title: 'المناسبات',
              subtitle: 'إضافة وإدارة المناسبات العائلية',
              icon: Icons.event_outlined,
              collection: 'events',
              countPendingOnly: false,
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const AdminEventsScreen()),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class AdminDashboardCard extends StatelessWidget {
  const AdminDashboardCard({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.collection,
    required this.onTap,
    this.countPendingOnly = true,
    this.countLabel = 'عضو',
    super.key,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final String collection;
  final VoidCallback onTap;
  final bool countPendingOnly;
  final String countLabel;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance.collection(collection).snapshots(),
      builder: (context, snapshot) {
        final docs = snapshot.data?.docs ?? [];
        final count = countPendingOnly
            ? docs.where((doc) => doc.data()['status'] == 'pending').length
            : docs.length;

        return Card(
          color: Colors.white,
          elevation: 0,
          child: ListTile(
            contentPadding: const EdgeInsets.all(14),
            leading: CircleAvatar(
              backgroundColor: const Color(0xFFEAF5E9),
              child: Icon(icon, color: _green),
            ),
            title: Text(title,
                style: const TextStyle(fontWeight: FontWeight.bold)),
            subtitle: Text(
                '$subtitle\n${countPendingOnly ? '$count طلب معلق' : '$count $countLabel'}'),
            isThreeLine: true,
            trailing: const Icon(Icons.chevron_left),
            onTap: onTap,
          ),
        );
      },
    );
  }
}

// ignore: unused_element
class _QuickServices extends StatelessWidget {
  final services = const [
    (Icons.account_tree, 'شجرة العائلة', Color(0xFFEAF5E9)),
    (Icons.groups, 'دليل الأعضاء', Color(0xFFEDEBFF)),
    (Icons.forum_outlined, 'المراسلات', Color(0xFFEAF5FF)),
    (Icons.campaign, 'إعلانات', Color(0xFFFFF4DF)),
    (Icons.help_outline, 'الاستشارات', Color(0xFFFFF7E6)),
  ];

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('خدمات سريعة',
            style: TextStyle(
                fontSize: 18, fontWeight: FontWeight.bold, color: _darkGreen)),
        const SizedBox(height: 12),
        SizedBox(
          height: 94,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: services.length,
            separatorBuilder: (_, __) => const SizedBox(width: 12),
            itemBuilder: (context, index) {
              final item = services[index];
              return InkWell(
                borderRadius: BorderRadius.circular(16),
                onTap: () {
                  if (item.$2 == 'شجرة العائلة') {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => const TribeTreeScreen(),
                      ),
                    );
                  } else if (item.$2 == 'المراسلات') {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => const FamilyChatScreen(),
                      ),
                    );
                  } else if (item.$2 == 'دليل الأعضاء') {
                    Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const SearchScreen()),
                    );
                  } else if (item.$2 == 'إعلانات') {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => const AllAnnouncementsScreen(),
                      ),
                    );
                  } else if (item.$2 == 'الاستشارات') {
                    _showComingSoonSnack(context, 'قسم الاستشارات');
                  }
                },
                child: SizedBox(
                  width: 82,
                  child: Column(
                    children: [
                      Container(
                        width: 54,
                        height: 54,
                        decoration: BoxDecoration(
                            color: item.$3,
                            borderRadius: BorderRadius.circular(14)),
                        child: Icon(item.$1, color: _green),
                      ),
                      const SizedBox(height: 7),
                      Text(item.$2,
                          textAlign: TextAlign.center,
                          style: const TextStyle(fontSize: 12)),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _Composer extends StatelessWidget {
  const _Composer();

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 0,
      color: Colors.white,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            const CircleAvatar(child: Icon(Icons.person)),
            const SizedBox(width: 10),
            Expanded(
              child: InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const SubmitPostScreen()),
                ),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  decoration: BoxDecoration(
                    border: Border.all(color: Colors.black12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Text('ماذا تريد أن تنشر؟',
                      style: TextStyle(color: Colors.black45)),
                ),
              ),
            ),
            IconButton(
                onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute(
                          builder: (_) => const SubmitPostScreen()),
                    ),
                icon: const Icon(Icons.image_outlined, color: _green)),
          ],
        ),
      ),
    );
  }
}

class PostCard extends StatelessWidget {
  const PostCard({
    required this.postId,
    required this.name,
    required this.subtitle,
    required this.text,
    required this.mediaType,
    required this.mediaUrl,
    required this.imageIcon,
    required this.likedBy,
    required this.savedBy,
    super.key,
  });

  final String postId;
  final String name;
  final String subtitle;
  final String text;
  final String mediaType;
  final String mediaUrl;
  final IconData imageIcon;
  final List<String> likedBy;
  final List<String> savedBy;

  Future<void> _toggleLike() {
    final liked = likedBy.contains(_currentMemberId);
    return FirebaseFirestore.instance.collection('posts').doc(postId).update({
      'likedBy': liked
          ? FieldValue.arrayRemove([_currentMemberId])
          : FieldValue.arrayUnion([_currentMemberId]),
      'likesCount': FieldValue.increment(liked ? -1 : 1),
    });
  }

  Future<void> _toggleSave() {
    final saved = savedBy.contains(_currentMemberId);
    return FirebaseFirestore.instance.collection('posts').doc(postId).update({
      'savedBy': saved
          ? FieldValue.arrayRemove([_currentMemberId])
          : FieldValue.arrayUnion([_currentMemberId]),
      'savesCount': FieldValue.increment(saved ? -1 : 1),
    });
  }

  void _openDetails(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => PostDetailsScreen(
          postId: postId,
          name: name,
          subtitle: subtitle,
          text: text,
          mediaType: mediaType,
          mediaUrl: mediaUrl,
          imageIcon: imageIcon,
          initialLikedBy: likedBy,
          initialSavedBy: savedBy,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      color: Colors.white,
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 14),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => _openDetails(context),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const CircleAvatar(child: Icon(Icons.person)),
                  const SizedBox(width: 10),
                  Expanded(
                      child: Text(name,
                          style: const TextStyle(fontWeight: FontWeight.bold))),
                  const Icon(Icons.more_horiz),
                ],
              ),
              Text(subtitle,
                  style: const TextStyle(color: Colors.black54, fontSize: 12)),
              const SizedBox(height: 12),
              if (text.isNotEmpty) Text(text),
              if (mediaUrl.isNotEmpty || mediaType != 'text') ...[
                if (text.isNotEmpty) const SizedBox(height: 12),
                PostMediaPreview(
                  mediaType: mediaType,
                  mediaUrl: mediaUrl,
                  fallbackIcon: imageIcon,
                ),
              ],
              const SizedBox(height: 10),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _ActionButton(
                    icon: likedBy.contains(_currentMemberId)
                        ? Icons.thumb_up_alt
                        : Icons.thumb_up_alt_outlined,
                    label:
                        likedBy.isEmpty ? 'أعجبني' : 'أعجبني ${likedBy.length}',
                    onPressed: _toggleLike,
                  ),
                  _ActionButton(
                    icon: Icons.comment_outlined,
                    label: 'تعليق',
                    onPressed: () => _openDetails(context),
                  ),
                  _ActionButton(
                    icon: savedBy.contains(_currentMemberId)
                        ? Icons.bookmark
                        : Icons.bookmark_border,
                    label: savedBy.contains(_currentMemberId) ? 'محفوظ' : 'حفظ',
                    onPressed: _toggleSave,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class PostMediaPreview extends StatelessWidget {
  const PostMediaPreview({
    required this.mediaType,
    required this.mediaUrl,
    required this.fallbackIcon,
    super.key,
  });

  final String mediaType;
  final String mediaUrl;
  final IconData fallbackIcon;

  @override
  Widget build(BuildContext context) {
    if (mediaType == 'image' && mediaUrl.isNotEmpty) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: Image.network(
          mediaUrl,
          height: 210,
          width: double.infinity,
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => _MediaPlaceholder(
            icon: fallbackIcon,
            label: 'تعذر عرض الصورة',
          ),
        ),
      );
    }

    if (mediaType == 'video' && mediaUrl.isNotEmpty) {
      return InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => _showComingSoonSnack(context, 'مشغل الفيديو'),
        child: const _MediaPlaceholder(
          icon: Icons.play_circle_outline,
          label: 'مقطع فيديو',
        ),
      );
    }

    return _MediaPlaceholder(icon: fallbackIcon, label: 'منشور');
  }
}

class _MediaPlaceholder extends StatelessWidget {
  const _MediaPlaceholder({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 145,
      width: double.infinity,
      decoration: BoxDecoration(
        color: const Color(0xFFE9F2F0),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 58, color: _green),
          const SizedBox(height: 8),
          Text(label, style: const TextStyle(color: _darkGreen)),
        ],
      ),
    );
  }
}

class PostDetailsScreen extends StatefulWidget {
  const PostDetailsScreen({
    required this.postId,
    required this.name,
    required this.subtitle,
    required this.text,
    required this.mediaType,
    required this.mediaUrl,
    required this.imageIcon,
    required this.initialLikedBy,
    required this.initialSavedBy,
    super.key,
  });

  final String postId;
  final String name;
  final String subtitle;
  final String text;
  final String mediaType;
  final String mediaUrl;
  final IconData imageIcon;
  final List<String> initialLikedBy;
  final List<String> initialSavedBy;

  @override
  State<PostDetailsScreen> createState() => _PostDetailsScreenState();
}

class _PostDetailsScreenState extends State<PostDetailsScreen> {
  final _commentController = TextEditingController();
  bool _sending = false;

  Future<void> _toggleLike(List<String> likedBy) {
    final liked = likedBy.contains(_currentMemberId);
    return FirebaseFirestore.instance
        .collection('posts')
        .doc(widget.postId)
        .update({
      'likedBy': liked
          ? FieldValue.arrayRemove([_currentMemberId])
          : FieldValue.arrayUnion([_currentMemberId]),
      'likesCount': FieldValue.increment(liked ? -1 : 1),
    });
  }

  Future<void> _toggleSave(List<String> savedBy) {
    final saved = savedBy.contains(_currentMemberId);
    return FirebaseFirestore.instance
        .collection('posts')
        .doc(widget.postId)
        .update({
      'savedBy': saved
          ? FieldValue.arrayRemove([_currentMemberId])
          : FieldValue.arrayUnion([_currentMemberId]),
      'savesCount': FieldValue.increment(saved ? -1 : 1),
    });
  }

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  Future<void> _sendComment() async {
    final text = _commentController.text.trim();
    if (text.isEmpty || _sending) return;

    setState(() => _sending = true);
    try {
      final member = await FirebaseFirestore.instance
          .collection('members')
          .doc(_currentMemberId)
          .get();
      final data = member.data() ?? {};
      final authorName = (data['name'] as String?)?.trim();

      await FirebaseFirestore.instance
          .collection('posts')
          .doc(widget.postId)
          .collection('comments')
          .add({
        'senderId': _currentMemberId,
        'senderName': authorName == null || authorName.isEmpty
            ? FirebaseAuth.instance.currentUser?.email ?? 'عضو'
            : authorName,
        'text': text,
        'createdAt': FieldValue.serverTimestamp(),
      });

      _commentController.clear();
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('تعذر إرسال التعليق')),
      );
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _deleteComment(String commentId) async {
    await FirebaseFirestore.instance
        .collection('posts')
        .doc(widget.postId)
        .collection('comments')
        .doc(commentId)
        .delete();
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(title: const Text('تفاصيل المنشور'), centerTitle: true),
        body: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
                    stream: FirebaseFirestore.instance
                        .collection('posts')
                        .doc(widget.postId)
                        .snapshots(),
                    builder: (context, snapshot) {
                      final likedBy = List<String>.from(
                        snapshot.data?.data()?['likedBy'] ??
                            widget.initialLikedBy,
                      );
                      final savedBy = List<String>.from(
                        snapshot.data?.data()?['savedBy'] ??
                            widget.initialSavedBy,
                      );
                      final liked = likedBy.contains(_currentMemberId);
                      final saved = savedBy.contains(_currentMemberId);
                      return Card(
                        color: Colors.white,
                        elevation: 0,
                        margin: const EdgeInsets.only(bottom: 12),
                        child: ListTile(
                          leading: CircleAvatar(
                            backgroundColor: const Color(0xFFEAF5E9),
                            child: Icon(
                              liked
                                  ? Icons.thumb_up_alt
                                  : Icons.thumb_up_alt_outlined,
                              color: _green,
                            ),
                          ),
                          title: Text(
                              '${likedBy.length} إعجاب • ${savedBy.length} حفظ'),
                          subtitle: Text(liked
                              ? 'أنت معجب بهذا المنشور'
                              : 'اضغط لإضافة إعجابك'),
                          trailing: Wrap(
                            spacing: 8,
                            children: [
                              FilledButton(
                                style: FilledButton.styleFrom(
                                    backgroundColor: _green),
                                onPressed: () => _toggleLike(likedBy),
                                child: Text(liked ? 'إلغاء' : 'أعجبني'),
                              ),
                              IconButton.outlined(
                                tooltip: saved ? 'إلغاء الحفظ' : 'حفظ',
                                onPressed: () => _toggleSave(savedBy),
                                icon: Icon(saved
                                    ? Icons.bookmark
                                    : Icons.bookmark_border),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                  Card(
                    color: Colors.white,
                    elevation: 0,
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const CircleAvatar(child: Icon(Icons.person)),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  widget.name,
                                  style: const TextStyle(
                                      fontWeight: FontWeight.bold),
                                ),
                              ),
                            ],
                          ),
                          Text(widget.subtitle,
                              style: const TextStyle(
                                  color: Colors.black54, fontSize: 12)),
                          const SizedBox(height: 12),
                          if (widget.text.isNotEmpty)
                            Text(widget.text,
                                style:
                                    const TextStyle(fontSize: 16, height: 1.5)),
                          if (widget.mediaUrl.isNotEmpty ||
                              widget.mediaType != 'text') ...[
                            if (widget.text.isNotEmpty)
                              const SizedBox(height: 12),
                            PostMediaPreview(
                              mediaType: widget.mediaType,
                              mediaUrl: widget.mediaUrl,
                              fallbackIcon: widget.imageIcon,
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'التعليقات',
                    style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                    stream: FirebaseFirestore.instance
                        .collection('posts')
                        .doc(widget.postId)
                        .collection('comments')
                        .orderBy('createdAt', descending: false)
                        .snapshots(),
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return const Center(child: CircularProgressIndicator());
                      }
                      if (snapshot.hasError) {
                        return const _InfoBanner(
                          icon: Icons.error_outline,
                          text: 'تعذر تحميل التعليقات',
                        );
                      }
                      final comments = snapshot.data?.docs ?? [];
                      if (comments.isEmpty) {
                        return const _InfoBanner(
                          icon: Icons.comment_outlined,
                          text: 'لا توجد تعليقات بعد',
                        );
                      }
                      return Column(
                        children: [
                          for (final comment in comments)
                            _CommentTile(
                              data: comment.data(),
                              onDelete: () => _deleteComment(comment.id),
                            ),
                        ],
                      );
                    },
                  ),
                ],
              ),
            ),
            SafeArea(
              top: false,
              child: Container(
                padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
                decoration: const BoxDecoration(
                  color: Colors.white,
                  border: Border(top: BorderSide(color: Colors.black12)),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _commentController,
                        minLines: 1,
                        maxLines: 4,
                        decoration: InputDecoration(
                          hintText: 'اكتب تعليقاً',
                          filled: true,
                          fillColor: _softBg,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton.filled(
                      style: IconButton.styleFrom(backgroundColor: _green),
                      onPressed: _sending ? null : _sendComment,
                      icon: _sending
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.send),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CommentTile extends StatelessWidget {
  const _CommentTile({required this.data, required this.onDelete});

  final Map<String, dynamic> data;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final senderId = data['senderId'] as String? ?? '';
    final canDelete = senderId == _currentMemberId || _isOwnerAdminEmail;

    return Card(
      color: Colors.white,
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: const CircleAvatar(
          backgroundColor: Color(0xFFEAF5E9),
          child: Icon(Icons.person_outline, color: _green),
        ),
        title: Text(
          data['senderName'] as String? ?? 'عضو',
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Text(data['text'] as String? ?? ''),
        trailing: canDelete
            ? IconButton(
                tooltip: 'حذف التعليق',
                onPressed: onDelete,
                icon: const Icon(Icons.delete_outline),
              )
            : null,
      ),
    );
  }
}

class MemberCard extends StatelessWidget {
  const MemberCard(
      {required this.name,
      required this.role,
      required this.city,
      required this.verified,
      this.memberId,
      super.key});

  final String name;
  final String role;
  final String city;
  final bool verified;
  final String? memberId;

  Future<void> _startChat(BuildContext context) async {
    if (memberId == null || memberId == _currentMemberId) return;
    final ids = [_currentMemberId, memberId!]..sort();
    final chatId = ids.join('_');
    final current = await FirebaseFirestore.instance
        .collection('members')
        .doc(_currentMemberId)
        .get();
    final currentName = current.data()?['name'] as String? ??
        FirebaseAuth.instance.currentUser?.email ??
        'أنا';

    await FirebaseFirestore.instance
        .collection('privateChats')
        .doc(chatId)
        .set({
      'participantIds': ids,
      'participantNames': {
        _currentMemberId: currentName,
        memberId!: name,
      },
      'unreadCounts': {
        _currentMemberId: 0,
        memberId!: 0,
      },
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));

    if (!context.mounted) return;
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => PrivateChatScreen(chatId: chatId, title: name),
      ),
    );
  }

  void _showProfile(BuildContext context) {
    showModalBottomSheet(
      context: context,
      showDragHandle: true,
      builder: (context) => Directionality(
        textDirection: TextDirection.rtl,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const CircleAvatar(
                radius: 34,
                backgroundColor: Color(0xFFEAF5E9),
                child: Icon(Icons.person_outline, color: _green, size: 34),
              ),
              const SizedBox(height: 12),
              Text(
                name,
                textAlign: TextAlign.center,
                style:
                    const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 6),
              Chip(
                avatar: Icon(
                  verified ? Icons.verified : Icons.pending_outlined,
                  color: verified ? _green : Colors.black54,
                  size: 18,
                ),
                label: Text(verified ? 'عضو موثق' : 'غير موثق'),
              ),
              const SizedBox(height: 6),
              Text(
                [role, city].where((item) => item.isNotEmpty).join('\n'),
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.black54),
              ),
              const SizedBox(height: 18),
              FilledButton.icon(
                style: FilledButton.styleFrom(backgroundColor: _green),
                onPressed: memberId == null || memberId == _currentMemberId
                    ? null
                    : () {
                        Navigator.of(context).pop();
                        _startChat(context);
                      },
                icon: const Icon(Icons.chat_outlined),
                label: const Text('بدء محادثة'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      color: Colors.white,
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        onTap: () => _showProfile(context),
        leading: CircleAvatar(
          backgroundColor:
              verified ? const Color(0xFFEAF5E9) : const Color(0xFFF2F2F2),
          child: Icon(
            verified ? Icons.verified : Icons.person_outline,
            color: verified ? _green : Colors.black54,
          ),
        ),
        title: Text(name, style: const TextStyle(fontWeight: FontWeight.bold)),
        subtitle: Text([
          if (role.isNotEmpty) role,
          if (city.isNotEmpty) city,
          verified ? 'عضو موثق' : 'غير موثق',
        ].join('\n')),
        isThreeLine: true,
        trailing: FilledButton.icon(
          style: FilledButton.styleFrom(backgroundColor: _green),
          onPressed: memberId == null || memberId == _currentMemberId
              ? null
              : () => _startChat(context),
          icon: const Icon(Icons.chat_outlined, size: 16),
          label: const Text('مراسلة'),
        ),
      ),
    );
  }
}

class GraduateCard extends StatelessWidget {
  const GraduateCard({required this.data, super.key});

  final Map<String, dynamic> data;

  @override
  Widget build(BuildContext context) {
    final name = data['name'] as String? ?? 'خريج';
    final major = data['major'] as String? ?? '';
    final university = data['university'] as String? ?? '';
    final year = data['year'] as String? ?? '';
    final city = data['city'] as String? ?? '';

    return Card(
      color: Colors.white,
      elevation: 0,
      margin: const EdgeInsets.only(top: 12),
      child: ListTile(
        leading: const CircleAvatar(child: Icon(Icons.person)),
        title: Text(name, style: const TextStyle(fontWeight: FontWeight.bold)),
        subtitle: Text(
          [
            major,
            university,
            [year, city].where((item) => item.isNotEmpty).join(' - '),
          ].where((item) => item.isNotEmpty).join('\n'),
        ),
        isThreeLine: true,
        trailing: FilledButton.icon(
          style: FilledButton.styleFrom(backgroundColor: _green),
          onPressed: () => _showComingSoonSnack(context, 'التواصل مع الخريجين'),
          icon: const Icon(Icons.chat, size: 16),
          label: const Text('تواصل'),
        ),
      ),
    );
  }
}

class _Tabs extends StatelessWidget {
  const _Tabs({required this.labels});
  final List<String> labels;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: labels.map((label) {
        final selected = label == labels.first;
        return Expanded(
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 10),
            decoration: BoxDecoration(
              border: Border(
                  bottom: BorderSide(
                      color: selected ? _green : Colors.transparent, width: 2)),
            ),
            child: Text(
              label,
              textAlign: TextAlign.center,
              style: TextStyle(
                  fontWeight: selected ? FontWeight.bold : FontWeight.normal,
                  color: selected ? _green : Colors.black54),
            ),
          ),
        );
      }).toList(),
    );
  }
}

class _ActionButton extends StatelessWidget {
  const _ActionButton({
    required this.icon,
    required this.label,
    required this.onPressed,
  });
  final IconData icon;
  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return TextButton.icon(
      onPressed: onPressed,
      icon: Icon(icon, size: 18),
      label: Text(label),
    );
  }
}

class _StatBox extends StatelessWidget {
  const _StatBox({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.black12),
      ),
      child: Column(
        children: [
          Text(label,
              style: const TextStyle(fontSize: 12, color: Colors.black54)),
          const SizedBox(height: 4),
          Text(value,
              style:
                  const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }
}

class _SettingsTile extends StatelessWidget {
  const _SettingsTile({required this.icon, required this.title, this.color});
  final IconData icon;
  final String title;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      tileColor: Colors.white,
      leading: Icon(icon, color: color ?? _darkGreen),
      title: Text(title, style: TextStyle(color: color)),
      trailing: const Icon(Icons.chevron_left),
      onTap: () {
        if (icon == Icons.person_outline) {
          Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => const EditMemberProfileScreen()),
          );
        } else if (icon == Icons.privacy_tip_outlined) {
          Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => const PrivacySettingsScreen()),
          );
        } else if (icon == Icons.notifications_none) {
          Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => const NotificationsScreen()),
          );
        } else if (icon == Icons.bookmark_border) {
          Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => const SavedPostsScreen()),
          );
        } else if (icon == Icons.logout) {
          FirebaseAuth.instance.signOut();
          Navigator.of(context).pushAndRemoveUntil(
            MaterialPageRoute(builder: (_) => const LoginScreen()),
            (_) => false,
          );
        }
      },
    );
  }
}

class FamilyLogo extends StatelessWidget {
  const FamilyLogo({required this.size, super.key});
  final double size;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(size: Size.square(size), painter: _LogoPainter());
  }
}

class _LogoPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final stroke = Paint()
      ..color = _gold
      ..style = PaintingStyle.stroke
      ..strokeWidth = size.width * 0.035
      ..strokeCap = StrokeCap.round;
    final fill = Paint()
      ..color = _gold
      ..style = PaintingStyle.fill;

    final shield = Path()
      ..moveTo(size.width * .5, size.height * .08)
      ..lineTo(size.width * .82, size.height * .22)
      ..quadraticBezierTo(size.width * .78, size.height * .72, size.width * .5,
          size.height * .9)
      ..quadraticBezierTo(size.width * .22, size.height * .72, size.width * .18,
          size.height * .22)
      ..close();
    canvas.drawPath(shield, stroke);
    canvas.drawCircle(
        Offset(size.width * .5, size.height * .46), size.width * .075, fill);
    canvas.drawCircle(
        Offset(size.width * .36, size.height * .55), size.width * .06, fill);
    canvas.drawCircle(
        Offset(size.width * .64, size.height * .55), size.width * .06, fill);
    canvas.drawArc(
        Rect.fromLTWH(size.width * .24, size.height * .52, size.width * .52,
            size.height * .34),
        3.65,
        2.25,
        false,
        stroke);
    for (var i = 0; i < 10; i++) {
      final angle = -1.35 + i * .3;
      final start = Offset(size.width * .5, size.height * .28);
      final end = Offset(
        size.width * (.5 + .2 * math.cos(angle)),
        size.height * (.28 + .22 * math.sin(angle).abs()),
      );
      canvas.drawLine(start, end, stroke);
      canvas.drawCircle(end, size.width * .013, fill);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _FamilyLine extends StatelessWidget {
  const _FamilyLine();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 100,
      width: double.infinity,
      child: CustomPaint(painter: _FamilyLinePainter()),
    );
  }
}

class _FamilyLinePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = _gold.withValues(alpha: .75)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6;
    final path = Path()
      ..moveTo(0, size.height * .65)
      ..quadraticBezierTo(size.width * .18, size.height * .18, size.width * .36,
          size.height * .62)
      ..quadraticBezierTo(size.width * .55, size.height * .28, size.width * .72,
          size.height * .6)
      ..quadraticBezierTo(
          size.width * .86, size.height * .2, size.width, size.height * .52);
    canvas.drawPath(path, paint);

    for (final x in [.16, .25, .36, .48, .58, .68]) {
      final dx = size.width * x;
      canvas.drawCircle(Offset(dx, size.height * .72), 7, paint);
      canvas.drawLine(
          Offset(dx, size.height * .79), Offset(dx, size.height * .54), paint);
      canvas.drawLine(Offset(dx, size.height * .64),
          Offset(dx - 13, size.height * .72), paint);
      canvas.drawLine(Offset(dx, size.height * .64),
          Offset(dx + 13, size.height * .72), paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

// ignore: unused_element
void _showCreateSheet(BuildContext context) {
  showModalBottomSheet(
    context: context,
    showDragHandle: true,
    builder: (_) => Directionality(
      textDirection: TextDirection.rtl,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: const [
            Text('إضافة جديدة',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
            SizedBox(height: 14),
            ListTile(leading: Icon(Icons.edit_note), title: Text('منشور جديد')),
            ListTile(leading: Icon(Icons.event), title: Text('مناسبة')),
            ListTile(leading: Icon(Icons.work), title: Text('فرصة عمل')),
            ListTile(leading: Icon(Icons.campaign), title: Text('إعلان')),
          ],
        ),
      ),
    ),
  );
}
