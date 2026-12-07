import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:garbage_collection_app/data/local_db.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class SupabaseConfig {
  static Future<void> initialize() async {
    await dotenv.load(fileName: '.env', isOptional: true);

    const defineUrl = String.fromEnvironment('SUPABASE_URL');
    const definePublishableKey = String.fromEnvironment(
      'SUPABASE_PUBLISHABLE_KEY',
      defaultValue: String.fromEnvironment('SUPABASE_ANON_KEY'),
    );
    final url = _configuredValue('SUPABASE_URL', defineUrl);
    final publishableKey = _configuredValue(
      'SUPABASE_PUBLISHABLE_KEY',
      definePublishableKey,
    );

    if (url.isEmpty || publishableKey.isEmpty) {
      throw StateError(
        'Add SUPABASE_URL and SUPABASE_PUBLISHABLE_KEY to .env or pass them '
        'as build-time defines.',
      );
    }

    await Supabase.initialize(url: url, publishableKey: publishableKey);
    LocalDatabase.instance.configureRemoteBackend(Supabase.instance.client);
  }

  static String _configuredValue(String name, String fallback) {
    final value = dotenv.env[name]?.trim();
    return value == null || value.isEmpty ? fallback : value;
  }
}
