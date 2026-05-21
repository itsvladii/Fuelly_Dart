// lib/core/supabase_config.dart
import 'package:supabase_flutter/supabase_flutter.dart';

class SupabaseConfig {
  static const String _url = 'https://ivimwqhiviuawwbctejd.supabase.co';
  static const String _anonKey =
      'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6Iml2aW13cWhpdml1YXd3YmN0ZWpkIiwicm9sZSI6ImFub24iLCJpYXQiOjE3NzQzNDUzNTUsImV4cCI6MjA4OTkyMTM1NX0.9gI0sZB0qIG6bLywe7bTwci4KUKZ_z7CFcE7BQCKhk0';

  static Future<void> initialize() async {
    await Supabase.initialize(url: _url, anonKey: _anonKey);
  }
}
