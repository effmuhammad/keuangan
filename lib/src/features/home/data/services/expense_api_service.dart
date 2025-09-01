import 'dart:convert';
import 'dart:developer' as dev;
import 'dart:io';
import 'dart:async';

import 'package:http/http.dart' as http;
import 'package:keuangan/src/core/utils/config_util.dart';
import 'package:keuangan/src/features/home/data/models/expense_model.dart';

class ExpenseApiService {
  // Use ConfigUtil to get the API URL
  String get baseUrl => ConfigUtil.apiUrl;

  // Get all expenses with pagination
  Future<PaginatedExpenses> getExpenses({
    int page = 1,
    int pageSize = 10,
    String sortBy = 'tanggal',
    String sortDir = 'desc',
    String? query,
  }) async {
    try {
      final Map<String, String> queryParams = {
        'action': 'list',
        'page': page.toString(),
        'pageSize': pageSize.toString(),
        'sortBy': sortBy,
        'sortDir': sortDir,
      };

      if (query != null && query.isNotEmpty) {
        queryParams['query'] = query;
      }

      final uri = Uri.parse(baseUrl).replace(queryParameters: queryParams);
      final response = await http.get(uri);

      if (response.statusCode == 200) {
        final jsonData = json.decode(response.body);
        if (jsonData['status'] == 'success') {
          return PaginatedExpenses.fromJson(jsonData);
        } else {
          throw Exception(jsonData['message'] ?? 'Failed to load expenses');
        }
      } else {
        throw Exception(
          'Failed to load expenses: Status ${response.statusCode}',
        );
      }
    } catch (e) {
      throw Exception('Error fetching expenses: $e');
    }
  }

  // Get expenses filtered by month/year
  Future<PaginatedExpenses> getExpensesByMonth({
    required String monthYear,
    int page = 1,
    int pageSize = 10,
    String sortBy = 'tanggal',
    String sortDir = 'desc',
  }) async {
    try {
      final Map<String, String> queryParams = {
        'action': 'getByMonth',
        'monthYear': monthYear,
        'page': page.toString(),
        'pageSize': pageSize.toString(),
        'sortBy': sortBy,
        'sortDir': sortDir,
      };

      final uri = Uri.parse(baseUrl).replace(queryParameters: queryParams);
      final response = await http.get(uri);

      if (response.statusCode == 200) {
        final jsonData = json.decode(response.body);
        if (jsonData['status'] == 'success') {
          return PaginatedExpenses.fromJson(jsonData);
        } else {
          throw Exception(
            jsonData['message'] ?? 'Failed to load expenses for $monthYear',
          );
        }
      } else {
        throw Exception(
          'Failed to load expenses for $monthYear: Status ${response.statusCode}',
        );
      }
    } catch (e) {
      throw Exception('Error fetching expenses by month: $e');
    }
  }

  // Get expense by ID
  Future<Expense> getExpenseById(int id) async {
    try {
      final uri = Uri.parse(
        baseUrl,
      ).replace(queryParameters: {'action': 'get', 'id': id.toString()});

      final response = await http.get(uri);

      if (response.statusCode == 200) {
        final jsonData = json.decode(response.body);
        if (jsonData['status'] == 'success') {
          return Expense.fromJson(jsonData['data']);
        } else {
          throw Exception(jsonData['message'] ?? 'Failed to load expense');
        }
      } else {
        throw Exception(
          'Failed to load expense: Status ${response.statusCode}',
        );
      }
    } catch (e) {
      throw Exception('Error fetching expense: $e');
    }
  }

  // Create new expense
  Future<Expense> createExpense(Expense expense) async {
    try {
      // For Google Apps Script, we need to handle CORS issues
      // Option 1: Send data via URL parameters for GET requests (workaround for CORS)
      final Map<String, String> queryParams = {'action': 'create'};

      // Add expense data to query parameters as encoded JSON
      final expenseJson = expense.toJson();
      queryParams['data'] = Uri.encodeComponent(json.encode(expenseJson));

      final uri = Uri.parse(baseUrl).replace(queryParameters: queryParams);

      dev.log(
        'Creating expense: GET $uri (using GET as CORS workaround)',
        name: 'ExpenseApiService',
      );
      dev.log(
        'Request body: ${json.encode(expenseJson)}',
        name: 'ExpenseApiService',
      );

      // Using GET instead of POST as a CORS workaround
      final response = await http
          .get(uri, headers: {'Accept': 'application/json'})
          .timeout(
            const Duration(seconds: 30), // Increase timeout to 30 seconds
            onTimeout: () {
              dev.log(
                'Request timeout after 30 seconds',
                name: 'ExpenseApiService',
              );
              throw TimeoutException(
                'Connection timed out. Please check your internet connection.',
              );
            },
          );

      dev.log(
        'Response status code: ${response.statusCode}',
        name: 'ExpenseApiService',
      );
      dev.log('Response body: ${response.body}', name: 'ExpenseApiService');

      if (response.statusCode == 200) {
        final jsonData = json.decode(response.body);
        if (jsonData['status'] == 'success') {
          return Expense.fromJson(jsonData['data']);
        } else {
          throw Exception(jsonData['message'] ?? 'Failed to create expense');
        }
      } else {
        throw Exception(
          'Failed to create expense: Status ${response.statusCode}',
        );
      }
    } on SocketException catch (e) {
      dev.log(
        'SocketException: ${e.message}',
        name: 'ExpenseApiService',
        error: e,
      );
      throw Exception('Network error. Please check your internet connection.');
    } on HttpException catch (e) {
      dev.log(
        'HttpException: ${e.message}',
        name: 'ExpenseApiService',
        error: e,
      );
      throw Exception('Unable to reach the server. Please try again later.');
    } on FormatException catch (e) {
      dev.log(
        'FormatException: ${e.message}',
        name: 'ExpenseApiService',
        error: e,
      );
      throw Exception('Invalid response from server. Please try again later.');
    } on TimeoutException catch (e) {
      dev.log(
        'TimeoutException: ${e.message}',
        name: 'ExpenseApiService',
        error: e,
      );
      throw Exception(
        'Connection timed out. Please check your internet connection.',
      );
    } catch (e) {
      dev.log(
        'Unexpected error: $e',
        name: 'ExpenseApiService',
        error: e,
        stackTrace: StackTrace.current,
      );
      throw Exception('Error creating expense: $e');
    }
  }

  // Update expense
  Future<Expense> updateExpense(int id, Expense expense) async {
    try {
      // For Google Apps Script, we need to handle CORS issues
      final Map<String, String> queryParams = {
        'action': 'update',
        'id': id.toString(),
      };

      // Add expense data to query parameters as encoded JSON
      final expenseJson = expense.toJson();
      queryParams['data'] = Uri.encodeComponent(json.encode(expenseJson));

      final uri = Uri.parse(baseUrl).replace(queryParameters: queryParams);

      dev.log(
        'Updating expense: GET $uri (using GET as CORS workaround)',
        name: 'ExpenseApiService',
      );
      dev.log(
        'Request body: ${json.encode(expenseJson)}',
        name: 'ExpenseApiService',
      );

      // Using GET instead of POST as a CORS workaround
      final response = await http
          .get(uri, headers: {'Accept': 'application/json'})
          .timeout(
            const Duration(seconds: 30), // Increase timeout to 30 seconds
            onTimeout: () {
              dev.log(
                'Request timeout after 30 seconds',
                name: 'ExpenseApiService',
              );
              throw TimeoutException(
                'Connection timed out. Please check your internet connection.',
              );
            },
          );

      dev.log(
        'Response status code: ${response.statusCode}',
        name: 'ExpenseApiService',
      );
      dev.log('Response body: ${response.body}', name: 'ExpenseApiService');

      if (response.statusCode == 200) {
        final jsonData = json.decode(response.body);
        if (jsonData['status'] == 'success') {
          return Expense.fromJson(jsonData['data']);
        } else {
          throw Exception(jsonData['message'] ?? 'Failed to update expense');
        }
      } else {
        throw Exception(
          'Failed to update expense: Status ${response.statusCode}',
        );
      }
    } on SocketException catch (e) {
      dev.log(
        'SocketException: ${e.message}',
        name: 'ExpenseApiService',
        error: e,
      );
      throw Exception('Network error. Please check your internet connection.');
    } on HttpException catch (e) {
      dev.log(
        'HttpException: ${e.message}',
        name: 'ExpenseApiService',
        error: e,
      );
      throw Exception('Unable to reach the server. Please try again later.');
    } on FormatException catch (e) {
      dev.log(
        'FormatException: ${e.message}',
        name: 'ExpenseApiService',
        error: e,
      );
      throw Exception('Invalid response from server. Please try again later.');
    } on TimeoutException catch (e) {
      dev.log(
        'TimeoutException: ${e.message}',
        name: 'ExpenseApiService',
        error: e,
      );
      throw Exception(
        'Connection timed out. Please check your internet connection.',
      );
    } catch (e) {
      dev.log(
        'Unexpected error in updateExpense: $e',
        name: 'ExpenseApiService',
        error: e,
        stackTrace: StackTrace.current,
      );
      throw Exception('Error updating expense: $e');
    }
  }

  // Delete expense
  Future<void> deleteExpense(int id) async {
    try {
      // For Google Apps Script, we need to handle CORS issues
      final Map<String, String> queryParams = {
        'action': 'delete',
        'id': id.toString(),
      };

      final uri = Uri.parse(baseUrl).replace(queryParameters: queryParams);

      dev.log(
        'Deleting expense: GET $uri (using GET as CORS workaround)',
        name: 'ExpenseApiService',
      );

      // Using GET instead of POST as a CORS workaround
      final response = await http
          .get(uri, headers: {'Accept': 'application/json'})
          .timeout(
            const Duration(seconds: 30), // Increase timeout to 30 seconds
            onTimeout: () {
              dev.log(
                'Request timeout after 30 seconds',
                name: 'ExpenseApiService',
              );
              throw TimeoutException(
                'Connection timed out. Please check your internet connection.',
              );
            },
          );

      dev.log(
        'Response status code: ${response.statusCode}',
        name: 'ExpenseApiService',
      );
      dev.log('Response body: ${response.body}', name: 'ExpenseApiService');

      if (response.statusCode == 200) {
        final jsonData = json.decode(response.body);
        if (jsonData['status'] != 'success') {
          throw Exception(jsonData['message'] ?? 'Failed to delete expense');
        }
      } else {
        throw Exception(
          'Failed to delete expense: Status ${response.statusCode}',
        );
      }
    } on SocketException catch (e) {
      dev.log(
        'SocketException: ${e.message}',
        name: 'ExpenseApiService',
        error: e,
      );
      throw Exception('Network error. Please check your internet connection.');
    } on HttpException catch (e) {
      dev.log(
        'HttpException: ${e.message}',
        name: 'ExpenseApiService',
        error: e,
      );
      throw Exception('Unable to reach the server. Please try again later.');
    } on FormatException catch (e) {
      dev.log(
        'FormatException: ${e.message}',
        name: 'ExpenseApiService',
        error: e,
      );
      throw Exception('Invalid response from server. Please try again later.');
    } on TimeoutException catch (e) {
      dev.log(
        'TimeoutException: ${e.message}',
        name: 'ExpenseApiService',
        error: e,
      );
      throw Exception(
        'Connection timed out. Please check your internet connection.',
      );
    } catch (e) {
      dev.log(
        'Unexpected error in deleteExpense: $e',
        name: 'ExpenseApiService',
        error: e,
        stackTrace: StackTrace.current,
      );
      throw Exception('Error deleting expense: $e');
    }
  }

  // Get expense categories - derived from existing data
  Future<List<String>> getExpenseCategories() async {
    try {
      // Get all expenses and extract unique categories
      final expenses = await getExpenses(pageSize: 1000);
      final categories = expenses.expenses
          .map((expense) => expense.jenis)
          .toSet()
          .toList();

      // Sort categories alphabetically
      categories.sort();

      return categories;
    } catch (e) {
      throw Exception('Error fetching expense categories: $e');
    }
  }
}
