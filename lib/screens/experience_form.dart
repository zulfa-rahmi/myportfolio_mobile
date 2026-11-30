import 'package:material_ui/material_ui.dart';
import 'package:myportofolio_mobile/models/experience.dart';
import 'package:myportofolio_mobile/services/api_client.dart';
import 'package:myportofolio_mobile/services/auth_state.dart';
import 'package:myportofolio_mobile/widgets/auth_guard.dart';
import 'package:myportofolio_mobile/widgets/left_drawer.dart';
import 'package:provider/provider.dart';

/// Halaman formulir untuk menambahkan Pengalaman ke portofolio.
///
/// Field mengikuti model `Experience` pada backend: posisi (title),
/// organisasi, kategori, tanggal mulai, tanggal selesai (atau masih
/// berlangsung), deskripsi, dan tautan thumbnail.
///
/// Saat Simpan ditekan dengan input valid, data dikirim lewat
/// `POST /api/v1/experiences/` memakai token pada [AuthState]. Halaman ini
/// pop dengan nilai `true` setelah berhasil agar daftar dapat disegarkan.
class ExperienceFormPage extends StatefulWidget {
  const ExperienceFormPage({super.key});

  @override
  State<ExperienceFormPage> createState() => _ExperienceFormPageState();
}

class _ExperienceFormPageState extends State<ExperienceFormPage> {
  static const int _maxTitleLength = 100;
  static const int _minDescriptionLength = 10;
  static const int _maxDescriptionLength = 500;

  /// Kunci = nilai yang diterima server (`EXPERIENCE_CHOICES`),
  /// nilai = label yang ditampilkan pada dropdown.
  static const Map<String, String> _categories = {
    'organization': 'Organisasi',
    'internship': 'Magang',
    'research': 'Riset',
    'volunteer': 'Relawan',
    'part-time': 'Paruh Waktu',
    'full-time': 'Penuh Waktu',
    'freelance': 'Freelance',
  };
  static const String _defaultCategory = 'organization';

  final _formKey = GlobalKey<FormState>();
  final _endDateKey = GlobalKey<FormFieldState<DateTime>>();

  final _positionController = TextEditingController();
  final _organizationController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _linkController = TextEditingController();

  String _category = _defaultCategory;
  DateTime? _startDate;
  DateTime? _endDate;
  bool _isCurrent = false;
  bool _isSubmitting = false;

  @override
  void dispose() {
    _positionController.dispose();
    _organizationController.dispose();
    _descriptionController.dispose();
    _linkController.dispose();
    super.dispose();
  }

  // ---------------------------------------------------------------------------
  // Helper
  // ---------------------------------------------------------------------------

  String _formatDate(DateTime date) {
    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');
    return '$day/$month/${date.year}';
  }

  /// Format `yyyy-MM-dd` yang diharapkan DRF `DateField`.
  String _apiDate(DateTime date) {
    final month = date.month.toString().padLeft(2, '0');
    final day = date.day.toString().padLeft(2, '0');
    return '${date.year}-$month-$day';
  }

  /// Validator untuk isian teks wajib: tidak boleh kosong/hanya spasi dan
  /// tidak boleh melebihi [maxLength].
  String? _validateRequiredText(String? value, String label, int maxLength) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) {
      return '$label tidak boleh kosong!';
    }
    if (text.length > maxLength) {
      return '$label maksimal $maxLength karakter!';
    }
    return null;
  }

  String? _validateDescription(String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) {
      return 'Deskripsi tidak boleh kosong!';
    }
    if (text.length < _minDescriptionLength) {
      return 'Deskripsi minimal $_minDescriptionLength karakter!';
    }
    if (text.length > _maxDescriptionLength) {
      return 'Deskripsi maksimal $_maxDescriptionLength karakter!';
    }
    return null;
  }

  /// Tautan bersifat opsional, tetapi jika diisi harus berupa URL http/https.
  String? _validateLink(String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) {
      return null;
    }
    final uri = Uri.tryParse(text);
    final isValid =
        uri != null &&
        (uri.scheme == 'http' || uri.scheme == 'https') &&
        uri.host.contains('.');
    if (!isValid) {
      return 'URL tidak valid! Contoh: https://github.com/username';
    }
    return null;
  }

  Future<void> _pickDate({
    required DateTime? current,
    required DateTime firstDate,
    required ValueChanged<DateTime> onPicked,
    required FormFieldState<DateTime> fieldState,
  }) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: current ?? DateTime.now(),
      firstDate: firstDate,
      lastDate: DateTime(2035),
    );
    if (!mounted || picked == null) {
      return;
    }
    setState(() => onPicked(picked));
    fieldState.didChange(picked);
  }

  // ---------------------------------------------------------------------------
  // Submit
  // ---------------------------------------------------------------------------

  Future<void> _saveExperience() async {
    // Request hanya dikirim jika seluruh input lolos validasi.
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() => _isSubmitting = true);

    try {
      // Pengiriman memerlukan login; jika sesi hilang, minta login dulu.
      final loggedIn = await ensureLoggedIn(context);
      if (!mounted || !loggedIn) return;

      final token = context.read<AuthState>().token;
      if (token == null) return;

      final link = _linkController.text.trim();
      final experience = Experience(
        title: _positionController.text.trim(),
        organization: _organizationController.text.trim(),
        description: _descriptionController.text.trim(),
        category: _category,
        thumbnail: link.isEmpty ? null : link,
        startedAt: _apiDate(_startDate!),
        endedAt: _isCurrent ? null : _apiDate(_endDate!),
        isCurrent: _isCurrent,
      );

      final created = await context.read<ApiClient>().createExperience(
        experience,
        token: token,
      );

      if (!mounted) return;

      await _showSuccessDialog(created);

      if (!mounted) return;
      Navigator.pop(context, true);
    } on ApiException catch (e) {
      if (!mounted) return;

      if (e.statusCode == 401) {
        await handleUnauthorized(context);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Gagal menyimpan: ${e.displayMessage}'),
            duration: const Duration(seconds: 10),
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Terjadi kesalahan: $e')));
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  Future<void> _showSuccessDialog(Experience created) {
    final thumbnail = created.thumbnail ?? '';

    return showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Pengalaman berhasil ditambahkan!'),
          content: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                _buildSummaryRow('Posisi', created.title),
                _buildSummaryRow('Organisasi', created.organization),
                _buildSummaryRow('Kategori', created.categoryLabel),
                _buildSummaryRow('Periode', created.periodLabel),
                _buildSummaryRow('Deskripsi', created.description),
                _buildSummaryRow('Tautan', thumbnail.isEmpty ? '-' : thumbnail),
              ],
            ),
          ),
          actions: [
            TextButton(
              child: const Text('Tutup'),
              onPressed: () => Navigator.pop(dialogContext),
            ),
          ],
        );
      },
    );
  }

  // ---------------------------------------------------------------------------
  // Widget builder
  // ---------------------------------------------------------------------------

  Widget _buildSummaryRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(fontWeight: FontWeight.bold)),
          Text(value),
        ],
      ),
    );
  }

  InputDecoration _decoration({
    required String label,
    String? hint,
    IconData? icon,
  }) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      prefixIcon: icon == null ? null : Icon(icon),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(5.0)),
    );
  }

  Widget _buildDateField({
    required String label,
    required DateTime? value,
    required String? Function(DateTime?) validator,
    required VoidCallback? Function(FormFieldState<DateTime>) onTapBuilder,
    Key? fieldKey,
    bool enabled = true,
    String? disabledText,
  }) {
    return FormField<DateTime>(
      key: fieldKey,
      validator: validator,
      builder: (state) {
        final text = !enabled
            ? (disabledText ?? '-')
            : (value == null ? 'Pilih tanggal' : _formatDate(value));
        return InkWell(
          onTap: enabled ? onTapBuilder(state) : null,
          child: InputDecorator(
            decoration: _decoration(
              label: label,
              icon: Icons.calendar_today,
            ).copyWith(errorText: state.errorText, enabled: enabled),
            child: Text(text),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Center(child: Text('Add Experience Form')),
        backgroundColor: Colors.indigo,
        foregroundColor: Colors.white,
      ),
      drawer: const LeftDrawer(),
      // SingleChildScrollView menjaga seluruh field dan tombol Simpan tetap
      // dapat dijangkau pada layar sempit maupun saat papan ketik tampil.
      body: Form(
        key: _formKey,
        child: SingleChildScrollView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: const EdgeInsets.all(8.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // === Posisi ===
              Padding(
                padding: const EdgeInsets.all(8.0),
                child: TextFormField(
                  controller: _positionController,
                  textInputAction: TextInputAction.next,
                  decoration: _decoration(
                    label: 'Posisi / Peran',
                    hint: 'Contoh: Staff Business Development',
                    icon: Icons.badge_outlined,
                  ),
                  validator: (value) =>
                      _validateRequiredText(value, 'Posisi', _maxTitleLength),
                ),
              ),

              // === Organisasi ===
              Padding(
                padding: const EdgeInsets.all(8.0),
                child: TextFormField(
                  controller: _organizationController,
                  textInputAction: TextInputAction.next,
                  decoration: _decoration(
                    label: 'Organisasi / Perusahaan',
                    hint: 'Contoh: Open House Fasilkom UI',
                    icon: Icons.business_outlined,
                  ),
                  validator: (value) => _validateRequiredText(
                    value,
                    'Organisasi',
                    _maxTitleLength,
                  ),
                ),
              ),

              // === Kategori ===
              Padding(
                padding: const EdgeInsets.all(8.0),
                child: DropdownButtonFormField<String>(
                  decoration: _decoration(
                    label: 'Kategori Pengalaman',
                    icon: Icons.category_outlined,
                  ),
                  initialValue: _category,
                  items: _categories.entries
                      .map(
                        (entry) => DropdownMenuItem(
                          value: entry.key,
                          child: Text(entry.value),
                        ),
                      )
                      .toList(),
                  onChanged: (String? newValue) {
                    if (newValue == null) return;
                    setState(() => _category = newValue);
                  },
                ),
              ),

              // === Tanggal Mulai ===
              Padding(
                padding: const EdgeInsets.all(8.0),
                child: _buildDateField(
                  label: 'Tanggal Mulai',
                  value: _startDate,
                  validator: (_) => _startDate == null
                      ? 'Tanggal mulai wajib dipilih!'
                      : null,
                  onTapBuilder: (state) =>
                      () => _pickDate(
                        current: _startDate,
                        firstDate: DateTime(2015),
                        onPicked: (d) => _startDate = d,
                        fieldState: state,
                      ),
                ),
              ),

              // === Masih berlangsung ===
              SwitchListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 16.0),
                title: const Text('Masih berlangsung'),
                value: _isCurrent,
                onChanged: (bool value) {
                  setState(() {
                    _isCurrent = value;
                    _endDate = null;
                  });
                  _endDateKey.currentState?.reset();
                },
              ),

              // === Tanggal Selesai ===
              Padding(
                padding: const EdgeInsets.all(8.0),
                child: _buildDateField(
                  fieldKey: _endDateKey,
                  label: 'Tanggal Selesai',
                  value: _endDate,
                  enabled: !_isCurrent,
                  disabledText: 'Masih berlangsung',
                  validator: (_) {
                    if (_isCurrent) {
                      return null;
                    }
                    if (_endDate == null) {
                      return 'Tanggal selesai wajib dipilih!';
                    }
                    if (_startDate != null && _endDate!.isBefore(_startDate!)) {
                      return 'Tanggal selesai tidak boleh sebelum tanggal mulai!';
                    }
                    return null;
                  },
                  onTapBuilder: (state) =>
                      () => _pickDate(
                        current: _endDate ?? _startDate,
                        firstDate: _startDate ?? DateTime(2015),
                        onPicked: (d) => _endDate = d,
                        fieldState: state,
                      ),
                ),
              ),

              // === Deskripsi ===
              Padding(
                padding: const EdgeInsets.all(8.0),
                child: TextFormField(
                  controller: _descriptionController,
                  maxLines: 5,
                  maxLength: _maxDescriptionLength,
                  keyboardType: TextInputType.multiline,
                  decoration: _decoration(
                    label: 'Deskripsi',
                    hint: 'Ceritakan tanggung jawab dan pencapaianmu',
                  ).copyWith(alignLabelWithHint: true),
                  validator: _validateDescription,
                ),
              ),

              // === Tautan thumbnail ===
              Padding(
                padding: const EdgeInsets.all(8.0),
                child: TextFormField(
                  controller: _linkController,
                  keyboardType: TextInputType.url,
                  decoration: _decoration(
                    label: 'Tautan Thumbnail (opsional)',
                    hint: 'https://...',
                    icon: Icons.link,
                  ),
                  validator: _validateLink,
                ),
              ),

              // === Tombol Simpan ===
              Align(
                alignment: Alignment.bottomCenter,
                child: Padding(
                  padding: const EdgeInsets.all(8.0),
                  child: ElevatedButton(
                    style: ButtonStyle(
                      backgroundColor: WidgetStateProperty.all(Colors.indigo),
                    ),
                    onPressed: _isSubmitting ? null : _saveExperience,
                    child: _isSubmitting
                        ? const SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Text(
                            'Simpan',
                            style: TextStyle(color: Colors.white),
                          ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
