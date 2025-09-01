import 'package:intl/intl.dart';

class Expense {
  final int? id;
  final String bulanTahun;
  final DateTime tanggal;
  final String keterangan;
  final String jenis;
  final double jumlah;

  Expense({
    this.id,
    required this.bulanTahun,
    required this.tanggal,
    required this.keterangan,
    required this.jenis,
    required this.jumlah,
  });

  factory Expense.fromJson(Map<String, dynamic> json) {
    // Parse date from string format
    DateTime parseDate(dynamic dateValue) {
      if (dateValue is String) {
        // Try to parse from DD/MM/YYYY format
        try {
          final parts = dateValue.split('/');
          if (parts.length == 3) {
            final day = int.parse(parts[0]);
            final month = int.parse(parts[1]);
            final year = int.parse(parts[2]);
            return DateTime(year, month, day);
          }
        } catch (e) {
          print('Error parsing date: $e');
        }
        // Fallback to DateTime.parse
        return DateTime.parse(dateValue);
      } else {
        // If already a DateTime or null
        return dateValue ?? DateTime.now();
      }
    }

    return Expense(
      id: json['id'],
      bulanTahun: json['bulanTahun'] ?? '',
      tanggal: parseDate(json['tanggal']),
      keterangan: json['keterangan'] ?? '',
      jenis: json['jenis'] ?? '',
      jumlah: (json['jumlah'] is String)
          ? double.parse(json['jumlah'].replaceAll(',', ''))
          : json['jumlah'].toDouble(),
    );
  }

  Map<String, dynamic> toJson() {
    // Format date to DD/MM/YYYY
    final dateFormatter = DateFormat('dd/MM/yyyy');

    return {
      'bulanTahun': bulanTahun,
      'tanggal': dateFormatter.format(tanggal),
      'keterangan': keterangan,
      'jenis': jenis,
      'jumlah': jumlah,
    };
  }

  // Create a copy of the current expense with some fields changed
  Expense copyWith({
    int? id,
    String? bulanTahun,
    DateTime? tanggal,
    String? keterangan,
    String? jenis,
    double? jumlah,
  }) {
    return Expense(
      id: id ?? this.id,
      bulanTahun: bulanTahun ?? this.bulanTahun,
      tanggal: tanggal ?? this.tanggal,
      keterangan: keterangan ?? this.keterangan,
      jenis: jenis ?? this.jenis,
      jumlah: jumlah ?? this.jumlah,
    );
  }
}

class PaginatedExpenses {
  final List<Expense> expenses;
  final Pagination pagination;

  PaginatedExpenses({required this.expenses, required this.pagination});

  factory PaginatedExpenses.fromJson(Map<String, dynamic> json) {
    final List<dynamic> expensesJson = json['data'] ?? [];
    final List<Expense> expenses = expensesJson
        .map((expenseJson) => Expense.fromJson(expenseJson))
        .toList();

    return PaginatedExpenses(
      expenses: expenses,
      pagination: Pagination.fromJson(json['pagination'] ?? {}),
    );
  }
}

class Pagination {
  final int page;
  final int pageSize;
  final int totalPages;
  final int totalCount;
  final bool hasNextPage;
  final bool hasPrevPage;

  Pagination({
    required this.page,
    required this.pageSize,
    required this.totalPages,
    required this.totalCount,
    required this.hasNextPage,
    required this.hasPrevPage,
  });

  factory Pagination.fromJson(Map<String, dynamic> json) {
    return Pagination(
      page: json['page'] ?? 1,
      pageSize: json['pageSize'] ?? 10,
      totalPages: json['totalPages'] ?? 1,
      totalCount: json['totalCount'] ?? 0,
      hasNextPage: json['hasNextPage'] ?? false,
      hasPrevPage: json['hasPrevPage'] ?? false,
    );
  }
}
