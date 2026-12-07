import 'package:flutter/material.dart';
import 'package:garbage_collection_app/auth/auth_wrapper.dart';
import 'package:garbage_collection_app/constants/app_colors.dart';
import 'package:garbage_collection_app/providers/app_settings_provider.dart';
import 'package:garbage_collection_app/providers/location_provider.dart';
import 'package:provider/provider.dart';
import 'package:sizer/sizer.dart';
import 'package:garbage_collection_app/data/local_auth.dart';
import 'package:garbage_collection_app/data/supabase_config.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SupabaseConfig.initialize();
  await LocalAuth.instance.init();

  // Initialise SharedPreferences once and pass it to the providers.
  final prefs = await SharedPreferences.getInstance();

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => LocationProvider(prefs)),
        ChangeNotifierProvider(create: (_) => AppSettingsProvider(prefs)),
      ],
      child: const GarbageCollectionApp(),
    ),
  );
}

class GarbageCollectionApp extends StatelessWidget {
  const GarbageCollectionApp({super.key});

  @override
  Widget build(BuildContext context) {
    return Sizer(
      builder: (context, orientation, deviceType) {
        return Consumer<AppSettingsProvider>(
          builder: (context, settings, _) => MaterialApp(
            debugShowCheckedModeBanner: false,
            title: 'Recycling App',
            theme: ThemeData(
              colorScheme: ColorScheme.fromSeed(
                seedColor: AppColors.primaryGreen,
              ),
              scaffoldBackgroundColor: const Color(0xFFF7F9F8),
              appBarTheme: const AppBarTheme(
                backgroundColor: Color(0xFFF7F9F8),
                foregroundColor: AppColors.charcoal,
              ),
              useMaterial3: true,
            ),
            darkTheme: ThemeData(
              colorScheme: ColorScheme.fromSeed(
                seedColor: AppColors.primaryGreen,
                brightness: Brightness.dark,
              ),
              scaffoldBackgroundColor: const Color(0xFF121815),
              appBarTheme: const AppBarTheme(
                backgroundColor: Color(0xFF121815),
                foregroundColor: Colors.white,
              ),
              useMaterial3: true,
            ),
            themeMode: settings.themeMode,
            home: const AuthWrapper(),
          ),
        );
      },
    );
  }
}
