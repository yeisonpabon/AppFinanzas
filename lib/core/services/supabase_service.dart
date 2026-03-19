import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class SupabaseService {
  static const String url = 'https://hdhsjwawjtumejqwyfap.supabase.co';
  static const String anonKey =
      'sb_publishable_umvii5IGlkZTaUZqEerxdA_tDIC8Jg8';

  static Future<void> initialize() async {
    await Supabase.initialize(url: url, anonKey: anonKey);
  }
}

final supabaseClientProvider = Provider<SupabaseClient>((ref) {
  return Supabase.instance.client;
});
