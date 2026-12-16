import 'package:flutter/foundation.dart';
import '../models/user.dart';
import '../services/auth_service.dart';

class AuthProvider extends ChangeNotifier {
  final AuthService _authService;

  AuthProvider({AuthService? authService})
      : _authService = authService ?? AuthService();

  String? _token;
  User? _user;
  List<User> _users = [];
  bool _isLoading = false;
  String? _error;

  String? get token => _token;
  User? get user => _user;
  List<User> get users => List.unmodifiable(_users);
  bool get isLoading => _isLoading;
  String? get error => _error;
  bool get isAuthenticated => _token != null && _token!.isNotEmpty;
  bool get isAdmin => _user?.role == 'admin';

  Future<bool> register({
    required String name,
    required String mobile,
    required String password,
  }) async {
    return _runAuthAction(() async {
      final result = await _authService.register(
        name: name,
        mobile: mobile,
        password: password,
      );
      _token = result.token;
      _user = result.user;
    });
  }

  Future<bool> login({
    required String mobile,
    required String password,
  }) async {
    return _runAuthAction(() async {
      final result = await _authService.login(
        mobile: mobile,
        password: password,
      );
      _token = result.token;
      _user = result.user;
    });
  }

  Future<void> refreshProfile() async {
    final currentToken = _token;
    if (currentToken == null || currentToken.isEmpty) return;

    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      _user = await _authService.getMe(currentToken);
    } catch (e) {
      _error = e.toString().replaceFirst('Exception: ', '');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void logout() {
    _token = null;
    _user = null;
    _users = [];
    _error = null;
    notifyListeners();
  }

  Future<void> fetchAllUsers() async {
    final currentToken = _token;
    if (currentToken == null || currentToken.isEmpty) return;

    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      _users = await _authService.getAllUsers(currentToken);
    } catch (e) {
      _error = e.toString().replaceFirst('Exception: ', '');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> updateUser({
    required String userId,
    String? name,
    String? mobile,
    String? role,
    String? password,
  }) async {
    final currentToken = _token;
    if (currentToken == null || currentToken.isEmpty) {
      _error = 'You must be logged in.';
      notifyListeners();
      return false;
    }

    return _runAuthAction(() async {
      final updated = await _authService.updateUser(
        token: currentToken,
        userId: userId,
        name: name,
        mobile: mobile,
        role: role,
        password: password,
      );
      final index = _users.indexWhere((u) => u.id == userId);
      if (index != -1) {
        _users[index] = updated;
      }
      if (_user?.id == userId) {
        _user = updated;
      }
    });
  }

  Future<bool> deleteUser(String userId) async {
    final currentToken = _token;
    if (currentToken == null || currentToken.isEmpty) {
      _error = 'You must be logged in.';
      notifyListeners();
      return false;
    }

    return _runAuthAction(() async {
      await _authService.deleteUser(token: currentToken, userId: userId);
      _users.removeWhere((u) => u.id == userId);
    });
  }

  Future<bool> _runAuthAction(Future<void> Function() action) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      await action();
      return true;
    } catch (e) {
      _error = e.toString().replaceFirst('Exception: ', '');
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
}