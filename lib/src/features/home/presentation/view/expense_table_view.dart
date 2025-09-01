import 'dart:developer';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:keuangan/src/features/auth/presentation/controller/auth_controller.dart';
import 'package:keuangan/src/features/auth/presentation/view/login_view.dart';
import 'package:keuangan/src/features/home/data/models/expense_model.dart';
import 'package:keuangan/src/features/home/presentation/controller/expense_controller.dart';
import 'package:keuangan/src/features/home/presentation/view/expense_form_view.dart';
import 'package:shimmer/shimmer.dart';

class ExpenseTableView extends StatefulWidget {
  const ExpenseTableView({super.key});

  @override
  State<ExpenseTableView> createState() => _ExpenseTableViewState();
}

class _ExpenseTableViewState extends State<ExpenseTableView> {
  final ExpenseController controller = Get.find<ExpenseController>();
  final AuthController authController = Get.find<AuthController>();
  // Add state variables for month filtering
  final RxString selectedMonth = ''.obs;
  // Add scroll controller for infinite scroll
  final ScrollController _scrollController = ScrollController();
  // Track expenses that are being deleted
  final RxList<int> deletingExpenseIds = <int>[].obs;

  final List<String> availableMonths = [
    'Januari 25',
    'Februari 25',
    'Maret 25',
    'April 25',
    'Mei 25',
    'Juni 25',
    'Juli 25',
    'Agustus 25',
    'September 25',
    'Oktober 25',
    'November 25',
    'Desember 25',
    'Januari 24',
    'Februari 24',
    'Maret 24',
    'April 24',
    'Mei 24',
    'Juni 24',
    'Juli 24',
    'Agustus 24',
    'September 24',
    'Oktober 24',
    'November 24',
    'Desember 24',
  ];

  @override
  void initState() {
    super.initState();

    // Add scroll listener for infinite scroll
    _scrollController.addListener(_scrollListener);

    // Set default month to current month when initializing
    WidgetsBinding.instance.addPostFrameCallback((_) {
      // Pengaturan bulan default
      final now = DateTime.now();
      final currentMonth = _getMonthName(now.month);
      final currentYear = now.year.toString().substring(2); // Get last 2 digits
      final monthYearString = '$currentMonth $currentYear';

      log('Default Month: $monthYearString'); // Debug print

      // Check if the current month is in the available months list
      if (availableMonths.contains(monthYearString)) {
        selectedMonth.value = monthYearString;
        log('Selected current month: ${selectedMonth.value}'); // Debug print
      } else {
        // Use the first available month or empty string if list is empty
        selectedMonth.value = availableMonths.isNotEmpty
            ? availableMonths.first
            : '';
        log('Selected first month: ${selectedMonth.value}'); // Debug print
      }

      // Reset page and fetch data with the selected month
      controller.currentPage.value = 1;

      // Pastikan _fetchDataBasedOnFilter menggunakan bulan yang dipilih
      Future.microtask(() => _fetchDataBasedOnFilter(refresh: true));
    });
  }

  @override
  void dispose() {
    // Clean up scroll controller when widget is disposed
    _scrollController.removeListener(_scrollListener);
    _scrollController.dispose();
    super.dispose();
  }

  // Helper method to get month name from number
  String _getMonthName(int month) {
    const monthNames = [
      'Januari',
      'Februari',
      'Maret',
      'April',
      'Mei',
      'Juni',
      'Juli',
      'Agustus',
      'September',
      'Oktober',
      'November',
      'Desember',
    ];
    return monthNames[month - 1]; // Adjust for 0-based index
  }

  // Scroll listener for infinite scroll
  void _scrollListener() {
    // Only load more if we have more data, aren't already loading, and have scrolled near the bottom
    if (!_scrollController.hasClients) return;

    final threshold = 0.8; // Load more when within 20% of the bottom
    final maxScroll = _scrollController.position.maxScrollExtent;
    final currentScroll = _scrollController.position.pixels;

    if (currentScroll >= (threshold * maxScroll) &&
        !controller.isLoading.value &&
        controller.hasMoreData.value) {
      log(
        'Reached the threshold (${threshold * 100}% of scroll), loading more data...',
      );

      if (selectedMonth.value.isEmpty) {
        // Load more data for all months
        controller.loadMoreExpenses();
      } else {
        // Load more data for the selected month
        controller.currentPage.value++;
        _fetchDataBasedOnFilter(refresh: false);
      }
    }
  }

  // Method to fetch data based on selected filter
  void _fetchDataBasedOnFilter({bool refresh = true}) {
    log('Fetching data with month: ${selectedMonth.value}'); // Debug print

    // Hindari multiple fetching jika loading sudah berjalan
    if (controller.isLoading.value) {
      log('Fetching skipped: Loading already in progress');
      return;
    }

    if (selectedMonth.value.isEmpty) {
      log('Fetching all expenses'); // Debug print
      controller.fetchExpenses(refresh: refresh);
    } else {
      log('Fetching expenses by month: ${selectedMonth.value}'); // Debug print
      controller.fetchExpensesByMonth(
        monthYear: selectedMonth.value,
        refresh: refresh,
      );
    }
  }

  // Method to force a complete refresh with current filters
  void _forceRefreshData() {
    log('Force refreshing data with month: ${selectedMonth.value}');

    // Skip if already loading
    if (controller.isLoading.value) {
      return;
    }

    // Use the controller's refreshExpenses method with the current month filter
    controller.refreshExpenses(
      monthYear: selectedMonth.value.isEmpty ? null : selectedMonth.value,
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Pengeluaran Effry & Mira'),
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () => _forceRefreshData(),
          ),
          IconButton(
            icon: const Icon(Icons.sort),
            onPressed: () => _showSortDialog(context),
          ),
          PopupMenuButton<String>(
            icon: const Icon(Icons.more_vert),
            onSelected: (value) {
              if (value == 'logout') {
                _showLogoutDialog(context);
              }
            },
            itemBuilder: (BuildContext context) => [
              const PopupMenuItem<String>(
                value: 'logout',
                child: Row(
                  children: [
                    Icon(Icons.logout, size: 20, color: Colors.black),
                    SizedBox(width: 8),
                    Text('Keluar'),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
      body: Obx(() {
        return Column(
          children: [
            // Month selector and Data info always visible
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: theme.colorScheme.surface,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.05),
                    blurRadius: 2,
                    offset: const Offset(0, 1),
                  ),
                ],
              ),
              child: Row(
                children: [
                  // Month selector
                  Expanded(
                    flex: 3,
                    child: Container(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: theme.colorScheme.primary.withOpacity(0.3),
                          width: 1,
                        ),
                      ),
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      child: DropdownButton<String>(
                        value: selectedMonth.value.isEmpty
                            ? null
                            : selectedMonth.value,
                        hint: Text(
                          'Pilih Bulan',
                          style: TextStyle(color: theme.colorScheme.primary),
                        ),
                        onChanged: (value) {
                          if (value != null) {
                            selectedMonth.value = value;
                            controller.currentPage.value = 1;
                            _fetchDataBasedOnFilter();
                          }
                        },
                        items: [
                          const DropdownMenuItem(
                            value: '',
                            child: Text('Semua Bulan'),
                          ),
                          ...availableMonths.map((month) {
                            return DropdownMenuItem<String>(
                              value: month,
                              child: Text(
                                month,
                                style: TextStyle(
                                  color: month == selectedMonth.value
                                      ? theme.colorScheme.primary
                                      : theme.colorScheme.onSurface,
                                  fontWeight: month == selectedMonth.value
                                      ? FontWeight.bold
                                      : FontWeight.normal,
                                ),
                              ),
                            );
                          }),
                        ],
                        isExpanded: true,
                        underline: const SizedBox(),
                        icon: Icon(
                          Icons.arrow_drop_down,
                          color: theme.colorScheme.primary,
                        ),
                        elevation: 2,
                        dropdownColor: theme.colorScheme.surface,
                      ),
                    ),
                  ),

                  const SizedBox(width: 16),

                  // Data info (always shown with appropriate message based on state)
                  Expanded(
                    flex: 4,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        if (controller.isLoading.value &&
                            controller.expenses.isEmpty)
                          Text(
                            'Memuat data...',
                            style: TextStyle(
                              fontWeight: FontWeight.w500,
                              fontStyle: FontStyle.italic,
                              color: theme.colorScheme.onSurface.withOpacity(
                                0.7,
                              ),
                            ),
                          )
                        else if (controller.isError.value &&
                            controller.expenses.isEmpty)
                          Text(
                            'Gagal memuat data',
                            style: TextStyle(
                              fontWeight: FontWeight.w500,
                              color: Colors.red.shade700,
                            ),
                          )
                        else if (controller.expenses.isEmpty)
                          Text(
                            'Tidak ada data',
                            style: TextStyle(
                              fontWeight: FontWeight.w500,
                              fontStyle: FontStyle.italic,
                              color: theme.colorScheme.onSurface.withOpacity(
                                0.7,
                              ),
                            ),
                          )
                        else
                          Text(
                            '${controller.expenses.length} dari ${controller.totalItems} data',
                            style: TextStyle(
                              fontWeight: FontWeight.w500,
                              color: theme.colorScheme.onSurface.withOpacity(
                                0.8,
                              ),
                            ),
                          ),
                        // Show loading indicator only when loading more data, not in the header
                        if (controller.isLoading.value &&
                            controller.expenses.isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.only(left: 10.0),
                            child: SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                valueColor: AlwaysStoppedAnimation<Color>(
                                  theme.colorScheme.primary,
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            // Conditional content area - includes table header when appropriate
            Expanded(
              child: Column(
                children: [
                  // Table header - visible when data is available or during shimmer loading
                  if (!controller.isError.value ||
                      controller.expenses.isNotEmpty)
                    Container(
                      color: theme.colorScheme.primary.withOpacity(0.9),
                      padding: const EdgeInsets.symmetric(
                        vertical: 12,
                        horizontal: 8,
                      ),
                      child: Row(
                        children: [
                          _buildTableHeaderCell(
                            'Tgl.',
                            width: 60,
                            context: context,
                            textAlign: TextAlign.center,
                          ),
                          _buildTableHeaderCell(
                            'Keterangan',
                            isExpanded: true,
                            textAlign: TextAlign.left,
                            context: context,
                          ),
                          _buildTableHeaderCell(
                            'Jenis',
                            width: 80,
                            textAlign: TextAlign.center,
                            context: context,
                          ),
                          _buildTableHeaderCell(
                            'Jumlah',
                            width: 85,
                            textAlign: TextAlign.right,
                            context: context,
                          ),
                          const SizedBox(width: 2),
                        ],
                      ),
                    ),

                  // Main content area - changes based on state
                  Expanded(child: _buildContentArea(context)),
                ],
              ),
            ),
          ],
        );
      }),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showExpenseForm(context),
        backgroundColor: Theme.of(context).colorScheme.secondary,
        elevation: 2,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: const Icon(Icons.add, color: Colors.white),
      ),
    );
  }

  // Helper method to build the content area based on the current state
  Widget _buildContentArea(BuildContext context) {
    // Only show shimmer loading on first load when it's actually needed
    if (controller.isLoading.value &&
        controller.expenses.isEmpty &&
        controller.currentPage.value == 1 &&
        !controller.isError.value) {
      return _buildShimmerLoading();
    }

    if (controller.isError.value && controller.expenses.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.error_outline, size: 60, color: Colors.red.shade700),
            const SizedBox(height: 16),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24.0),
              child: Text(
                'Error: ${controller.errorMessage.value}',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Theme.of(context).colorScheme.error,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: () => _fetchDataBasedOnFilter(refresh: true),
              icon: const Icon(Icons.refresh),
              label: const Text('Coba Lagi'),
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 12,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
            ),
          ],
        ),
      );
    }

    if (controller.expenses.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.receipt_long,
              size: 70,
              color: Colors.grey.withOpacity(0.7),
            ),
            const SizedBox(height: 16),
            Text(
              'Belum ada data pengeluaran',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w500,
                color: Theme.of(context).colorScheme.onSurface.withOpacity(0.7),
              ),
            ),
            if (selectedMonth.value.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 8.0),
                child: Text(
                  'untuk bulan ${selectedMonth.value}',
                  style: TextStyle(
                    color: Theme.of(
                      context,
                    ).colorScheme.onSurface.withOpacity(0.6),
                  ),
                ),
              ),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: () => _showExpenseForm(context),
              icon: const Icon(Icons.add),
              label: const Text('Tambah Pengeluaran Baru'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Theme.of(context).colorScheme.secondary,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 12,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
            ),
          ],
        ),
      );
    }

    // Normal data display with ListView
    return ListView.builder(
      controller: _scrollController,
      itemCount:
          controller.expenses.length +
          (controller.hasMoreData.value && controller.isLoading.value ? 1 : 0),
      itemBuilder: (context, index) {
        if (index == controller.expenses.length) {
          // Simplified loading indicator at the bottom when loading more items
          return Container(
            padding: const EdgeInsets.symmetric(vertical: 12.0),
            alignment: Alignment.center,
            child: const SizedBox(
              width: 24,
              height: 24,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
          );
        }

        final expense = controller.expenses[index];
        final isEven = index % 2 == 0;

        return Card(
          margin: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
          elevation: 0,
          color: isEven
              ? Theme.of(context).colorScheme.surface
              : Theme.of(context).colorScheme.onPrimary,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
            side: BorderSide(
              color: Theme.of(context).colorScheme.outline.withOpacity(0.1),
            ),
          ),
          child: Opacity(
            opacity: deletingExpenseIds.contains(expense.id) ? 0.5 : 1.0,
            child: InkWell(
              onTap: deletingExpenseIds.contains(expense.id)
                  ? null
                  : () => _showExpenseDetails(context, expense),
              borderRadius: BorderRadius.circular(8),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
                child: Row(
                  children: [
                    _buildTableCell(
                      controller.dateFormatterCompact.format(expense.tanggal),
                      textAlign: TextAlign.left,
                      width: 60,
                      context: context,
                    ),
                    _buildTableCell(
                      expense.keterangan,
                      isExpanded: true,
                      context: context,
                      fontWeight: FontWeight.w500,
                    ),
                    _buildTableCell(
                      expense.jenis,
                      width: 80,
                      context: context,
                      textColor: Theme.of(context).colorScheme.primary,
                    ),
                    _buildTableCell(
                      controller.currencyFormatter.format(expense.jumlah),
                      width: 85,
                      textAlign: TextAlign.right,
                      context: context,
                      textColor: Theme.of(context).colorScheme.secondary,
                      fontWeight: FontWeight.bold,
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildTableHeaderCell(
    String text, {
    int flex = 0,
    double? width,
    bool isExpanded = false,
    TextAlign textAlign = TextAlign.left,
    required BuildContext context,
  }) {
    final cellWidget = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 2.0),
      child: Text(
        text,
        style: TextStyle(
          fontWeight: FontWeight.bold,
          fontSize: 15,
          color: Colors.white,
        ),
        textAlign: textAlign,
      ),
    );

    if (isExpanded) {
      return Expanded(child: cellWidget);
    } else if (width != null) {
      return SizedBox(width: width, child: cellWidget);
    } else {
      return Expanded(flex: flex, child: cellWidget);
    }
  }

  Widget _buildTableCell(
    String text, {
    int flex = 0,
    double? width,
    bool isExpanded = false,
    TextAlign textAlign = TextAlign.left,
    Color? textColor,
    required BuildContext context,
    FontWeight? fontWeight,
  }) {
    final cellWidget = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 2.0),
      child: Text(
        text,
        style: TextStyle(
          color: textColor,
          fontWeight:
              fontWeight ??
              (textColor != null ? FontWeight.w500 : FontWeight.normal),
        ),
        textAlign: textAlign,
        overflow: TextOverflow.ellipsis,
        maxLines: 2, // Maksimum 2 baris
      ),
    );

    if (isExpanded) {
      return Expanded(child: cellWidget);
    } else if (width != null) {
      return SizedBox(width: width, child: cellWidget);
    } else {
      return Expanded(flex: flex, child: cellWidget);
    }
  }

  void _showExpenseForm(BuildContext context, {Expense? expense}) {
    Get.to(() => ExpenseFormView(expense: expense))?.then((result) {
      // Refresh data hanya jika ada perubahan (result == true)
      if (result == true) {
        _fetchDataBasedOnFilter();
      }
    });
  }

  void _confirmDelete(BuildContext context, Expense expense) {
    final theme = Theme.of(context);

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Konfirmasi Hapus'),
        content: Text(
          'Apakah Anda yakin ingin menghapus "${expense.keterangan}"?',
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(
              'Batal',
              style: TextStyle(color: theme.colorScheme.primary),
            ),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              if (expense.id != null) {
                // Add expense ID to the deleting list
                deletingExpenseIds.add(expense.id!);

                controller.deleteExpense(expense.id!).then((success) {
                  // Remove expense ID from the deleting list when done
                  deletingExpenseIds.remove(expense.id!);

                  if (success) {
                    // Refresh data without extra loading dialog
                    _fetchDataBasedOnFilter(refresh: true);

                    // Show success notification
                    Get.snackbar(
                      'Sukses',
                      'Data berhasil dihapus',
                      snackPosition: SnackPosition.BOTTOM,
                      backgroundColor: Colors.green,
                      colorText: Colors.white,
                      duration: const Duration(seconds: 2),
                      margin: const EdgeInsets.fromLTRB(10, 0, 10, 20),
                    );
                  }
                });
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
  }

  void _showExpenseDetails(BuildContext context, Expense expense) {
    final theme = Theme.of(context);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: theme.colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (context) => Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            // Handle bar
            Center(
              child: Container(
                width: 40,
                height: 4,
                margin: const EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),

            // Title
            Row(
              children: [
                Icon(
                  Icons.receipt_long,
                  color: theme.colorScheme.primary,
                  size: 24,
                ),
                const SizedBox(width: 12),
                Text(
                  'Detail Pengeluaran',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: theme.colorScheme.onSurface,
                  ),
                ),
              ],
            ),

            const Divider(height: 24),

            // Jumlah with highlight
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              margin: const EdgeInsets.only(bottom: 16),
              decoration: BoxDecoration(
                color: theme.colorScheme.secondary.withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: theme.colorScheme.secondary.withOpacity(0.3),
                  width: 1,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Total',
                    style: TextStyle(
                      color: theme.colorScheme.onSurface.withOpacity(0.7),
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    controller.currencyFormatter.format(expense.jumlah),
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: theme.colorScheme.secondary,
                    ),
                  ),
                ],
              ),
            ),

            // Details in cards
            Card(
              elevation: 0,
              color: theme.colorScheme.surface,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
                side: BorderSide(
                  color: theme.colorScheme.outline.withOpacity(0.2),
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  children: [
                    _detailRow(
                      context,
                      'Bulan/Tahun',
                      expense.bulanTahun,
                      icon: Icons.calendar_month_outlined,
                    ),
                    const Divider(height: 24),
                    _detailRow(
                      context,
                      'Tanggal',
                      controller.dateFormatter.format(expense.tanggal),
                      icon: Icons.event_outlined,
                    ),
                    const Divider(height: 24),
                    _detailRow(
                      context,
                      'Keterangan',
                      expense.keterangan,
                      icon: Icons.description_outlined,
                    ),
                    const Divider(height: 24),
                    _detailRow(
                      context,
                      'Jenis',
                      expense.jenis,
                      icon: Icons.category_outlined,
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 24),

            // Action buttons
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () {
                      Navigator.pop(context);
                      _showExpenseForm(context, expense: expense);
                    },
                    icon: const Icon(Icons.edit_outlined),
                    label: const Text('Edit'),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      side: BorderSide(color: theme.colorScheme.primary),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () {
                      Navigator.pop(context);
                      _confirmDelete(context, expense);
                    },
                    icon: const Icon(Icons.delete_outline),
                    label: const Text('Hapus'),
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      backgroundColor: Colors.red,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _detailRow(
    BuildContext context,
    String label,
    String value, {
    required IconData icon,
  }) {
    final theme = Theme.of(context);

    return Row(
      children: [
        Icon(icon, size: 20, color: theme.colorScheme.primary),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: TextStyle(
                  fontSize: 12,
                  color: theme.colorScheme.onSurface.withOpacity(0.6),
                ),
              ),
              const SizedBox(height: 2),
              Text(
                value,
                style: TextStyle(
                  fontWeight: FontWeight.w500,
                  color: theme.colorScheme.onSurface,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  void _showSortDialog(BuildContext context) {
    final theme = Theme.of(context);

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Row(
          children: [
            Icon(Icons.sort, color: theme.colorScheme.primary),
            const SizedBox(width: 12),
            const Text('Urutkan Berdasarkan'),
          ],
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        contentPadding: const EdgeInsets.only(top: 20),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildSortOption(
              context,
              title: 'Tanggal (Terbaru)',
              value: 'tanggal_desc',
              groupValue:
                  '${controller.sortBy.value}_${controller.sortDirection.value}',
              onChanged: (value) {
                Navigator.pop(context);
                controller.setSorting('tanggal', 'desc');
              },
              icon: Icons.arrow_downward,
            ),
            _buildSortOption(
              context,
              title: 'Tanggal (Terlama)',
              value: 'tanggal_asc',
              groupValue:
                  '${controller.sortBy.value}_${controller.sortDirection.value}',
              onChanged: (value) {
                Navigator.pop(context);
                controller.setSorting('tanggal', 'asc');
              },
              icon: Icons.arrow_upward,
            ),
            _buildSortOption(
              context,
              title: 'Jumlah (Terbesar)',
              value: 'jumlah_desc',
              groupValue:
                  '${controller.sortBy.value}_${controller.sortDirection.value}',
              onChanged: (value) {
                Navigator.pop(context);
                controller.setSorting('jumlah', 'desc');
              },
              icon: Icons.arrow_downward,
            ),
            _buildSortOption(
              context,
              title: 'Jumlah (Terkecil)',
              value: 'jumlah_asc',
              groupValue:
                  '${controller.sortBy.value}_${controller.sortDirection.value}',
              onChanged: (value) {
                Navigator.pop(context);
                controller.setSorting('jumlah', 'asc');
              },
              icon: Icons.arrow_upward,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSortOption(
    BuildContext context, {
    required String title,
    required String value,
    required String groupValue,
    required Function(String?) onChanged,
    required IconData icon,
  }) {
    final theme = Theme.of(context);
    final isSelected = value == groupValue;

    return Material(
      color: isSelected ? theme.colorScheme.primary.withOpacity(0.1) : null,
      child: InkWell(
        onTap: () => onChanged(value),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: ListTile(
            leading: Radio<String>(
              value: value,
              groupValue: groupValue,
              onChanged: onChanged,
              activeColor: theme.colorScheme.primary,
            ),
            title: Text(
              title,
              style: TextStyle(
                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                color: isSelected ? theme.colorScheme.primary : null,
              ),
            ),
            trailing: Icon(
              icon,
              color: isSelected ? theme.colorScheme.primary : Colors.grey,
              size: 18,
            ),
          ),
        ),
      ),
    );
  }

  // Widget untuk menampilkan shimmer loading effect
  Widget _buildShimmerLoading() {
    return Shimmer.fromColors(
      baseColor: Colors.grey.shade300,
      highlightColor: Colors.grey.shade100,
      child: ListView.builder(
        itemCount: 4, // Reduce number of items to make it lighter
        itemBuilder: (context, index) {
          return Card(
            margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
              side: BorderSide(color: Colors.grey.shade200, width: 1),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 12),
              child: Row(
                children: [
                  _buildShimmerCell(width: 60), // Tanggal
                  _buildShimmerCell(isExpanded: true), // Keterangan
                  _buildShimmerCell(width: 80), // Jenis
                  _buildShimmerCell(width: 85), // Jumlah
                  const SizedBox(width: 2),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildShimmerCell({
    int flex = 0,
    double? width,
    bool isExpanded = false,
  }) {
    final cellWidget = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 2.0),
      child: Container(
        height: 22,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(4),
        ),
      ),
    );

    if (isExpanded) {
      return Expanded(child: cellWidget);
    } else if (width != null) {
      return SizedBox(width: width, child: cellWidget);
    } else {
      return Expanded(flex: flex, child: cellWidget);
    }
  }

  void _showLogoutDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Konfirmasi Keluar'),
          content: const Text('Apakah Anda yakin ingin keluar dari aplikasi?'),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
              },
              child: const Text('Batal'),
            ),
            ElevatedButton(
              onPressed: () async {
                Navigator.of(context).pop();
                await authController.logout();
                Get.offAll(() => const LoginView());
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                foregroundColor: Colors.white,
              ),
              child: const Text('Keluar'),
            ),
          ],
        );
      },
    );
  }
}
