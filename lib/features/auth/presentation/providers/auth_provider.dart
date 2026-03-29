import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as sb;
import '../../../../core/services/supabase_service.dart';
import '../../../../core/providers/database_provider.dart';
import '../../../../core/database/app_database.dart';
import 'package:drift/drift.dart';
import '../../../../core/services/sync_service.dart';

// State defining the Auth status
class AuthState {
  final bool isLoading;
  final String? errorMessage;
  final sb.User? user;

  AuthState({this.isLoading = false, this.errorMessage, this.user});

  bool get isAuthenticated => user != null;

  AuthState copyWith({bool? isLoading, String? errorMessage, sb.User? user}) {
    return AuthState(
      isLoading: isLoading ?? this.isLoading,
      errorMessage: errorMessage ?? this.errorMessage,
      user: user ?? this.user,
    );
  }
}

class AuthNotifier extends Notifier<AuthState> {
  @override
  AuthState build() {
    final client = ref.watch(supabaseClientProvider);
    return AuthState(user: client.auth.currentUser);
  }

  Future<void> login(String email, String password) async {
    state = state.copyWith(isLoading: true, errorMessage: null);

    try {
      final client = ref.read(supabaseClientProvider);
      final response = await client.auth.signInWithPassword(
        email: email,
        password: password,
      );

      if (response.user != null) {
        await _ensureLocalUser(response.user!);
        // Sync all data on login (push local unsynced, then pull remote)
        await ref.read(syncServiceProvider).syncAll(response.user!.id);
      }

      state = state.copyWith(isLoading: false, user: response.user);
    } on sb.AuthException catch (e) {
      String msg = 'Error en el inicio de sesión.';
      if (e.message.contains('Invalid login credentials')) {
        msg = 'Correo o contraseña incorrectos. Verifica tus datos e intenta nuevamente.';
      } else {
        msg = e.message;
      }
      state = state.copyWith(isLoading: false, errorMessage: msg);
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Ocurrió un error inesperado al iniciar sesión.',
      );
    }
  }

  Future<void> register(String email, String password) async {
    state = state.copyWith(isLoading: true, errorMessage: null);

    try {
      final client = ref.read(supabaseClientProvider);
      final response = await client.auth.signUp(
        email: email,
        password: password,
      );

      if (response.user != null) {
        await _ensureLocalUser(response.user!);
        // Initial sync for new user
        await ref.read(syncServiceProvider).syncAll(response.user!.id);
      }

      state = state.copyWith(isLoading: false, user: response.user);
    } on sb.AuthException catch (e) {
      String msg = 'No se pudo crear la cuenta.';
      if (e.message.contains('User already registered')) {
        msg = 'Ya existe una cuenta con este correo. Ve a Iniciar Sesión.';
      } else {
        msg = e.message;
      }
      state = state.copyWith(isLoading: false, errorMessage: msg);
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Ocurrió un error inesperado al registrarse.',
      );
    }
  }

  Future<void> updateProfile({String? name, String? avatarUrl}) async {
    state = state.copyWith(isLoading: true, errorMessage: null);

    try {
      final client = ref.read(supabaseClientProvider);
      
      final Map<String, dynamic> data = {};
      if (name != null) data['display_name'] = name;
      if (avatarUrl != null) data['avatar_url'] = avatarUrl;

      final response = await client.auth.updateUser(
        sb.UserAttributes(data: data),
      );

      if (response.user != null) {
        await _ensureLocalUser(response.user!);
      }

      state = state.copyWith(isLoading: false, user: response.user);
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Ocurrió un error al actualizar el perfil.',
      );
    }
  }

  Future<void> updateEmail(String newEmail) async {
    state = state.copyWith(isLoading: true, errorMessage: null);

    try {
      final client = ref.read(supabaseClientProvider);
      final response = await client.auth.updateUser(
        sb.UserAttributes(email: newEmail),
      );

      if (response.user != null) {
        await _ensureLocalUser(response.user!);
      }

      state = state.copyWith(isLoading: false, user: response.user);
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Ocurrió un error al actualizar el correo electrónico. $e',
      );
    }
  }

  Future<void> deleteAccount() async {
    state = state.copyWith(isLoading: true, errorMessage: null);

    try {
      final client = ref.read(supabaseClientProvider);
      await client.rpc('delete_user');
      
      // Clear session after RPC soft-deletes or completely removes user.
      await signOut();
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'No se pudo eliminar la cuenta. Verifica que la función SQL (delete_user) exista.',
      );
    }
  }

  Future<void> signOut() async {
    await ref.read(supabaseClientProvider).auth.signOut();
    state = AuthState();
  }

  Future<void> _ensureLocalUser(sb.User sbUser) async {
    final db = ref.read(databaseProvider);
    // Insert or update local user
    await db
        .into(db.users)
        .insertOnConflictUpdate(
          UsersCompanion.insert(
            id: sbUser.id,
            email: sbUser.email ?? '',
            displayName: Value(sbUser.userMetadata?['display_name'] as String?),
            createdAt: Value(DateTime.now()),
          ),
        );
  }
}

final authProvider = NotifierProvider<AuthNotifier, AuthState>(() {
  return AuthNotifier();
});
