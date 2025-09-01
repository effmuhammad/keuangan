import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_form_builder/flutter_form_builder.dart';
import 'package:form_builder_validators/form_builder_validators.dart';
import 'package:get/get.dart';
import 'package:keuangan/src/features/home/data/models/expense_model.dart';
import 'package:keuangan/src/features/home/presentation/controller/expense_controller.dart';

class ExpenseFormView extends StatefulWidget {
  final Expense? expense;

  const ExpenseFormView({super.key, this.expense});

  @override
  State<ExpenseFormView> createState() => _ExpenseFormViewState();
}

class _ExpenseFormViewState extends State<ExpenseFormView> {
  final _formKey = GlobalKey<FormBuilderState>();
  final ExpenseController controller = Get.find<ExpenseController>();

  String _bulanTahun = '';
  DateTime _selectedDate = DateTime.now();
  final TextEditingController _dateController = TextEditingController();
  final TextEditingController _amountController = TextEditingController();
  final TextEditingController _bulanTahunController = TextEditingController();
  bool _isEdit = false;
  final RxBool _isSubmitting = false.obs;

  @override
  void initState() {
    super.initState();
    _isEdit = widget.expense != null;

    if (_isEdit) {
      _selectedDate = widget.expense!.tanggal;
      _dateController.text = controller.dateFormatter.format(_selectedDate);
      _amountController.text = widget.expense!.jumlah.toString();
      _bulanTahun = widget.expense!.bulanTahun;
      _bulanTahunController.text = _bulanTahun;
    } else {
      _dateController.text = controller.dateFormatter.format(_selectedDate);
      _bulanTahun = _generateBulanTahun(_selectedDate);
      _bulanTahunController.text = _bulanTahun;
    }
  }

  String _generateBulanTahun(DateTime date) {
    // Generate 'Bulan Tahun' in Indonesian format (e.g., "Juli 25")
    final bulan = [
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

    final shortYear = (date.year % 100).toString(); // get last 2 digits
    return '${bulan[date.month - 1]} $shortYear';
  }

  @override
  void dispose() {
    _dateController.dispose();
    _amountController.dispose();
    _bulanTahunController.dispose();
    super.dispose();
  }

  Future<void> _selectDate(BuildContext context) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2030),
    );

    if (picked != null && picked != _selectedDate) {
      setState(() {
        _selectedDate = picked;
        _dateController.text = controller.dateFormatter.format(_selectedDate);
        _bulanTahun = _generateBulanTahun(_selectedDate);
        _bulanTahunController.text = _bulanTahun;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(_isEdit ? 'Edit Pengeluaran' : 'Tambah Pengeluaran'),
        centerTitle: false,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () {
            // Kembali tanpa mengirim hasil perubahan
            Get.back(result: false);
          },
        ),
      ),
      body: Obx(() {
        return Container(
          color: Colors.grey.shade50,
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20.0),
            child: FormBuilder(
              key: _formKey,
              initialValue: {
                'keterangan': _isEdit ? widget.expense!.keterangan : '',
                'jenis': _isEdit ? widget.expense!.jenis : '',
              },
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Page Info
                  _buildInfoCard(context),
                  const SizedBox(height: 20),

                  // Form Card
                  Card(
                    margin: EdgeInsets.zero,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                      side: BorderSide(
                        color: theme.colorScheme.outline.withOpacity(0.2),
                      ),
                    ),
                    color: Colors.white,
                    child: Padding(
                      padding: const EdgeInsets.all(20.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Detail Pengeluaran',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: theme.colorScheme.primary,
                            ),
                          ),
                          const SizedBox(height: 20),

                          // Date Field (with picker)
                          _buildFormField(
                            context: context,
                            label: 'Tanggal',
                            hintText: 'dd/mm/yyyy',
                            icon: Icons.calendar_today_outlined,
                            child: FormBuilderTextField(
                              name: 'tanggal',
                              controller: _dateController,
                              decoration: const InputDecoration(
                                hintText: 'dd/mm/yyyy',
                                border: InputBorder.none,
                              ),
                              readOnly: true,
                              onTap: () => _selectDate(context),
                              validator: FormBuilderValidators.required(
                                errorText: 'Tanggal wajib diisi',
                              ),
                            ),
                          ),
                          const SizedBox(height: 16),

                          // Bulan Tahun Field (auto-generated from date)
                          _buildFormField(
                            context: context,
                            label: 'Bulan Tahun',
                            icon: Icons.calendar_month_outlined,
                            child: FormBuilderTextField(
                              name: 'bulanTahun',
                              controller: _bulanTahunController,
                              decoration: const InputDecoration(
                                border: InputBorder.none,
                              ),
                              readOnly: true,
                              style: TextStyle(
                                color: theme.colorScheme.onSurface.withOpacity(
                                  0.7,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 16),

                          // Description Field
                          _buildFormField(
                            context: context,
                            label: 'Keterangan',
                            hintText: 'Masukkan keterangan pengeluaran',
                            icon: Icons.description_outlined,
                            child: FormBuilderTextField(
                              name: 'keterangan',
                              decoration: const InputDecoration(
                                hintText: 'Masukkan keterangan pengeluaran',
                                border: InputBorder.none,
                              ),
                              validator: FormBuilderValidators.required(
                                errorText: 'Keterangan wajib diisi',
                              ),
                            ),
                          ),
                          const SizedBox(height: 16),

                          // Category Field (Dropdown)
                          _buildFormField(
                            context: context,
                            label: 'Jenis Pengeluaran',
                            hintText: 'Pilih jenis pengeluaran',
                            icon: Icons.category_outlined,
                            child: FormBuilderDropdown<String>(
                              name: 'jenis',
                              decoration: const InputDecoration(
                                hintText: 'Pilih jenis pengeluaran',
                                border: InputBorder.none,
                              ),
                              items: controller.categories
                                  .map(
                                    (category) => DropdownMenuItem(
                                      value: category,
                                      child: Text(category),
                                    ),
                                  )
                                  .toList(),
                              validator: FormBuilderValidators.required(
                                errorText: 'Jenis pengeluaran wajib diisi',
                              ),
                            ),
                          ),
                          const SizedBox(height: 16),

                          // Amount Field
                          _buildFormField(
                            context: context,
                            label: 'Jumlah (Rp)',
                            hintText: 'Masukkan jumlah pengeluaran',
                            icon: Icons.payments_outlined,
                            child: FormBuilderTextField(
                              name: 'jumlah',
                              controller: _amountController,
                              decoration: const InputDecoration(
                                hintText: 'Masukkan jumlah pengeluaran',
                                border: InputBorder.none,
                              ),
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                    decimal: true,
                                  ),
                              inputFormatters: [
                                FilteringTextInputFormatter.digitsOnly,
                              ],
                              validator: FormBuilderValidators.compose([
                                FormBuilderValidators.required(
                                  errorText: 'Jumlah wajib diisi',
                                ),
                                FormBuilderValidators.numeric(
                                  errorText: 'Jumlah harus berupa angka',
                                ),
                                FormBuilderValidators.min(
                                  1,
                                  errorText: 'Jumlah minimal Rp 1',
                                ),
                              ]),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 24),

                  // Submit button
                  Obx(
                    () => ElevatedButton(
                      onPressed: _isSubmitting.value ? null : _submitForm,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: theme.colorScheme.secondary,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        disabledBackgroundColor: theme.colorScheme.secondary
                            .withOpacity(0.6),
                        disabledForegroundColor: Colors.white.withOpacity(0.8),
                      ),
                      child: _isSubmitting.value
                          ? Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                    color: Colors.white,
                                    strokeWidth: 2.5,
                                  ),
                                ),
                                SizedBox(width: 12),
                                Text(
                                  _isEdit ? 'Menyimpan...' : 'Menambahkan...',
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            )
                          : Text(
                              _isEdit
                                  ? 'Update Pengeluaran'
                                  : 'Simpan Pengeluaran',
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      }),
    );
  }

  Widget _buildInfoCard(BuildContext context) {
    final theme = Theme.of(context);

    return Card(
      margin: EdgeInsets.zero,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: theme.colorScheme.outline.withOpacity(0.2)),
      ),
      color: theme.colorScheme.primary,
      child: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.2),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                _isEdit ? Icons.edit_document : Icons.add_circle_outline,
                color: Colors.white,
                size: 30,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _isEdit ? 'Edit Pengeluaran' : 'Tambah Pengeluaran',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _isEdit
                        ? 'Perbarui informasi pengeluaran yang ada'
                        : 'Isi formulir untuk menambahkan pengeluaran baru',
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.white.withOpacity(0.8),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFormField({
    required BuildContext context,
    required String label,
    String? hintText,
    required IconData icon,
    required Widget child,
  }) {
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w500,
            color: theme.colorScheme.onSurface.withOpacity(0.7),
          ),
        ),
        const SizedBox(height: 8),
        Container(
          decoration: BoxDecoration(
            color: theme.colorScheme.surface,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: theme.colorScheme.outline.withOpacity(0.2),
            ),
          ),
          child: Row(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Icon(icon, size: 20, color: theme.colorScheme.primary),
              ),
              Expanded(child: child),
            ],
          ),
        ),
      ],
    );
  }

  void _submitForm() async {
    if (_formKey.currentState?.saveAndValidate() ?? false) {
      try {
        _isSubmitting.value = true;
        final formData = _formKey.currentState!.value;

        final expense = Expense(
          id: _isEdit ? widget.expense!.id : null,
          bulanTahun: _bulanTahunController.text,
          tanggal: _selectedDate,
          keterangan: formData['keterangan'],
          jenis: formData['jenis'],
          jumlah: double.parse(_amountController.text),
        );

        bool success = false;

        if (_isEdit && expense.id != null) {
          success = await controller.updateExpense(expense.id!, expense);
        } else {
          success = await controller.createExpense(expense);
        }

        if (success) {
          // Gunakan navigasi direct untuk kembali ke halaman sebelumnya
          Navigator.of(context).pop(true);

          // Tampilkan notifikasi sukses setelah navigasi
          WidgetsBinding.instance.addPostFrameCallback((_) {
            Get.snackbar(
              _isEdit ? 'Berhasil Diperbarui' : 'Berhasil Ditambahkan',
              _isEdit
                  ? 'Pengeluaran berhasil diperbarui'
                  : 'Pengeluaran baru berhasil ditambahkan',
              snackPosition: SnackPosition.BOTTOM,
              backgroundColor: Colors.green,
              colorText: Colors.white,
              duration: const Duration(seconds: 2),
              margin: const EdgeInsets.fromLTRB(10, 0, 10, 20),
            );
          });
        } else {
          // Tampilkan notifikasi gagal
          Get.snackbar(
            'Gagal',
            _isEdit
                ? 'Gagal memperbarui pengeluaran'
                : 'Gagal menambahkan pengeluaran',
            snackPosition: SnackPosition.BOTTOM,
            backgroundColor: Colors.red,
            colorText: Colors.white,
            duration: const Duration(seconds: 2),
            margin: const EdgeInsets.fromLTRB(10, 0, 10, 20),
          );
        }
      } finally {
        _isSubmitting.value = false;
      }
    }
  }
}
