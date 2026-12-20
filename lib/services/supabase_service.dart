import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class SupabaseService {
  SupabaseService._();
  static final SupabaseService instance = SupabaseService._();

  bool _initialized = false;

  bool get isInitialized => _initialized;

  String get supabaseUrl {
    var raw = (dotenv.maybeGet('SUPABASE_URL') ?? '').trim();
    while (raw.endsWith('/')) {
      raw = raw.substring(0, raw.length - 1);
    }
    if (raw.endsWith('/rest/v1')) {
      raw = raw.substring(0, raw.length - '/rest/v1'.length);
    }
    return raw;
  }

  String get supabaseAnonKey =>
      (dotenv.maybeGet('SUPABASE_ANON_KEY') ?? '').trim();

  bool get isConfigured {
    final url = supabaseUrl;
    final key = supabaseAnonKey;
    if (url.isEmpty || key.isEmpty) return false;
    if (!url.startsWith('http://') && !url.startsWith('https://')) {
      return false;
    }
    if (url.contains('YOUR_PROJECT_ID') || key.contains('YOUR_SUPABASE')) {
      return false;
    }
    return true;
  }

  Future<void> init() async {
    if (_initialized || !isConfigured) return;
    try {
      await Supabase.initialize(
        url: supabaseUrl,
        publishableKey: supabaseAnonKey,
      );
      _initialized = true;
    } catch (_) {
      _initialized = false;
    }
  }

  SupabaseClient get client {
    if (!_initialized) {
      throw StateError(
        'Supabase belum diinisialisasi. Pastikan SUPABASE_URL dan SUPABASE_ANON_KEY sudah diisi di file .env.',
      );
    }
    return Supabase.instance.client;
  }

  /// Menghasilkan hash SHA-256 hex lowercase yang identik dengan
  /// `encode(sha256('...'::bytea), 'hex')` di PostgreSQL Supabase.
  static String hashPassword(String plainPassword) {
    final bytes = utf8.encode(plainPassword);
    return sha256.convert(bytes).toString();
  }
}
