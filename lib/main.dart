import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'firebase_options.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  runApp(const EVChargingApp());
}

const Color primaryGreen = Color(0xFF087F5B);
const Color darkGreen = Color(0xFF064E3B);
const Color backgroundColor = Color(0xFFF4F8F5);
const Color surfaceBorder = Color(0xFFE2EBE5);
const Color softGreen = Color(0xFFE7F4EC);

class EVChargingApp extends StatelessWidget {
  const EVChargingApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
        debugShowCheckedModeBanner: false,
        title: 'EV Charging App',
        theme: ThemeData(
          useMaterial3: true,
          fontFamily: 'Roboto',
          scaffoldBackgroundColor: backgroundColor,
          colorScheme: ColorScheme.fromSeed(
            seedColor: primaryGreen,
            primary: primaryGreen,
            surface: Colors.white,
          ),
          appBarTheme: const AppBarTheme(
            backgroundColor: Colors.white,
            foregroundColor: darkGreen,
            elevation: 0,
            centerTitle: false,
            titleTextStyle: TextStyle(
              color: darkGreen,
              fontSize: 20,
              fontWeight: FontWeight.w800,
            ),
          ),
          cardTheme: CardThemeData(
            color: Colors.white,
            elevation: 0,
            margin: EdgeInsets.zero,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
              side: const BorderSide(color: surfaceBorder),
            ),
          ),
          inputDecorationTheme: InputDecorationTheme(
            filled: true,
            fillColor: Colors.white,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16, vertical: 17,
            ),
            hintStyle: const TextStyle(color: Color(0xFF91A199)),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: surfaceBorder),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: surfaceBorder),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: primaryGreen, width: 1.6),
            ),
          ),
          elevatedButtonTheme: ElevatedButtonThemeData(
            style: ElevatedButton.styleFrom(
              backgroundColor: primaryGreen,
              foregroundColor: Colors.white,
              elevation: 0,
              minimumSize: const Size(0, 52),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
              textStyle: const TextStyle(
                fontSize: 15, fontWeight: FontWeight.w700,
              ),
            ),
          ),
          outlinedButtonTheme: OutlinedButtonThemeData(
            style: OutlinedButton.styleFrom(
              foregroundColor: darkGreen,
              side: const BorderSide(color: surfaceBorder),
              minimumSize: const Size(0, 48),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(13),
              ),
            ),
          ),
        ),
        home: const AuthGate(),
      );
}

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, authSnapshot) {
        if (authSnapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        final user = authSnapshot.data;
        if (user == null) return const WelcomeScreen();

        return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
          stream: FirebaseFirestore.instance
              .collection('users')
              .doc(user.uid)
              .snapshots(),
          builder: (context, profileSnapshot) {
            if (profileSnapshot.connectionState == ConnectionState.waiting) {
              return const Scaffold(
                body: Center(child: CircularProgressIndicator()),
              );
            }
            if (profileSnapshot.hasError) {
              return const Scaffold(
                body: Center(child: Text('Unable to load account. Please try again.')),
              );
            }

            final profile = profileSnapshot.data?.data();
            final role = (profile?['role'] ?? 'user').toString();
            final ownerStatus = (profile?['status'] ??
                    profile?['ownerStatus'] ?? 'notApplicable')
                .toString();

            if (role == 'admin') return const AdminDashboardScreen();
            if (role == 'stationOwner' && ownerStatus != 'approved') {
              return const OwnerPendingScreen();
            }
            return const HomeScreen();
          },
        );
      },
    );
  }
}


class AdminDashboardScreen extends StatelessWidget {
  const AdminDashboardScreen({super.key});

  static const Color primaryGreen = Color(0xFF159B62);
  static const Color darkGreen = Color(0xFF08613D);
  static const Color background = Color(0xFFF4F8F5);

  Future<void> updateOwnerStatus(
    BuildContext context,
    String uid,
    String status,
  ) async {
    try {
      await FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .update({
        'status': status,
        'ownerStatus': status,
        if (status == 'approved')
          'approvedAt': FieldValue.serverTimestamp(),
        if (status == 'rejected')
          'rejectedAt': FieldValue.serverTimestamp(),
      });

      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              status == 'approved'
                  ? 'Station owner approved successfully.'
                  : 'Station owner rejected.',
            ),
            backgroundColor:
                status == 'approved' ? primaryGreen : Colors.red.shade700,
          ),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Update failed: $e'),
            backgroundColor: Colors.red.shade700,
          ),
        );
      }
    }
  }

  Widget _buildHeader() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [darkGreen, primaryGreen],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
      ),
      child: const Row(
        children: [
          CircleAvatar(
            radius: 28,
            backgroundColor: Color(0x33FFFFFF),
            child: Icon(
              Icons.admin_panel_settings,
              color: Colors.white,
              size: 32,
            ),
          ),
          SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Admin Dashboard',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                SizedBox(height: 6),
                Text(
                  'Manage your EV charging platform',
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionTitle(String title, String subtitle) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: Color(0xFF183B2B),
          ),
        ),
        const SizedBox(height: 5),
        Text(
          subtitle,
          style: TextStyle(
            fontSize: 13,
            color: Colors.grey.shade600,
          ),
        ),
      ],
    );
  }

  Widget _buildOwnerCard(
    BuildContext context,
    QueryDocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data();

    final name = (data['name'] ?? 'Station Owner').toString();
    final email = (data['email'] ?? '-').toString();
    final phone = (data['phone'] ?? '-').toString();

    return Card(
      elevation: 2,
      color: Colors.white,
      margin: const EdgeInsets.only(bottom: 14),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: Colors.grey.shade200),
      ),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 23,
                  backgroundColor: const Color(0xFFE5F5EC),
                  child: const Icon(
                    Icons.person,
                    color: darkGreen,
                    size: 26,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    name,
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF183B2B),
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFF3D9),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Text(
                    'PENDING',
                    style: TextStyle(
                      color: Color(0xFF986000),
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            _ownerDetail(Icons.email_outlined, email),
            const SizedBox(height: 10),
            _ownerDetail(Icons.phone_outlined, phone),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () => updateOwnerStatus(
                      context,
                      doc.id,
                      'approved',
                    ),
                    icon: const Icon(Icons.check_circle_outline),
                    label: const Text('Approve'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: primaryGreen,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 13),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => updateOwnerStatus(
                      context,
                      doc.id,
                      'rejected',
                    ),
                    icon: const Icon(Icons.cancel_outlined),
                    label: const Text('Reject'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.red.shade700,
                      side: BorderSide(color: Colors.red.shade300),
                      padding: const EdgeInsets.symmetric(vertical: 13),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _ownerDetail(IconData icon, String value) {
    return Row(
      children: [
        Icon(icon, size: 18, color: primaryGreen),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            value,
            style: const TextStyle(
              fontSize: 13,
              color: Color(0xFF53645A),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildCountCard(int count) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE1ECE4)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(13),
            decoration: BoxDecoration(
              color: const Color(0xFFE5F5EC),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(
              Icons.pending_actions,
              color: darkGreen,
              size: 27,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '$count',
                  style: const TextStyle(
                    fontSize: 27,
                    fontWeight: FontWeight.bold,
                    color: darkGreen,
                  ),
                ),
                const Text(
                  'Pending Owner Requests',
                  style: TextStyle(
                    fontSize: 12,
                    color: Color(0xFF64746A),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: background,
      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        elevation: 0,
        title: const Row(
          children: [
            Icon(Icons.bolt, color: primaryGreen, size: 27),
            SizedBox(width: 8),
            Text(
              'EV Charging Admin',
              style: TextStyle(
                color: darkGreen,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Logout',
            icon: const Icon(Icons.logout, color: darkGreen),
            onPressed: () async {
              await FirebaseAuth.instance.signOut();
            },
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance
            .collection('users')
            .where('role', isEqualTo: 'stationOwner')
            .where('status', isEqualTo: 'pending')
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(color: primaryGreen),
            );
          }

          if (snapshot.hasError) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'Could not load owner requests.\nPlease check Firestore rules.',
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }

          final owners = snapshot.data?.docs ?? [];

          return ListView(
            padding: const EdgeInsets.all(22),
            children: [
              _buildHeader(),
              const SizedBox(height: 26),
              _buildSectionTitle(
                'Dashboard Overview',
                'Monitor your platform activity',
              ),
              const SizedBox(height: 15),
              _buildCountCard(owners.length),
              const SizedBox(height: 28),
              _buildSectionTitle(
                'Station Owner Requests',
                'Review and manage new station owner applications',
              ),
              const SizedBox(height: 15),
              if (owners.isEmpty)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 38,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: const Color(0xFFE1ECE4)),
                  ),
                  child: Column(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(18),
                        decoration: const BoxDecoration(
                          color: Color(0xFFE5F5EC),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.check_circle_outline,
                          color: primaryGreen,
                          size: 38,
                        ),
                      ),
                      const SizedBox(height: 15),
                      const Text(
                        'All Caught Up!',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: darkGreen,
                        ),
                      ),
                      const SizedBox(height: 7),
                      Text(
                        'There are no pending station owner requests.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Colors.grey.shade600,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                )
              else
                ...owners.map((doc) => _buildOwnerCard(context, doc)),
            ],
          );
        },
      ),
    );
  }
}


class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
        body: Container(
          width: double.infinity,
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [Color(0xFFE6F6EC), Colors.white],
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
            ),
          ),
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(28),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.electric_car,
                      size: 115, color: primaryGreen),
                  const SizedBox(height: 25),
                  const Text('EV CHARGING',
                      style: TextStyle(
                        fontSize: 32,
                        fontWeight: FontWeight.bold,
                        color: darkGreen,
                        letterSpacing: 1.5,
                      )),
                  const SizedBox(height: 12),
                  const Text('Find. Book. Charge.',
                      style: TextStyle(fontSize: 18, color: Colors.black54)),
                  const SizedBox(height: 55),
                  SizedBox(
                    width: double.infinity,
                    height: 55,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: primaryGreen,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      onPressed: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (_) => const LoginScreen()),
                      ),
                      child: const Text('Get Started',
                          style: TextStyle(
                              fontSize: 18, fontWeight: FontWeight.bold)),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
}

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final emailController = TextEditingController();
  final passwordController = TextEditingController();
  bool hidePassword = true;
  bool isLoading = false;

  @override
  void dispose() {
    emailController.dispose();
    passwordController.dispose();
    super.dispose();
  }

  Future<void> login() async {
    final email = emailController.text.trim();
    final password = passwordController.text;
    if (email.isEmpty || password.isEmpty) {
      showMessage(context, 'Please enter your email and password');
      return;
    }
    setState(() => isLoading = true);
    try {
      await FirebaseAuth.instance.signInWithEmailAndPassword(
        email: email,
        password: password,
      );
      if (!mounted) return;
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => const AuthGate()),
        (route) => false,
      );
    } on FirebaseAuthException catch (e) {
      if (mounted) showMessage(context, authErrorMessage(e.code));
    } catch (_) {
      if (mounted) showMessage(context, 'Something went wrong. Please try again.');
    } finally {
      if (mounted) setState(() => isLoading = false);
    }
  }

 
  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Login')),
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 25),
              const Center(
                child: Icon(
                  Icons.ev_station,
                  size: 85,
                  color: primaryGreen,
                ),
              ),
              const SizedBox(height: 18),
              const Center(
                child: Text(
                  'Welcome Back!',
                  style: TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const Center(
                child: Text(
                  'Login to continue',
                  style: TextStyle(color: Colors.grey),
                ),
              ),
              const SizedBox(height: 35),
              const Text(
                'Email Address',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: emailController,
                keyboardType: TextInputType.emailAddress,
                decoration: inputDecoration(
                  'Enter your email',
                  Icons.email_outlined,
                ),
              ),
              const SizedBox(height: 22),
              const Text(
                'Password',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: passwordController,
                obscureText: hidePassword,
                decoration: inputDecoration(
                  'Enter your password',
                  Icons.lock_outline,
                ).copyWith(
                  suffixIcon: IconButton(
                    icon: Icon(
                      hidePassword
                          ? Icons.visibility_off
                          : Icons.visibility,
                    ),
                    onPressed: () =>
                        setState(() => hidePassword = !hidePassword),
                  ),
                ),
              ),
              const SizedBox(height: 30),
              primaryButton(
                isLoading ? 'Please wait...' : 'Login',
                isLoading ? null : login,
              ),
              const SizedBox(height: 18),
              Center(
                child: Wrap(
                  crossAxisAlignment: WrapCrossAlignment.center,
                  alignment: WrapAlignment.center,
                  children: [
                    const Text("Don't have an account?"),
                    TextButton(
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const RegisterScreen(),
                          ),
                        );
                      },
                      child: const Text(
                        'Create Account',
                        style: TextStyle(color: primaryGreen),
                      ),
                    ),
                    TextButton.icon(
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const OwnerRegisterScreen(),
                          ),
                        );
                      },
                      icon: const Icon(Icons.ev_station),
                      label: const Text('Register as Station Owner'),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    }
class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});
  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final nameController = TextEditingController();
  final emailController = TextEditingController();
  final phoneController = TextEditingController();
  final passwordController = TextEditingController();
  final confirmController = TextEditingController();
  bool hidePassword = true;
  bool hideConfirm = true;
  bool isLoading = false;
  String selectedRole = 'user';
  
  @override
  void dispose() {
    nameController.dispose();
    emailController.dispose();
    phoneController.dispose();
    passwordController.dispose();
    confirmController.dispose();
    super.dispose();
  }

  Future<void> register() async {
    final name = nameController.text.trim();
    final email = emailController.text.trim();
    final phone = phoneController.text.trim();
    final password = passwordController.text;
    if (name.isEmpty ||
        email.isEmpty ||
        phone.isEmpty ||
        password.isEmpty ||
        confirmController.text.isEmpty) {
      showMessage(context, 'Please fill all the fields');
      return;
    }
    if (!email.contains('@') || !email.contains('.')) {
      showMessage(context, 'Please enter a valid email address');
      return;
    }
    if (!RegExp(r'^[0-9]{10}$').hasMatch(phone)) {
      showMessage(context, 'Enter a valid 10-digit phone number');
      return;
    }
    if (password.length < 8) {
      showMessage(context, 'Password must contain at least 8 characters');
      return;
    }
    if (password != confirmController.text) {
      showMessage(context, 'Passwords do not match');
      return;
    }

    setState(() => isLoading = true);
    User? newUser;
    try {
      final credential =
          await FirebaseAuth.instance.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );
      newUser = credential.user;
      await newUser!.updateDisplayName(name);
      await FirebaseFirestore.instance
          .collection('users')
          .doc(newUser.uid)
          .set({
       'uid': newUser.uid,
       'name': name,
       'email': email,
       'phone': phone,
       'role': selectedRole,
       'status': selectedRole == 'stationOwner' ? 'pending' : 'notApplicable',
       'ownerStatus': selectedRole == 'stationOwner' ? 'pending' : 'notApplicable',
       'createdAt': FieldValue.serverTimestamp(),
      });
      if (!mounted) return;
      showMessage(context, 'Account created successfully!');
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => const AuthGate()),
        (route) => false,
      );
    } on FirebaseAuthException catch (e) {
      if (mounted) showMessage(context, authErrorMessage(e.code));
    } catch (_) {
      if (!mounted) return;
      showMessage(
        context,
        newUser != null
            ? 'Account created, but profile could not be saved. Check Firestore settings.'
            : 'Something went wrong. Please try again.',
      );
    } finally {
      if (mounted) setState(() => isLoading = false);
    }
  }

  Widget textField(String label, TextEditingController controller,
      IconData icon, {bool obscure = false, Widget? suffix}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        TextField(
          controller: controller,
          obscureText: obscure,
          keyboardType: label == 'Phone Number'
              ? TextInputType.phone
              : label == 'Email Address'
                  ? TextInputType.emailAddress
                  : TextInputType.text,
          decoration:
              inputDecoration('Enter ${label.toLowerCase()}', icon).copyWith(
            suffixIcon: suffix,
          ),
        ),
        const SizedBox(height: 18),
      ],
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Create Account')),
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Center(
                child: Icon(Icons.person_add_alt_1,
                    size: 70, color: primaryGreen),
              ),
              const SizedBox(height: 15),
              const Center(
                child: Text('Create Your Account',
                    style:
                        TextStyle(fontSize: 25, fontWeight: FontWeight.bold)),
              ),
              const SizedBox(height: 8),
              const Center(
                child: Text(
                  'Join us and find EV charging stations easily',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.grey),
                ),
              ),
              const SizedBox(height: 30),
              textField('Full Name', nameController, Icons.person),
              textField('Email Address', emailController, Icons.email),
              textField('Phone Number', phoneController, Icons.phone),
              textField(
                'Password',
                passwordController,
                Icons.lock_outline,
                obscure: hidePassword,
                suffix: IconButton(
                  icon: Icon(hidePassword
                      ? Icons.visibility_off
                      : Icons.visibility),
                  onPressed: () =>
                      setState(() => hidePassword = !hidePassword),
                ),
              ),
              textField(
                'Confirm Password',
                confirmController,
                Icons.lock_outline,
                obscure: hideConfirm,
                suffix: IconButton(
                  icon: Icon(
                      hideConfirm ? Icons.visibility_off : Icons.visibility),
                  onPressed: () => setState(() => hideConfirm = !hideConfirm),
                ),
              ),
              primaryButton(
                isLoading ? 'Please wait...' : 'Create Account',
                isLoading ? null : register,
              ),
              const SizedBox(height: 15),
              Center(
                child: TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Already have an account? Login',
                      style: TextStyle(color: primaryGreen)),
                ),
              ),
            ],
          ),
        ),
      );
}

// HOME: SEARCH AND FIRESTORE STATIONS

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final searchController = TextEditingController();
  String searchText = '';

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  String getValue(Map<String, dynamic> data, List<String> keys) {
    for (final key in keys) {
      final value = data[key];
      if (value != null && value.toString().trim().isNotEmpty) {
        return value is List ? value.join(', ') : value.toString();
      }
    }
    return '';
  }

  Widget quickAction(IconData icon, String title, VoidCallback onTap) =>
      Expanded(
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(14),
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 5),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0xFFE0E7E2)),
            ),
            child: Column(
              children: [
                Icon(icon, color: primaryGreen, size: 29),
                const SizedBox(height: 9),
                Text(title,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                        fontSize: 12, fontWeight: FontWeight.w600)),
              ],
            ),
          ),
        ),
      );

  Widget stationCard(QueryDocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data();
    final name =
        getValue(data, ['name', 'stationName', 'station_name', 'title']);
    final address = getValue(data, ['address', 'location', 'city']);
    final chargers =
        getValue(data, ['chargerTypes', 'chargerType', 'connectors']);

    return InkWell(
      borderRadius: BorderRadius.circular(15),
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => StationDetailsScreen(
            stationId: doc.id,
            stationName: name.isEmpty ? 'Charging Station' : name,
            address: address.isEmpty ? 'Location not available' : address,
            chargerTypes: chargers.isEmpty ? 'Not specified' : chargers,
          ),
        ),
      ),
      child: Container(
        margin: const EdgeInsets.only(bottom: 14),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: surfaceBorder),
          boxShadow: [
            BoxShadow(
              color: darkGreen.withOpacity(.035),
              blurRadius: 18,
              offset: const Offset(0, 7),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 55,
              height: 55,
              decoration: BoxDecoration(
                color: const Color(0xFFE6F6EC),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(Icons.ev_station,
                  color: primaryGreen, size: 30),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(name.isEmpty ? 'Charging Station' : name,
                      style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: darkGreen)),
                  const SizedBox(height: 5),
                  Text(address.isEmpty ? 'Location not available' : address,
                      style: const TextStyle(
                          color: Colors.black54, fontSize: 13)),
                  if (chargers.isNotEmpty) ...[
                    const SizedBox(height: 5),
                    Text('Charger: $chargers',
                        style: const TextStyle(
                            color: primaryGreen, fontSize: 12)),
                  ],
                ],
              ),
            ),
            const Icon(Icons.arrow_forward_ios, size: 15),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    return Scaffold(
      appBar: AppBar(
        title: const Text('EV Charging',
            style: TextStyle(fontWeight: FontWeight.bold)),
        actions: [
          IconButton(
            tooltip: 'Logout',
            icon: const Icon(Icons.logout),
            onPressed: () async {
              await FirebaseAuth.instance.signOut();
              if (!mounted) return;
              Navigator.pushAndRemoveUntil(
                context,
                MaterialPageRoute(builder: (_) => const WelcomeScreen()),
                (route) => false,
              );
            },
          ),
        ],
      ),
      body: LayoutBuilder(
        builder: (context, constraints) {
          final wide = constraints.maxWidth >= 900;
          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1180),
              child: SingleChildScrollView(
                padding: EdgeInsets.symmetric(
                  horizontal: wide ? 32 : 18,
                  vertical: 24,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: double.infinity,
                      padding: EdgeInsets.all(wide ? 34 : 24),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [darkGreen, primaryGreen],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(24),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Hello, ${user?.displayName ?? 'EV User'} 👋',
                                  style: TextStyle(
                                    color: Colors.white.withOpacity(.85),
                                    fontSize: 15,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                const SizedBox(height: 12),
                                Text(
                                  'Power your journey.\nFind a charger nearby.',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: wide ? 30 : 25,
                                    height: 1.18,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                const SizedBox(height: 10),
                                Text(
                                  'Discover charging stations and reserve your slot with ease.',
                                  style: TextStyle(
                                    color: Colors.white.withOpacity(.82),
                                    height: 1.45,
                                    fontSize: 13,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (wide) ...[
                            const SizedBox(width: 20),
                            Container(
                              width: 116,
                              height: 116,
                              decoration: BoxDecoration(
                                color: Colors.white.withOpacity(.13),
                                borderRadius: BorderRadius.circular(24),
                              ),
                              child: const Icon(
                                Icons.electric_car,
                                color: Colors.white,
                                size: 72,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 26),
                    const Text(
                      'Find your charging station',
                      style: TextStyle(
                        fontSize: 21,
                        fontWeight: FontWeight.w800,
                        color: darkGreen,
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Search by station name, location or charger type.',
                      style: TextStyle(color: Colors.black54),
                    ),
                    const SizedBox(height: 15),
                    TextField(
                      controller: searchController,
                      onChanged: (value) => setState(
                        () => searchText = value.trim().toLowerCase(),
                      ),
                      decoration: inputDecoration(
                        'Search charging stations',
                        Icons.search,
                      ).copyWith(
                        suffixIcon: const Icon(Icons.tune, color: primaryGreen),
                      ),
                    ),
                    const SizedBox(height: 25),
                    Row(
                      children: [
                        const Expanded(
                          child: Text(
                            'Quick actions',
                            style: TextStyle(
                              fontSize: 19,
                              fontWeight: FontWeight.w800,
                              color: darkGreen,
                            ),
                          ),
                        ),
                        Text(
                          'Manage your EV journey',
                          style: TextStyle(
                            color: Colors.grey.shade600,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 13),
                    Wrap(
                      spacing: 12,
                      runSpacing: 12,
                      children: [
                        _HomeActionTile(
                          icon: Icons.ev_station_rounded,
                          title: 'Find stations',
                          subtitle: 'Explore chargers',
                          onTap: () => FocusScope.of(context).unfocus(),
                        ),
                        _HomeActionTile(
                          icon: Icons.calendar_month_rounded,
                          title: 'My bookings',
                          subtitle: 'View reservations',
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const MyBookingsScreen(),
                            ),
                          ),
                        ),
                        _HomeActionTile(
                          icon: Icons.qr_code_scanner_rounded,
                          title: 'Scan QR',
                          subtitle: 'Coming soon',
                          onTap: () => showMessage(
                            context,
                            'QR scanning will be available in a future update.',
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 30),
                    Row(
                      children: [
                        const Expanded(
                          child: Text(
                            'Available charging stations',
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w800,
                              color: darkGreen,
                            ),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 11, vertical: 7,
                          ),
                          decoration: BoxDecoration(
                            color: softGreen,
                            borderRadius: BorderRadius.circular(30),
                          ),
                          child: const Text(
                            'LIVE LIST',
                            style: TextStyle(
                              color: darkGreen,
                              fontWeight: FontWeight.w800,
                              fontSize: 10,
                              letterSpacing: .7,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                      stream: FirebaseFirestore.instance
                          .collection('stations')
                          .snapshots(),
                      builder: (context, snapshot) {
                        if (snapshot.connectionState == ConnectionState.waiting) {
                          return const Center(
                            child: Padding(
                              padding: EdgeInsets.all(30),
                              child: CircularProgressIndicator(),
                            ),
                          );
                        }
                        if (snapshot.hasError) {
                          return const Text(
                            'Unable to load stations. Check Firestore rules.',
                            style: TextStyle(color: Colors.red),
                          );
                        }
                        final docs = snapshot.data?.docs ?? [];
                        final filtered = docs.where((doc) {
                          final searchable = doc.data().values
                              .map((v) => v.toString().toLowerCase())
                              .join(' ');
                          return searchable.contains(searchText);
                        }).toList();
                        if (filtered.isEmpty) {
                          return Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(28),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(18),
                              border: Border.all(color: surfaceBorder),
                            ),
                            child: const Column(
                              children: [
                                Icon(Icons.ev_station, size: 42, color: primaryGreen),
                                SizedBox(height: 10),
                                Text(
                                  'No charging stations found',
                                  style: TextStyle(fontWeight: FontWeight.w700),
                                ),
                                SizedBox(height: 4),
                                Text(
                                  'Try another station name or location.',
                                  style: TextStyle(color: Colors.black54),
                                ),
                              ],
                            ),
                          );
                        }
                        return wide
                            ? GridView.builder(
                                shrinkWrap: true,
                                physics: const NeverScrollableScrollPhysics(),
                                gridDelegate:
                                    const SliverGridDelegateWithMaxCrossAxisExtent(
                                  maxCrossAxisExtent: 440,
                                  mainAxisExtent: 142,
                                  crossAxisSpacing: 14,
                                  mainAxisSpacing: 14,
                                ),
                                itemCount: filtered.length,
                                itemBuilder: (context, index) =>
                                    stationCard(filtered[index]),
                              )
                            : Column(
                                children: filtered.map(stationCard).toList(),
                              );
                      },
                    ),
                    const SizedBox(height: 30),
                    Center(
                      child: Text(
                        'EV Charge Finder  •  Find. Book. Charge.',
                        style: TextStyle(
                          color: Colors.grey.shade500,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _HomeActionTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _HomeActionTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 205,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(17),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(17),
            border: Border.all(color: surfaceBorder),
          ),
          child: Row(
            children: [
              Container(
                width: 43,
                height: 43,
                decoration: BoxDecoration(
                  color: softGreen,
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Icon(icon, color: primaryGreen),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        color: darkGreen,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        color: Colors.black54,
                        fontSize: 11,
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

// STATION OWNER REGISTRATION

class OwnerRegisterScreen extends StatefulWidget {
  const OwnerRegisterScreen({super.key});

  @override
  State<OwnerRegisterScreen> createState() =>
      _OwnerRegisterScreenState();
}

class _OwnerRegisterScreenState
    extends State<OwnerRegisterScreen> {
  final nameController = TextEditingController();
  final emailController = TextEditingController();
  final phoneController = TextEditingController();
  final passwordController = TextEditingController();

  bool isLoading = false;
  bool hidePassword = true;

  Future<void> registerOwner() async {
    final name = nameController.text.trim();
    final email = emailController.text.trim();
    final phone = phoneController.text.trim();
    final password = passwordController.text.trim();

    if (name.isEmpty ||
        email.isEmpty ||
        phone.isEmpty ||
        password.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please fill all fields'),
        ),
      );
      return;
    }

    setState(() => isLoading = true);

    try {
      final owner = await FirebaseAuth.instance
          .createUserWithEmailAndPassword(
        email: email,
        password: password,
      );

      await FirebaseFirestore.instance
          .collection('users')
          .doc(owner.user!.uid)
          .set({
        'uid': owner.user!.uid,
        'name': name,
        'email': email,
        'phone': phone,
        'role': 'stationOwner',
        'status': 'pending',
        'createdAt': FieldValue.serverTimestamp(),
      });

      if (!mounted) return;

      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => const OwnerPendingScreen(),
        ),
      );
    } on FirebaseAuthException catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message ?? 'Registration failed')),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e')),
      );
    } finally {
      if (mounted) {
        setState(() => isLoading = false);
      }
    }
  }

  @override
  void dispose() {
    nameController.dispose();
    emailController.dispose();
    phoneController.dispose();
    passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Station Owner Registration'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            const Icon(
              Icons.ev_station,
              size: 70,
              color: Colors.green,
            ),
            const SizedBox(height: 20),
            TextField(
              controller: nameController,
              decoration: const InputDecoration(
                labelText: 'Owner Name',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 15),
            TextField(
              controller: emailController,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(
                labelText: 'Email',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 15),
            TextField(
              controller: phoneController,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(
                labelText: 'Phone Number',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 15),
            TextField(
              controller: passwordController,
              obscureText: hidePassword,
              decoration: InputDecoration(
                labelText: 'Password',
                border: const OutlineInputBorder(),
                suffixIcon: IconButton(
                  icon: Icon(
                    hidePassword
                        ? Icons.visibility
                        : Icons.visibility_off,
                  ),
                  onPressed: () {
                    setState(() {
                      hidePassword = !hidePassword;
                    });
                  },
                ),
              ),
            ),
            const SizedBox(height: 25),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: isLoading ? null : registerOwner,
                child: isLoading
                    ? const CircularProgressIndicator()
                    : const Text('Register as Station Owner'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// OWNER PENDING APPROVAL SCREEN

class OwnerPendingScreen extends StatelessWidget {
  const OwnerPendingScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Owner Registration'),
      ),
      body: const Center(
        child: Padding(
          padding: EdgeInsets.all(25),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.hourglass_top,
                size: 75,
                color: Colors.orange,
              ),
              SizedBox(height: 20),
              Text(
                'Registration Submitted!',
                style: TextStyle(
                  fontSize: 23,
                  fontWeight: FontWeight.bold,
                ),
              ),
              SizedBox(height: 12),
              Text(
                'Your station owner account is waiting '
                'for admin approval.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 16),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// STATION DETAILS

class StationDetailsScreen extends StatelessWidget {
  final String stationId;
  final String stationName;
  final String address;
  final String chargerTypes;

  const StationDetailsScreen({
    super.key,
    required this.stationId,
    required this.stationName,
    required this.address,
    required this.chargerTypes,
  });

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Station Details')),
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(22),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Center(
                child:
                    Icon(Icons.ev_station, size: 90, color: primaryGreen),
              ),
              const SizedBox(height: 25),
              Text(stationName,
                  style: const TextStyle(
                      fontSize: 23,
                      fontWeight: FontWeight.bold,
                      color: darkGreen)),
              const SizedBox(height: 20),
              const Text('Station Location',
                  style: TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              Text(address, style: const TextStyle(color: Colors.black54)),
              const SizedBox(height: 22),
              const Text('Charger Types',
                  style: TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              Text(chargerTypes,
                  style: const TextStyle(color: Colors.black54)),
              const SizedBox(height: 30),
              primaryButton('Book Now', () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => BookingScreen(
                      stationId: stationId,
                      stationName: stationName,
                    ),
                  ),
                );
              }),
            ],
          ),
        ),
      );
}

// BOOKING SCREEN: DATE AND TIME SLOT

class BookingScreen extends StatefulWidget {
  final String stationId;
  final String stationName;
  const BookingScreen({
    super.key,
    required this.stationId,
    required this.stationName,
  });

  @override
  State<BookingScreen> createState() => _BookingScreenState();
}

class _BookingScreenState extends State<BookingScreen> {
  DateTime selectedDate = DateTime.now();
  String selectedTime = '10:00 AM';
  bool isSaving = false;
  final timeSlots = const [
    '08:00 AM', '09:00 AM', '10:00 AM', '11:00 AM',
    '12:00 PM', '01:00 PM', '02:00 PM', '03:00 PM',
    '04:00 PM', '05:00 PM', '06:00 PM',
  ];

  Future<void> chooseDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: selectedDate,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 30)),
    );
    if (picked != null) setState(() => selectedDate = picked);
  }

  Future<void> confirmBooking() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      showMessage(context, 'Please login before booking.');
      return;
    }
    setState(() => isSaving = true);
    final dateKey =
        '${selectedDate.year}-${selectedDate.month.toString().padLeft(2, '0')}-${selectedDate.day.toString().padLeft(2, '0')}';
    final lockId =
        '${widget.stationId}_${dateKey}_${selectedTime.replaceAll(' ', '').replaceAll(':', '')}';
    final lockRef =
        FirebaseFirestore.instance.collection('slotLocks').doc(lockId);
    final bookingRef =
        FirebaseFirestore.instance.collection('bookings').doc();

    try {
      await FirebaseFirestore.instance.runTransaction((transaction) async {
        final existing = await transaction.get(lockRef);
        if (existing.exists) {
          throw Exception('This time slot is already booked');
        }
        transaction.set(lockRef, {
          'stationId': widget.stationId,
          'stationName': widget.stationName,
          'date': dateKey,
          'time': selectedTime,
          'bookingId': bookingRef.id,
          'userId': user.uid,
          'createdAt': FieldValue.serverTimestamp(),
        });
        transaction.set(bookingRef, {
          'stationId': widget.stationId,
          'stationName': widget.stationName,
          'date': dateKey,
          'time': selectedTime,
          'userId': user.uid,
          'status': 'pending',
          'createdAt': FieldValue.serverTimestamp(),
        });
      });
      if (!mounted) return;
      showMessage(context, 'Booking request created successfully!');
      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      showMessage(
        context,
        e.toString().contains('already booked')
            ? 'This time slot is already booked. Choose another slot.'
            : 'Booking failed. Firestore booking rules need to be configured.',
      );
    } finally {
      if (mounted) setState(() => isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final dateText =
        '${selectedDate.day}/${selectedDate.month}/${selectedDate.year}';
    return Scaffold(
      appBar: AppBar(title: const Text('Book a Charging Slot')),
      body: Padding(
        padding: const EdgeInsets.all(22),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(widget.stationName,
                style: const TextStyle(
                    fontSize: 21,
                    fontWeight: FontWeight.bold,
                    color: darkGreen)),
            const SizedBox(height: 25),
            const Text('Select Date',
                style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: chooseDate,
                icon: const Icon(Icons.calendar_month),
                label: Text(dateText),
              ),
            ),
            const SizedBox(height: 22),
            const Text('Select Time Slot',
                style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            DropdownButtonFormField<String>(
              value: selectedTime,
              decoration: inputDecoration('Choose a time', Icons.access_time),
              items: timeSlots
                  .map((slot) =>
                      DropdownMenuItem(value: slot, child: Text(slot)))
                  .toList(),
              onChanged: (value) {
                if (value != null) setState(() => selectedTime = value);
              },
            ),
            const Spacer(),
            primaryButton(
              isSaving ? 'Please wait...' : 'Confirm Booking',
              isSaving ? null : confirmBooking,
            ),
          ],
        ),
      ),
    );
  }
}


// MY BOOKINGS

class MyBookingsScreen extends StatelessWidget {
  const MyBookingsScreen({super.key});

  Future<void> cancelBooking(
    BuildContext context,
    String bookingId,
    Map<String, dynamic> data,
  ) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Cancel Booking?'),
        content: const Text(
          'Are you sure you want to cancel this charging slot?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('No'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Yes, Cancel'),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    final bookingRef = FirebaseFirestore.instance
        .collection('bookings')
        .doc(bookingId);

    final stationId = data['stationId']?.toString() ?? '';
    final date = data['date']?.toString() ?? '';
    final time = data['time']?.toString() ?? '';

    final lockId =
        '${stationId}_${date}_${time.replaceAll(' ', '').replaceAll(':', '')}';

    final lockRef = FirebaseFirestore.instance
        .collection('slotLocks')
        .doc(lockId);

    try {
      await FirebaseFirestore.instance.runTransaction((transaction) async {
        final bookingSnapshot = await transaction.get(bookingRef);
        final lockSnapshot = await transaction.get(lockRef);

        if (!bookingSnapshot.exists) {
          throw Exception('Booking not found');
        }

        final bookingData = bookingSnapshot.data()!;

        if (bookingData['userId'] != user.uid) {
          throw Exception('You cannot cancel this booking');
        }

        if (bookingData['status'] != 'pending') {
          throw Exception('This booking cannot be cancelled');
        }

        transaction.update(bookingRef, {
          'status': 'cancelled',
          'cancelledAt': FieldValue.serverTimestamp(),
        });

        if (lockSnapshot.exists &&
            lockSnapshot.data()?['bookingId'] == bookingId) {
          transaction.delete(lockRef);
        }
      });

      if (context.mounted) {
        showMessage(context, 'Booking cancelled successfully!');
      }
    } catch (e) {
      if (context.mounted) {
        showMessage(
          context,
          'Cancellation failed. Please check Firestore permissions.',
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    return Scaffold(
      appBar: AppBar(title: const Text('My Bookings')),
      body: user == null
          ? const Center(child: Text('Please login to view bookings.'))
          : StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: FirebaseFirestore.instance
                  .collection('bookings')
                  .where('userId', isEqualTo: user.uid)
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(
                    child: CircularProgressIndicator(),
                  );
                }

                if (snapshot.hasError) {
                  return const Center(
                    child: Text('Unable to load bookings.'),
                  );
                }

                final docs = snapshot.data?.docs ?? [];

                if (docs.isEmpty) {
                  return const Center(
                    child: Text('You have no bookings yet.'),
                  );
                }

                return ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: docs.length,
                  itemBuilder: (context, index) {
                    final doc = docs[index];
                    final data = doc.data();
                    final status =
                        (data['status'] ?? 'pending').toString();
                    final isPending = status.toLowerCase() == 'pending';

                    return Card(
                      color: Colors.white,
                      margin: const EdgeInsets.only(bottom: 14),
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            ListTile(
                              contentPadding: EdgeInsets.zero,
                              leading: const Icon(
                                Icons.ev_station,
                                color: primaryGreen,
                                size: 30,
                              ),
                              title: Text(
                                data['stationName']?.toString() ??
                                    'Charging Station',
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              subtitle: Padding(
                                padding: const EdgeInsets.only(top: 6),
                                child: Text(
                                  '${data['date'] ?? ''} at ${data['time'] ?? ''}',
                                ),
                              ),
                            ),
                            Row(
                              children: [
                                const Text(
                                  'Status: ',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                Chip(
                                  label: Text(status.toUpperCase()),
                                  backgroundColor: isPending
                                      ? Colors.orange.shade100
                                      : status.toLowerCase() == 'cancelled'
                                          ? Colors.red.shade100
                                          : Colors.green.shade100,
                                ),
                              ],
                            ),
                            if (isPending)
                              SizedBox(
                                width: double.infinity,
                                child: OutlinedButton.icon(
                                  onPressed: () => cancelBooking(
                                    context,
                                    doc.id,
                                    data,
                                  ),
                                  icon: const Icon(
                                    Icons.cancel_outlined,
                                    color: Colors.red,
                                  ),
                                  label: const Text(
                                    'Cancel Booking',
                                    style: TextStyle(color: Colors.red),
                                  ),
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
    );
  }
}


// REUSABLE UI COMPONENTS

InputDecoration inputDecoration(String hint, IconData icon) => InputDecoration(
      hintText: hint,
      prefixIcon: Icon(icon, color: primaryGreen),
      filled: true,
      fillColor: Colors.white,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(13),
        borderSide: const BorderSide(color: Color(0xFFE0E7E2)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(13),
        borderSide: const BorderSide(color: Color(0xFFE0E7E2)),
      ),
    );

Widget primaryButton(String title, VoidCallback? onPressed) => SizedBox(
      width: double.infinity,
      height: 55,
      child: ElevatedButton(
        style: ElevatedButton.styleFrom(
          backgroundColor: primaryGreen,
          foregroundColor: Colors.white,
          disabledBackgroundColor: Colors.grey,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(13)),
        ),
        onPressed: onPressed,
        child: Text(title,
            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
      ),
    );

void showMessage(BuildContext context, String message) {
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(content: Text(message)),
  );
}

String authErrorMessage(String code) {
  switch (code) {
    case 'email-already-in-use':
      return 'This email is already registered. Please login.';
    case 'invalid-email':
      return 'Please enter a valid email address.';
    case 'weak-password':
      return 'Please choose a stronger password.';
    case 'user-not-found':
    case 'wrong-password':
    case 'invalid-credential':
      return 'Invalid email or password.';
    case 'user-disabled':
      return 'This account has been disabled.';
    case 'too-many-requests':
      return 'Too many attempts. Please try again later.';
    case 'network-request-failed':
      return 'Please check your internet connection.';
    default:
      return 'Authentication failed. Please try again.';
  }
}
