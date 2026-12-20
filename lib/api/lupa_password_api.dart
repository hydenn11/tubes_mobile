import 'package:rekanpabrik/services/network_service.dart';
import 'package:rekanpabrik/services/supabase_service.dart';

class LupaPasswordapi {
  final String apiUrl = 'hybrid_supabase';

  Future<bool> requestResetPassword(String email) async {
    final cleanEmail = email.trim().toLowerCase();
    if (cleanEmail.isEmpty) return false;

    if (SupabaseService.instance.isInitialized) {
      if (!await NetworkService.instance.isOnline()) {
        return false;
      }
      try {
        final client = SupabaseService.instance.client;
        final pelamarMatch = await client
            .from('pelamar')
            .select('id_pelamar')
            .ilike('email', cleanEmail)
            .limit(1);
        if (pelamarMatch.isNotEmpty) return true;

        final hrdMatch = await client
            .from('akun_hrd')
            .select('id_akun_hrd')
            .ilike('email', cleanEmail)
            .limit(1);
        return hrdMatch.isNotEmpty;
      } catch (_) {
        return false;
      }
    }

    await Future.delayed(const Duration(milliseconds: 100));
    return true;
  }
}
