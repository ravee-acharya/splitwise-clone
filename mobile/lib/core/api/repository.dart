import 'package:dio/dio.dart';
import '../models/user.dart';
import '../models/group.dart';
import '../models/expense.dart';
import '../models/balance.dart';
import 'api_client.dart';

class ApiException implements Exception {
  final String message;
  ApiException(this.message);
  @override
  String toString() => message;
}

class Repository {
  final ApiClient client;
  Repository(this.client);

  Dio get _dio => client.dio;

  String _errorMessage(DioException e) {
    final data = e.response?.data;
    if (data is Map && data['error'] != null) {
      final error = data['error'];
      if (error is String) return error;
      return error.toString();
    }
    return e.message ?? 'Network error';
  }

  Future<T> _guard<T>(Future<T> Function() action) async {
    try {
      return await action();
    } on DioException catch (e) {
      throw ApiException(_errorMessage(e));
    }
  }

  // --- Auth ---

  Future<(String token, AppUser user)> signup({
    required String email,
    required String password,
    required String name,
  }) => _guard(() async {
        final res = await _dio.post('/auth/signup', data: {
          'email': email,
          'password': password,
          'name': name,
        });
        return (res.data['token'] as String, AppUser.fromJson(res.data['user']));
      });

  Future<(String token, AppUser user)> login({
    required String email,
    required String password,
  }) => _guard(() async {
        final res = await _dio.post('/auth/login', data: {'email': email, 'password': password});
        return (res.data['token'] as String, AppUser.fromJson(res.data['user']));
      });

  Future<AppUser> me() => _guard(() async {
        final res = await _dio.get('/users/me');
        return AppUser.fromJson(res.data);
      });

  // --- Groups ---

  Future<List<Group>> listGroups() => _guard(() async {
        final res = await _dio.get('/groups');
        return (res.data as List).map((g) => Group.fromJson(g)).toList();
      });

  Future<Group> createGroup(String name) => _guard(() async {
        final res = await _dio.post('/groups', data: {'name': name});
        return Group.fromJson(res.data);
      });

  Future<Group> getGroup(String id) => _guard(() async {
        final res = await _dio.get('/groups/$id');
        return Group.fromJson(res.data);
      });

  Future<void> inviteToGroup(String groupId, String email) => _guard(() async {
        await _dio.post('/groups/$groupId/invite', data: {'email': email});
      });

  Future<String> joinGroup(String token) => _guard(() async {
        final res = await _dio.post('/groups/join/$token');
        return res.data['groupId'] as String;
      });

  // --- Expenses ---

  Future<List<Expense>> listExpenses(String groupId) => _guard(() async {
        final res = await _dio.get('/groups/$groupId/expenses');
        return (res.data as List).map((e) => Expense.fromJson(e)).toList();
      });

  Future<Expense> createExpense({
    required String groupId,
    required String description,
    required double amount,
    required String paidById,
    required SplitType splitType,
    required List<Map<String, dynamic>> participants,
    String category = 'General',
    String currency = 'USD',
  }) => _guard(() async {
        final res = await _dio.post('/groups/$groupId/expenses', data: {
          'description': description,
          'amount': amount,
          'paidById': paidById,
          'splitType': splitTypeToString(splitType),
          'participants': participants,
          'category': category,
          'currency': currency,
        });
        return Expense.fromJson(res.data);
      });

  Future<void> deleteExpense(String groupId, String expenseId) => _guard(() async {
        await _dio.delete('/groups/$groupId/expenses/$expenseId');
      });

  // --- Balances & Settlements ---

  Future<GroupBalances> getBalances(String groupId) => _guard(() async {
        final res = await _dio.get('/groups/$groupId/balances');
        return GroupBalances.fromJson(res.data);
      });

  Future<void> recordSettlement({
    required String groupId,
    required String fromUserId,
    required String toUserId,
    required double amount,
  }) => _guard(() async {
        await _dio.post('/groups/$groupId/settlements', data: {
          'fromUserId': fromUserId,
          'toUserId': toUserId,
          'amount': amount,
        });
      });
}
