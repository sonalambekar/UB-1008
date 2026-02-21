import 'package:flutter/material.dart';
import 'package:krishikarya/screens/admin/admin_dashboard.dart';
import 'package:krishikarya/screens/agent/agent_dashboard.dart';
import 'package:krishikarya/screens/owner/owner_dashboard.dart';
import 'package:krishikarya/theme/app_theme.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import 'screens/splash_screen.dart';
import 'screens/auth/login_screen.dart';
import 'services/api_service.dart';
import 'models/user.dart';

void main() {
  runApp(const KrishiKaryaApp());
}

class KrishiKaryaApp extends StatelessWidget {
  const KrishiKaryaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'KrishiKarya',
      theme: AppTheme.theme,
      home: const SplashScreen(),
      debugShowCheckedModeBanner: false,
    );
  }
}


class AuthWrapper extends StatefulWidget {
  const AuthWrapper({super.key});

  @override
  State<AuthWrapper> createState() => _AuthWrapperState();
}

class _AuthWrapperState extends State<AuthWrapper> {
  User? _currentUser;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _checkAuthStatus();
  }

  Future<void> _checkAuthStatus() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final userToken = prefs.getString('user_token');
      final userDataString = prefs.getString('user_data');
      
      if (userToken != null && userDataString != null) {
        setState(() {
          _currentUser = User.fromJson(json.decode(userDataString!));
        });
      }
    } catch (e) {
      print('Error checking auth status: $e');
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        body: Center(
          child: CircularProgressIndicator(),
        ),
      );
    }

    if (_currentUser == null) {
      return const LoginScreen();
    }

    // Role-based routing
    switch (_currentUser!.role) {
      case 'owner':
        return OwnerDashboard(user: _currentUser!);
      case 'agent':
        return AgentDashboard(user: _currentUser!);
      case 'admin':
        return AdminDashboard(user: _currentUser!);
      default:
        return const LoginScreen();
    }
  }
}
