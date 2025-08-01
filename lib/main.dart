import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:intl/intl.dart';
import 'package:learnflow/fetcher.dart';
import 'package:learnflow/resources.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;

final String server_url = "http://localhost:8080";

class AuthResponse {
  FullUserInfo? userInfo;
  String? message;
  AuthResponse(this.userInfo, this.message);
}

class AuthService {
  static Future<AuthResponse> login(String email, String password) async {
    try {
      final response = await http.post(
        Uri.parse("$server_url/user/auth"),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
        body: jsonEncode({'email': email, 'password': password}),
      );

      return _handleAuthResponse(response);
    } catch (e) {
      return AuthResponse(null, 'Request failed: $e');
    }
  }

  static Future<AuthResponse> signup(
    String name,
    String email,
    String password,
  ) async {
    try {
      final response = await http.post(
        Uri.parse("$server_url/user"),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'name': name, 'email': email, 'password': password}),
      );

      return _handleAuthResponse(response);
    } catch (e) {
      return AuthResponse(null, 'Request failed: $e');
    }
  }

  static AuthResponse _handleAuthResponse(http.Response response) {
    var data = jsonDecode(response.body);
    switch (response.statusCode) {
      case HttpStatus.created:
      case HttpStatus.ok:
        var user = FullUserInfo(
          data['id'],
          data['name'],
          List<String>.from(data['emails']),
          List<Session>.from(data['sessions']),
        );
        return AuthResponse(user, "Success");
      case HttpStatus.badRequest:
        return AuthResponse(null, "Unauthorized: Invalid credentials");
      default:
        return AuthResponse(null, "Error: ${data['message']}");
    }
  }
}

// ====================== Main App ======================
Future<File> getJwtFile() async {
  final dir = await getApplicationDocumentsDirectory();
  return File(p.join(dir.path, 'jwt.token'));
}

Future<bool> jwtExists() async => await (await getJwtFile()).exists();

Future<void> saveToken(String token) async {
  final file = await getJwtFile();
  await file.writeAsString(token);
}

Future<void> deleteToken() async {
  final file = await getJwtFile();
  if (await file.exists()) await file.delete();
}

Future<String?> getToken() async {
  final file = await getJwtFile();
  if (await file.exists()) return file.readAsString();
  return null;
}

void main() => runApp(const LearnFlowApp());

// Main App
class LearnFlowApp extends StatelessWidget {
  const LearnFlowApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'LearnFlow',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.blue),
        useMaterial3: true,
      ),
      initialRoute: '/',
      routes: {
        '/': (_) => const AuthWrapper(),
        '/main': (_) => const MainPage(),
        '/sessions': (_) => const SessionsPage(),
        '/formations': (_) => const FormationsPage(),
        '/profile': (_) => const ProfilePage(),
        '/admin': (_) => const AdminPage(),
      },
    );
  }
}

// Auth Wrapper
class AuthWrapper extends StatelessWidget {
  const AuthWrapper({super.key});

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<bool>(
      future: jwtExists(),
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        return snapshot.data == true ? const MainPage() : const LoginPage();
      },
    );
  }
}

// Login/Signup Page
class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _nameController = TextEditingController();
  bool _isLoginMode = true;
  bool _isLoading = false;
  String? _errorMessage;

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final AuthResponse response;
      if (_isLoginMode) {
        response = await AuthService.login(
          _emailController.text,
          _passwordController.text,
        );
      } else {
        response = await AuthService.signup(
          _nameController.text,
          _emailController.text,
          _passwordController.text,
        );
      }

      if (response.userInfo != null) {
        // ✅ Save a token before navigating
        await saveToken("dummy-token"); // replace with real token if available

        // ✅ Ensure this navigation works as expected
        if (context.mounted) {
          Navigator.pushReplacementNamed(context, '/main');
        }
      } else {
        setState(() => _errorMessage = response.message);
      }
    } catch (e) {
      setState(() => _errorMessage = 'Unexpected error: $e');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(_isLoginMode ? 'Login' : 'Sign Up')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              if (!_isLoginMode)
                TextFormField(
                  controller: _nameController,
                  decoration: const InputDecoration(labelText: 'Full Name'),
                  validator: (v) => v!.isEmpty ? 'Required' : null,
                ),
              const SizedBox(height: 15),
              TextFormField(
                controller: _emailController,
                decoration: const InputDecoration(labelText: 'Email'),
                keyboardType: TextInputType.emailAddress,
                validator: (v) => v!.contains('@') ? null : 'Invalid email',
              ),
              const SizedBox(height: 15),
              TextFormField(
                controller: _passwordController,
                decoration: const InputDecoration(labelText: 'Password'),
                obscureText: true,
                validator: (v) => v!.length >= 6 ? null : 'Min 6 characters',
              ),
              const SizedBox(height: 20),

              if (_errorMessage != null)
                Text(_errorMessage!, style: const TextStyle(color: Colors.red)),

              const SizedBox(height: 20),

              if (_isLoading)
                const CircularProgressIndicator()
              else
                ElevatedButton(
                  onPressed: _submit,
                  child: Text(_isLoginMode ? 'Login' : 'Create Account'),
                ),

              TextButton(
                onPressed: () => setState(() => _isLoginMode = !_isLoginMode),
                child: Text(
                  _isLoginMode
                      ? 'Create new account'
                      : 'Already have an account?',
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// Main Page
class MainPage extends StatefulWidget {
  const MainPage({super.key});

  @override
  State<MainPage> createState() => _MainPageState();
}

class _MainPageState extends State<MainPage> {
  late Future<List<Session>> _sessionsFuture;
  final SessionFetcher _sessionFetcher = SessionFetcher();

  @override
  void initState() {
    super.initState();
    _loadSessions();
  }

  Future<void> _loadSessions() async {
    // final token = await getToken();
    // if (token == null) return;

    setState(() {
      _sessionsFuture = _sessionFetcher.fetchAllSessions();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('LearnFlow'),
        leading: Builder(
          builder: (ctx) => IconButton(
            icon: const Icon(Icons.menu),
            onPressed: () => Scaffold.of(ctx).openDrawer(),
          ),
        ),
      ),
      drawer: const AppDrawer(),
      body: _buildSessionGrid(),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showRegisterSessionDialog(context),
        child: const Icon(Icons.add),
      ),
    );
  }

  Widget _buildSessionGrid() {
    return FutureBuilder<List<Session>>(
      future: _sessionsFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        if (snapshot.hasError) {
          return Center(child: Text('Error: ${snapshot.error}'));
        }

        final sessions = snapshot.data ?? [];

        if (sessions.isEmpty) {
          return const Center(child: Text('No sessions available'));
        }

        return GridView.builder(
          padding: const EdgeInsets.all(10),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 3,
            crossAxisSpacing: 10,
            mainAxisSpacing: 10,
            childAspectRatio: 1.5,
          ),
          itemCount: sessions.length,
          itemBuilder: (_, index) => SessionCard(session: sessions[index]),
        );
      },
    );
  }

  Future<void> _showRegisterSessionDialog(BuildContext context) async {
    final formationIdController = TextEditingController();
    final responsibleIdController = TextEditingController();
    DateTimeRange selectedDateRange = DateTimeRange(
      start: DateTime.now(),
      end: DateTime.now().add(const Duration(days: 1)),
    );

    await showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Register New Session'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: formationIdController,
                decoration: const InputDecoration(labelText: 'Formation ID'),
                keyboardType: TextInputType.number,
              ),
              TextField(
                controller: responsibleIdController,
                decoration: const InputDecoration(labelText: 'Responsible ID'),
                keyboardType: TextInputType.number,
              ),
              const SizedBox(height: 20),
              ElevatedButton(
                onPressed: () async {
                  final dateRange = await showDateRangePicker(
                    context: context,
                    firstDate: DateTime.now(),
                    lastDate: DateTime(DateTime.now().year + 1),
                  );
                  if (dateRange != null) {
                    setState(() => selectedDateRange = dateRange);
                  }
                },
                child: const Text('Select Dates'),
              ),
              const SizedBox(height: 10),
              Text(
                '${DateFormat.yMd().format(selectedDateRange.start)} - ${DateFormat.yMd().format(selectedDateRange.end)}',
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: Navigator.of(context).pop,
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              // final token = await getToken();
              // if (token == null) return;

              try {
                // This would actually create a session in a real app
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Session created successfully')),
                );
                _loadSessions();
                Navigator.of(context).pop();
              } catch (e) {
                ScaffoldMessenger.of(
                  context,
                ).showSnackBar(SnackBar(content: Text('Error: $e')));
              }
            },
            child: const Text('Create'),
          ),
        ],
      ),
    );
  }
}

// UI Components
class SessionCard extends StatelessWidget {
  final Session session;

  const SessionCard({super.key, required this.session});

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 3,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Container(
              color: Colors.blue[100],
              alignment: Alignment.center,
              child: const Icon(Icons.calendar_today, size: 30),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Formation: ${session.formation}',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 5),
                Text('Start: ${DateFormat.yMd().format(session.start)}'),
                Text('End: ${DateFormat.yMd().format(session.end)}'),
                Text('Responsible: ${session.responsible.name}'),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class AppDrawer extends StatelessWidget {
  const AppDrawer({super.key});

  @override
  Widget build(BuildContext context) {
    return Drawer(
      child: ListView(
        padding: EdgeInsets.zero,
        children: [
          const DrawerHeader(
            decoration: BoxDecoration(color: Colors.blue),
            child: Text(
              'LearnFlow',
              style: TextStyle(color: Colors.white, fontSize: 24),
            ),
          ),
          _buildDrawerItem(
            Icons.home,
            'Home',
            () => _navigate(context, '/main'),
          ),
          _buildDrawerItem(
            Icons.school,
            'Sessions',
            () => _navigate(context, '/sessions'),
          ),
          _buildDrawerItem(
            Icons.library_books,
            'Formations',
            () => _navigate(context, '/formations'),
          ),
          _buildDrawerItem(
            Icons.person,
            'Profile',
            () => _navigate(context, '/profile'),
          ),
          _buildDrawerItem(
            Icons.admin_panel_settings,
            'Admin',
            () => _navigate(context, '/admin'),
          ),
          const Divider(),
          _buildDrawerItem(Icons.logout, 'Logout', () async {
            await deleteToken();
            _navigate(context, '/');
          }),
        ],
      ),
    );
  }

  ListTile _buildDrawerItem(IconData icon, String title, VoidCallback onTap) {
    return ListTile(leading: Icon(icon), title: Text(title), onTap: onTap);
  }

  void _navigate(BuildContext context, String route) {
    Navigator.pushReplacementNamed(context, route);
  }
}

// Placeholder Pages
class SessionsPage extends StatelessWidget {
  const SessionsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Sessions')),
      body: const Center(child: Text('Sessions Management')),
    );
  }
}

class FormationsPage extends StatelessWidget {
  const FormationsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Formations')),
      body: const Center(child: Text('Formations Management')),
    );
  }
}

class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Profile')),
      body: const Center(child: Text('User Profile')),
    );
  }
}

class AdminPage extends StatelessWidget {
  const AdminPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Admin Panel')),
      body: const Center(child: Text('Administration Tools')),
    );
  }
}
