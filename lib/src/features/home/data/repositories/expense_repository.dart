import 'package:keuangan/src/features/home/data/models/expense_model.dart';
import 'package:keuangan/src/features/home/data/services/expense_api_service.dart';

class ExpenseRepository {
  final ExpenseApiService _apiService;

  ExpenseRepository({ExpenseApiService? apiService})
    : _apiService = apiService ?? ExpenseApiService();

  Future<PaginatedExpenses> getExpenses({
    int page = 1,
    int pageSize = 10,
    String sortBy = 'tanggal',
    String sortDir = 'desc',
    String? query,
  }) async {
    return await _apiService.getExpenses(
      page: page,
      pageSize: pageSize,
      sortBy: sortBy,
      sortDir: sortDir,
      query: query,
    );
  }

  Future<PaginatedExpenses> getExpensesByMonth({
    required String monthYear,
    int page = 1,
    int pageSize = 10,
    String sortBy = 'tanggal',
    String sortDir = 'desc',
  }) async {
    return await _apiService.getExpensesByMonth(
      monthYear: monthYear,
      page: page,
      pageSize: pageSize,
      sortBy: sortBy,
      sortDir: sortDir,
    );
  }

  Future<Expense> getExpenseById(int id) async {
    return await _apiService.getExpenseById(id);
  }

  Future<Expense> createExpense(Expense expense) async {
    return await _apiService.createExpense(expense);
  }

  Future<Expense> updateExpense(int id, Expense expense) async {
    return await _apiService.updateExpense(id, expense);
  }

  Future<void> deleteExpense(int id) async {
    await _apiService.deleteExpense(id);
  }

  Future<List<String>> getExpenseCategories() async {
    return await _apiService.getExpenseCategories();
  }
}
