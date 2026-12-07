import 'package:flutter/material.dart';
import 'package:garbage_collection_app/data/local_auth.dart';
import 'package:garbage_collection_app/providers/local_profile_provider.dart';
import 'package:garbage_collection_app/screens/admin/admin_dashboard_screen.dart';
import 'package:garbage_collection_app/screens/collector/collector_dashboard_screen.dart';
import 'package:garbage_collection_app/screens/auth_screens/login_screen.dart';
import 'package:garbage_collection_app/screens/auth_screens/password_recovery_screen.dart';
import 'package:garbage_collection_app/widgets/bottom_navigation_bar_widget.dart';
import 'package:garbage_collection_app/services/account_service.dart';
import 'package:provider/provider.dart';

class AuthWrapper extends StatefulWidget {
  const AuthWrapper({super.key});

  @override
  State<AuthWrapper> createState() => _AuthWrapperState();
}

class _AuthWrapperState extends State<AuthWrapper> {
  final _authStream = LocalAuth.instance.authStateChanges();

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<LocalUser?>(
      stream: _authStream,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return Scaffold(
            body: Center(
              child: Image.asset('assets/images/delete.gif', fit: BoxFit.cover),
            ),
          );
        }

        if (snapshot.hasError) {
          return const Scaffold(
            body: Center(child: Text('Something went wrong.')),
          );
        }

        if (snapshot.hasData) {
          if (LocalAuth.instance.isPasswordRecovery) {
            return const PasswordRecoveryScreen();
          }
          final user = snapshot.data!;
          return ChangeNotifierProvider(
            key: ValueKey(user.uid),
            create: (_) => LocalProfileProvider(profileId: user.uid),
            child: const _ProfileLoader(),
          );
        }

        return LoginScreen();
      },
    );
  }
}

class _ProfileLoader extends StatefulWidget {
  const _ProfileLoader();

  @override
  State<_ProfileLoader> createState() => _ProfileLoaderState();
}

class _ProfileLoaderState extends State<_ProfileLoader> {
  late Future<void> _loading;
  late Stream<String> _roleStream;

  @override
  void initState() {
    super.initState();
    _loading = context.read<LocalProfileProvider>().load();
    _roleStream = AccountService().watchUserRole();
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<void>(
      future: _loading,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Scaffold(
            body: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('Unable to load your profile on this device.'),
                  TextButton(
                    onPressed: () => setState(() {
                      _loading = context.read<LocalProfileProvider>().load();
                    }),
                    child: const Text('Retry'),
                  ),
                ],
              ),
            ),
          );
        }
        if (snapshot.connectionState != ConnectionState.done) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        return StreamBuilder<String>(
          stream: _roleStream,
          builder: (context, roleSnapshot) {
            if (roleSnapshot.hasError) {
              return Scaffold(
                body: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text('Unable to load your account role.'),
                      TextButton(
                        onPressed: () => setState(() {
                          _roleStream = AccountService().watchUserRole();
                        }),
                        child: const Text('Retry'),
                      ),
                    ],
                  ),
                ),
              );
            }
            if (roleSnapshot.connectionState == ConnectionState.waiting) {
              return const Scaffold(
                body: Center(child: CircularProgressIndicator()),
              );
            }

            switch (roleSnapshot.data) {
              case 'admin':
                return const AdminDashboardScreen();
              case 'collector':
                return const CollectorDashboardScreen();
              default:
                return const BottomNavigationBarWidget();
            }
          },
        );
      },
    );
  }
}
