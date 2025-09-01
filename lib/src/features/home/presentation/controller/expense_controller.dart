import 'dart:developer' as dev;

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:keuangan/src/features/home/data/models/expense_model.dart';
import 'package:keuangan/src/features/home/data/repositories/expense_repository.dart';

class ExpenseController extends GetxController {
  final ExpenseRepository _repository;

  ExpenseController({ExpenseRepository? repository})
    : _repository = repository ?? ExpenseRepository();

  // Observables
  final RxList<Expense> expenses = <Expense>[].obs;
  final RxList<String> categories = <String>[].obs;
  final RxBool isLoading = false.obs;
  final RxBool isError = false.obs;
  final RxString errorMessage = ''.obs;
  final RxInt currentPage = 1.obs;
  final RxInt totalPages = 1.obs;
  final RxInt totalItems = 0.obs;
  final RxBool hasMoreData = true.obs;
  final RxString sortBy = 'tanggal'.obs;
  final RxString sortDirection = 'desc'.obs;
  final RxString searchQuery = ''.obs;

  // Money formatter
  final currencyFormatter = NumberFormat.currency(
    locale: 'id',
    symbol: 'Rp ',
    decimalDigits: 0,
  );

  // Date formatter
  final dateFormatterCompact = DateFormat('dd/MM\nyyyy');
  final dateFormatter = DateFormat('dd/MM/yyyy');

  @override
  void onInit() {
    super.onInit();
    // Hanya ambil kategori, biarkan data expense diambil oleh view
    fetchCategories();
  }

  // Fetch expenses with pagination
  Future<void> fetchExpenses({bool refresh = false}) async {
    if (refresh) {
      currentPage.value = 1;
      expenses.clear();
    } else if (expenses.isNotEmpty &&
        !hasMoreData.value &&
        currentPage.value == 1) {
      // Jika data sudah ada dan tidak ada permintaan refresh, jangan ambil ulang
      return;
    }

    if (isLoading.value) return;

    try {
      isLoading.value = true;
      isError.value = false;
      errorMessage.value = '';

      final result = await _repository.getExpenses(
        page: currentPage.value,
        pageSize: 20,
        sortBy: sortBy.value,
        sortDir: sortDirection.value,
        query: searchQuery.value.isEmpty ? null : searchQuery.value,
      );

      if (refresh) {
        expenses.value = result.expenses;
      } else {
        expenses.addAll(result.expenses);
      }

      totalPages.value = result.pagination.totalPages;
      totalItems.value = result.pagination.totalCount;
      hasMoreData.value = result.pagination.hasNextPage;
    } catch (e) {
      isError.value = true;
      errorMessage.value = e.toString();

      // Log error to debug console
      dev.log('Error fetching expenses', error: e, name: 'ExpenseController');

      Get.snackbar(
        'Kesalahan',
        'Gagal memuat data pengeluaran: ${e.toString()}',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.red,
        colorText: Colors.white,
        margin: const EdgeInsets.fromLTRB(10, 0, 10, 20),
      );
    } finally {
      isLoading.value = false;
    }
  }

  // Load more expenses (next page)
  Future<void> loadMoreExpenses() async {
    if (hasMoreData.value && !isLoading.value) {
      currentPage.value++;
      await fetchExpenses();
    }
  }

  // Fetch expense categories
  Future<void> fetchCategories() async {
    // Jika kategori sudah ada, tidak perlu memuat ulang
    if (categories.isNotEmpty) return;

    try {
      final result = await _repository.getExpenseCategories();
      categories.value = result;
    } catch (e) {
      // Log error to debug console
      dev.log('Error fetching categories', error: e, name: 'ExpenseController');

      Get.snackbar(
        'Kesalahan',
        'Gagal memuat kategori: ${e.toString()}',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.red,
        colorText: Colors.white,
        margin: const EdgeInsets.fromLTRB(10, 0, 10, 20),
      );
    }
  }

  // Create new expense
  Future<bool> createExpense(Expense expense) async {
    try {
      isLoading.value = true;
      await _repository.createExpense(expense);
      // Notifikasi dihapus dari sini, akan ditangani oleh view
      await fetchExpenses(refresh: true);
      return true;
    } catch (e) {
      // Log error to debug console with detailed information
      String errorType = e.runtimeType.toString();
      String errorMessage = e.toString();
      String errorDetails = 'Type: $errorType, Message: $errorMessage';

      dev.log(
        'Error creating expense',
        error: e,
        name: 'ExpenseController',
        stackTrace: StackTrace.current,
      );
      dev.log('Error details: $errorDetails', name: 'ExpenseController');

      // Check if it's a connection-related error
      if (errorMessage.contains('ClientException') ||
          errorMessage.contains('Failed to fetch') ||
          errorMessage.contains('Connection') ||
          errorMessage.contains('SocketException')) {
        dev.log(
          'Network connection error detected - please check your internet connection',
          name: 'ExpenseController',
        );

        Get.snackbar(
          'Kesalahan Koneksi',
          'Gagal terhubung ke server. Silakan periksa koneksi internet Anda dan coba lagi.',
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: Colors.red,
          colorText: Colors.white,
          duration: const Duration(seconds: 5),
          margin: const EdgeInsets.fromLTRB(10, 0, 10, 20),
        );
      } else {
        // Generic error handling
        Get.snackbar(
          'Kesalahan',
          'Gagal membuat pengeluaran: ${e.toString()}',
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: Colors.red,
          colorText: Colors.white,
          margin: const EdgeInsets.fromLTRB(10, 0, 10, 20),
        );
      }
      return false;
    } finally {
      isLoading.value = false;
    }
  }

  // Update expense
  Future<bool> updateExpense(int id, Expense expense) async {
    try {
      isLoading.value = true;
      await _repository.updateExpense(id, expense);
      // Notifikasi dihapus dari sini, akan ditangani oleh view
      await fetchExpenses(refresh: true);
      return true;
    } catch (e) {
      // Log error to debug console with detailed information
      String errorType = e.runtimeType.toString();
      String errorMessage = e.toString();
      String errorDetails = 'Type: $errorType, Message: $errorMessage';

      dev.log(
        'Error updating expense id=$id',
        error: e,
        name: 'ExpenseController',
        stackTrace: StackTrace.current,
      );
      dev.log('Error details: $errorDetails', name: 'ExpenseController');

      // Check if it's a connection-related error
      if (errorMessage.contains('ClientException') ||
          errorMessage.contains('Failed to fetch') ||
          errorMessage.contains('Connection') ||
          errorMessage.contains('SocketException') ||
          errorMessage.contains('timed out')) {
        dev.log(
          'Network connection error detected while updating expense',
          name: 'ExpenseController',
        );

        Get.snackbar(
          'Kesalahan Koneksi',
          'Gagal terhubung ke server. Silakan periksa koneksi internet Anda dan coba lagi.',
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: Colors.red,
          colorText: Colors.white,
          duration: const Duration(seconds: 5),
          margin: const EdgeInsets.fromLTRB(10, 0, 10, 20),
        );
      } else {
        // Generic error handling
        Get.snackbar(
          'Kesalahan',
          'Gagal memperbarui pengeluaran: ${e.toString()}',
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: Colors.red,
          colorText: Colors.white,
          margin: const EdgeInsets.fromLTRB(10, 0, 10, 20),
        );
      }
      return false;
    } finally {
      isLoading.value = false;
    }
  }

  // Delete expense
  Future<bool> deleteExpense(int id) async {
    try {
      isLoading.value = true;
      await _repository.deleteExpense(id);
      // Notifikasi dihapus dari sini, akan ditangani oleh view
      await fetchExpenses(refresh: true);
      return true;
    } catch (e) {
      // Log error to debug console with detailed information
      String errorType = e.runtimeType.toString();
      String errorMessage = e.toString();
      String errorDetails = 'Type: $errorType, Message: $errorMessage';

      dev.log(
        'Error deleting expense id=$id',
        error: e,
        name: 'ExpenseController',
        stackTrace: StackTrace.current,
      );
      dev.log('Error details: $errorDetails', name: 'ExpenseController');

      // Check if it's a connection-related error
      if (errorMessage.contains('ClientException') ||
          errorMessage.contains('Failed to fetch') ||
          errorMessage.contains('Connection') ||
          errorMessage.contains('SocketException') ||
          errorMessage.contains('timed out')) {
        dev.log(
          'Network connection error detected while deleting expense',
          name: 'ExpenseController',
        );

        Get.snackbar(
          'Kesalahan Koneksi',
          'Gagal terhubung ke server. Silakan periksa koneksi internet Anda dan coba lagi.',
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: Colors.red,
          colorText: Colors.white,
          duration: const Duration(seconds: 5),
          margin: const EdgeInsets.fromLTRB(10, 0, 10, 20),
        );
      } else {
        // Generic error handling
        Get.snackbar(
          'Kesalahan',
          'Gagal menghapus pengeluaran: ${e.toString()}',
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: Colors.red,
          colorText: Colors.white,
          margin: const EdgeInsets.fromLTRB(10, 0, 10, 20),
        );
      }
      return false;
    } finally {
      isLoading.value = false;
    }
  }

  // Set sort parameters and refresh data
  void setSorting(String field, String direction) {
    sortBy.value = field;
    sortDirection.value = direction;
    fetchExpenses(refresh: true);
  }

  // Search expenses
  void searchExpenses(String query) {
    searchQuery.value = query;
    fetchExpenses(refresh: true);
  }

  // Clear search
  void clearSearch() {
    searchQuery.value = '';
    fetchExpenses(refresh: true);
  }

  // Get month name from bulanTahun field (e.g., "Januari 25")
  String getMonthName(String bulanTahun) {
    final parts = bulanTahun.split(' ');
    return parts.isNotEmpty ? parts[0] : '';
  }

  // Get year from bulanTahun field (e.g., "Januari 25")
  String getYear(String bulanTahun) {
    final parts = bulanTahun.split(' ');
    return parts.length > 1 ? '20${parts[1]}' : '';
  }

  // Group expenses by month and year
  Map<String, List<Expense>> getExpensesGroupedByMonth() {
    final Map<String, List<Expense>> grouped = {};

    for (final expense in expenses) {
      final key = expense.bulanTahun;
      if (!grouped.containsKey(key)) {
        grouped[key] = [];
      }
      grouped[key]!.add(expense);
    }

    return grouped;
  }

  // Calculate total for a group of expenses
  double calculateTotalForGroup(List<Expense> expenseGroup) {
    return expenseGroup.fold(0, (sum, expense) => sum + expense.jumlah);
  }

  // Fetch expenses by month and year
  Future<void> fetchExpensesByMonth({
    required String monthYear,
    bool refresh = false,
  }) async {
    if (refresh) {
      currentPage.value = 1;
      expenses.clear();
    } else if (expenses.isNotEmpty &&
        !hasMoreData.value &&
        currentPage.value == 1) {
      // Jika data sudah ada dan tidak ada permintaan refresh, jangan ambil ulang
      return;
    }

    if (isLoading.value) return;

    try {
      isLoading.value = true;
      isError.value = false;
      errorMessage.value = '';

      final result = await _repository.getExpensesByMonth(
        monthYear: monthYear,
        page: currentPage.value,
        pageSize: 20,
        sortBy: sortBy.value,
        sortDir: sortDirection.value,
      );

      if (refresh) {
        expenses.value = result.expenses;
      } else {
        expenses.addAll(result.expenses);
      }

      totalPages.value = result.pagination.totalPages;
      totalItems.value = result.pagination.totalCount;
      hasMoreData.value = result.pagination.hasNextPage;
    } catch (e) {
      isError.value = true;
      errorMessage.value = e.toString();

      // Log error to debug console
      dev.log(
        'Error fetching expenses for month=$monthYear',
        error: e,
        name: 'ExpenseController',
      );

      Get.snackbar(
        'Kesalahan',
        'Gagal memuat pengeluaran untuk $monthYear: ${e.toString()}',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.red,
        colorText: Colors.white,
        margin: const EdgeInsets.fromLTRB(10, 0, 10, 20),
      );
    } finally {
      isLoading.value = false;
    }
  }

  // Add a custom refresh method for the table view to call
  Future<void> refreshExpenses({
    required String? monthYear,
    bool clearCache = true,
  }) async {
    isLoading.value = true;

    try {
      // Reset pagination
      currentPage.value = 1;

      // Clear existing data
      expenses.clear();

      // Refresh based on month filter
      if (monthYear != null && monthYear.isNotEmpty) {
        final result = await _repository.getExpensesByMonth(
          monthYear: monthYear,
          page: 1,
          pageSize: 20,
          sortBy: sortBy.value,
          sortDir: sortDirection.value,
        );

        expenses.value = result.expenses;
        totalPages.value = result.pagination.totalPages;
        totalItems.value = result.pagination.totalCount;
        hasMoreData.value = result.pagination.hasNextPage;
      } else {
        final result = await _repository.getExpenses(
          page: 1,
          pageSize: 20,
          sortBy: sortBy.value,
          sortDir: sortDirection.value,
          query: searchQuery.value.isEmpty ? null : searchQuery.value,
        );

        expenses.value = result.expenses;
        totalPages.value = result.pagination.totalPages;
        totalItems.value = result.pagination.totalCount;
        hasMoreData.value = result.pagination.hasNextPage;
      }

      // Reset error state
      isError.value = false;
      errorMessage.value = '';
    } catch (e) {
      isError.value = true;
      errorMessage.value = e.toString();

      dev.log('Error refreshing expenses', error: e, name: 'ExpenseController');

      Get.snackbar(
        'Kesalahan',
        'Gagal menyegarkan data pengeluaran: ${e.toString()}',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.red,
        colorText: Colors.white,
        margin: const EdgeInsets.fromLTRB(10, 0, 10, 20),
      );
    } finally {
      isLoading.value = false;
    }
  }
}
