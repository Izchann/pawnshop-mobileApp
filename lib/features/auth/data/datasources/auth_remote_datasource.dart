import 'package:pawn_shop/features/auth/data/models/user_model.dart';
import 'package:pawn_shop/core/services/supabase_service.dart';
import 'package:pawn_shop/core/services/logger.dart';
import 'package:pawn_shop/core/exceptions/app_exception.dart';
import 'package:pawn_shop/config/app_constants.dart';

/// Abstract data source for authentication operations
abstract class AuthRemoteDataSource {
  Future<LoginResponseModel> login({
    required String email,
    required String password,
  });

  Future<LoginResponseModel> signup({
    required String email,
    required String password,
    required String firstName,
    required String lastName,
    required String phoneNumber,
  });

  Future<UserModel> getCurrentUser(String userId);
  
  Future<void> logout();
  
  Future<UserModel> refreshUserData(String userId);
}

/// Concrete implementation of AuthRemoteDataSource
class AuthRemoteDataSourceImpl implements AuthRemoteDataSource {
  final SupabaseService supabaseService;

  AuthRemoteDataSourceImpl({required this.supabaseService});

  @override
  Future<LoginResponseModel> login({
    required String email,
    required String password,
  }) async {
    try {
      // Use Supabase Auth's built-in sign in
      final response = await supabaseService.signIn(
        email: email,
        password: password,
      );

      if (response.user == null) {
        throw AuthException(
          message: 'Login failed: Invalid credentials',
          code: 'INVALID_CREDENTIALS',
        );
      }

      // Get the user profile from database - explicitly select only existing columns
      try {
        final profileData = await supabaseService.query(
          AppConstants.usersTable,
          select: 'id,email,full_name,role,pawnshop_id,branch_id,created_at,updated_at',
          filters: {'id': response.user!.id},
        );

        if (profileData.isEmpty) {
          throw AuthException(
            message: 'User profile not found',
            code: 'PROFILE_NOT_FOUND',
          );
        }

        final user = UserModel.fromJson(profileData.first);
        
        return LoginResponseModel(
          user: user,
          accessToken: response.session?.accessToken ?? '',
          refreshToken: response.session?.refreshToken,
        );
      } on AuthException {
        rethrow;
      } catch (e) {
        // Log the RLS error but don't fail - fallback to building user from auth response
        AppLogger.warning('Could not fetch profile (RLS issue): $e');
        
        // Create minimal user object from auth response
        final user = UserModel(
          id: response.user!.id,
          email: response.user!.email ?? email,
          role: 'STAFF',
          createdAt: DateTime.now(),
        );
        
        return LoginResponseModel(
          user: user,
          accessToken: response.session?.accessToken ?? '',
          refreshToken: response.session?.refreshToken,
        );
      }
    } catch (e) {
      throw AuthException(
        message: 'Login failed: ${e.toString()}',
        originalException: e,
      );
    }
  }

  @override
  Future<LoginResponseModel> signup({
    required String email,
    required String password,
    required String firstName,
    required String lastName,
    required String phoneNumber,
  }) async {
    try {
      // Use Supabase Auth's built-in sign up
      final response = await supabaseService.signUp(
        email: email,
        password: password,
      );

      if (response.user == null) {
        throw AuthException(
          message: 'Signup failed: No user returned',
          code: 'NO_USER_RETURNED',
        );
      }

      // Create user profile in database
      final fullName = '$firstName $lastName';
      final now = DateTime.now().toIso8601String();
      
      await supabaseService.insert(
        AppConstants.usersTable,
        {
          'id': response.user!.id,
          'email': email,
          'full_name': fullName,
          'role': 'STAFF',
          'created_at': now,
        },
      );

      // Build user model from the data we just created
      // Don't query it back to avoid RLS policy issues
      final user = UserModel(
        id: response.user!.id,
        email: email,
        fullName: fullName,
        role: 'STAFF',
        createdAt: DateTime.parse(now),
      );

      return LoginResponseModel(
        user: user,
        accessToken: response.session?.accessToken ?? '',
        refreshToken: response.session?.refreshToken,
      );
    } on AuthException {
      rethrow;
    } catch (e) {
      throw AuthException(
        message: 'Signup failed: ${e.toString()}',
        originalException: e,
      );
    }
  }

  @override
  Future<UserModel> getCurrentUser(String userId) async {
    try {
      try {
        final data = await supabaseService.query(
          AppConstants.usersTable,
          select: 'id,email,full_name,role,pawnshop_id,branch_id,created_at,updated_at',
          filters: {'id': userId},
        );

        if (data.isEmpty) {
          throw AuthException(
            message: 'User not found',
            code: 'USER_NOT_FOUND',
          );
        }

        return UserModel.fromJson(data.first);
      } catch (e) {
        // If profile query fails (RLS issue), create minimal user from auth
        AppLogger.warning('Could not fetch full profile: $e');
        
        final currentUser = supabaseService.currentUser;
        if (currentUser == null) {
          throw AuthException(
            message: 'User not authenticated',
            code: 'NOT_AUTHENTICATED',
          );
        }

        return UserModel(
          id: currentUser.id,
          email: currentUser.email ?? '',
          role: 'STAFF',
          createdAt: DateTime.now(),
        );
      }
    } on AuthException {
      rethrow;
    }
  }

  @override
  Future<void> logout() async {
    try {
      await supabaseService.signOut();
    } catch (e) {
      throw AuthException(
        message: 'Logout failed: ${e.toString()}',
        originalException: e,
      );
    }
  }

  @override
  Future<UserModel> refreshUserData(String userId) async {
    return await getCurrentUser(userId);
  }
}
