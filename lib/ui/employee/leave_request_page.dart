import 'dart:io';
import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:intl/intl.dart';
import 'package:file_picker/file_picker.dart';

class LeaveRequestPage extends StatefulWidget {
  // ✅ TAMBAHAN BARU: Parameter untuk menerima data kegiatan dari halaman sebelumnya
  final Map<String, dynamic>? initialActivity;

  const LeaveRequestPage({super.key, this.initialActivity});

  @override
  State<LeaveRequestPage> createState() => _LeaveRequestPageState();
}

class _LeaveRequestPageState extends State<LeaveRequestPage> {
  final SupabaseClient _supabase = Supabase.instance.client;

  final _reasonController = TextEditingController();

  DateTime _startDate = DateTime.now();
  DateTime _endDate = DateTime.now();
  String _leaveType = 'Izin';
  bool _isSubmitting = false;

  File? _selectedFile;
  String? _fileName;

  List<Map<String, dynamic>> _availableActivities = [];
  String? _selectedActivityId;
  Map<String, dynamic>? _selectedActivityData;
  bool _isLoadingActivities = true;

  final Color _emeraldPrimary = const Color(0xFF2D5A27);

  @override
  void initState() {
    super.initState();

    // ✅ TAMBAHAN BARU: LOGIKA PRE-SELECT (KUNCI OTOMATIS)
    if (widget.initialActivity != null) {
      final act = widget.initialActivity!;
      _selectedActivityId = act['id'].toString();
      _selectedActivityData = act;

      // Otomatis set tanggal sesuai kegiatan yang dioper
      _startDate = DateTime.parse(act['start_time']);
      // Cek apakah end_time null, jika ya pakai start_time
      _endDate = act['end_time'] != null
          ? DateTime.parse(act['end_time'])
          : DateTime.parse(act['start_time']);
    }

    _fetchActivities(); // Tetap ambil daftar kegiatan lain untuk jaga-jaga jika user membatalkan (klik X)
  }

  // 1. AMBIL DATA KEGIATAN (Backup List)
  Future<void> _fetchActivities() async {
    try {
      final user = _supabase.auth.currentUser;
      if (user == null) return;

      final profile = await _supabase
          .from('user_profiles')
          .select('group_id')
          .eq('id', user.id)
          .single();

      final response = await _supabase
          .from('activities')
          .select('id, title, start_time, end_time')
          .eq('group_id', profile['group_id'])
          .order('start_time', ascending: false)
          .limit(20);

      if (mounted) {
        setState(() {
          _availableActivities = List<Map<String, dynamic>>.from(response);
          _isLoadingActivities = false;
        });
      }
    } catch (e) {
      debugPrint("Error fetching activities: $e");
      if (mounted) setState(() => _isLoadingActivities = false);
    }
  }

  // 2. PILIH FILE
  Future<void> _pickFile() async {
    // 1. LOGIKA IZIN SEDERHANA (Tanpa Device Info)

    // Coba minta izin Photos (Android 13+)
    var statusPhotos = await Permission.photos.status;
    if (statusPhotos.isDenied) {
      statusPhotos = await Permission.photos.request();
    }

    // Coba minta izin Storage (Android <13)
    var statusStorage = await Permission.storage.status;
    if (statusStorage.isDenied) {
      statusStorage = await Permission.storage.request();
    }

    // Jika salah satu diizinkan, maka lanjut
    if (statusPhotos.isGranted || statusStorage.isGranted) {}

    // Khusus Android 13 ke atas kadang Permission.photos cukup,
    // tapi kalau gagal kita bisa coba abaikan dan langsung panggil FilePicker
    // (karena FilePicker sistem modern seringkali tidak butuh izin runtime)

    // 2. EKSEKUSI PICK FILE
    try {
      await FilePicker.platform.clearTemporaryFiles();

      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['jpg', 'png', 'jpeg', 'pdf'],
      );

      if (result != null && result.files.single.path != null) {
        setState(() {
          _selectedFile = File(result.files.single.path!);
          _fileName = result.files.single.name;
        });
      }
    } catch (e) {
      debugPrint("Gagal ambil file: $e");

      // Jika errornya spesifik permission, arahkan user ke settings
      if (e.toString().contains('read_external_storage')) {
        _showSnackBar(
          "Izin ditolak. Mohon izinkan akses Foto/Media di Pengaturan.",
          Colors.red,
        );
        await openAppSettings();
      } else {
        _showSnackBar("Gagal mengambil file. Coba lagi.", Colors.red);
      }
    }
  }

  // 3. KIRIM DATA
  Future<void> _submitLeave() async {
    if (_selectedActivityId == null) {
      _showSnackBar("Harap pilih kegiatan yang dituju!", Colors.orange);
      return;
    }
    if (_reasonController.text.trim().isEmpty) {
      _showSnackBar("Alasan izin wajib diisi", Colors.orange);
      return;
    }

    setState(() => _isSubmitting = true);

    try {
      final user = _supabase.auth.currentUser;
      if (user == null) return;

      String? fileUrl;
      if (_selectedFile != null) {
        final fileExt = _selectedFile!.path.split('.').last;
        final fileName =
            '${user.id}_${DateTime.now().millisecondsSinceEpoch}.$fileExt';

        await _supabase.storage
            .from('leaves')
            .upload(
              fileName,
              _selectedFile!,
              fileOptions: const FileOptions(
                contentType: 'application/octet-stream',
                upsert: true,
              ),
            );

        fileUrl = _supabase.storage.from('leaves').getPublicUrl(fileName);
      }

      final profile = await _supabase
          .from('user_profiles')
          .select('group_id, team_id, sub_team_id')
          .eq('id', user.id)
          .single();

      await _supabase.from('leave_requests').insert({
        'user_id': user.id,
        'group_id': profile['group_id'],
        'team_id': profile['team_id'],
        'sub_team_id': profile['sub_team_id'],
        'activity_id': int.parse(_selectedActivityId!),
        'leave_type': _leaveType,
        'reason': _reasonController.text.trim(),
        'start_date': _startDate.toIso8601String(),
        'end_date': _endDate.toIso8601String(),
        'status': 'pending',
        'attachment_url': fileUrl,
      });

      if (mounted) _showSuccessDialog();
    } catch (e) {
      _showSnackBar("Gagal mengirim: $e", Colors.redAccent);
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text(
          "Pengajuan Izin",
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildSectionLabel("Pilih Kegiatan"),
            _buildActivitySelector(), // Widget Selector Cerdas
            const SizedBox(height: 24),

            _buildSectionLabel("Jenis Pengajuan"),
            _buildTypeDropdown(),
            const SizedBox(height: 24),

            _buildSectionLabel("Tanggal (Otomatis Sesuai Kegiatan)"),
            _buildDateRangePicker(),
            const SizedBox(height: 24),

            _buildSectionLabel("Lampiran Bukti (Opsional/Wajib jika Sakit)"),
            _buildFilePicker(),
            const SizedBox(height: 24),

            _buildSectionLabel("Alasan"),
            _buildReasonField(),
            const SizedBox(height: 40),

            _buildSubmitButton(),
          ],
        ),
      ),
    );
  }

  Widget _buildActivitySelector() {
    // KONDISI 1: SUDAH TERPILIH (Baik dari Halaman Sebelumnya atau Dipilih Manual)
    if (_selectedActivityId != null && _selectedActivityData != null) {
      final act = _selectedActivityData!;
      final dateStr = DateFormat(
        'dd MMM yyyy, HH:mm',
      ).format(DateTime.parse(act['start_time']));

      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.green[50],
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: _emeraldPrimary),
        ),
        child: Row(
          children: [
            const Icon(Icons.lock_clock_rounded, color: Colors.green, size: 28),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    act['title'],
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    dateStr,
                    style: TextStyle(
                      color: Colors.green[800],
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
            IconButton(
              onPressed: () {
                setState(() {
                  _selectedActivityId = null;
                  _selectedActivityData = null;
                  _startDate = DateTime.now();
                  _endDate = DateTime.now();
                });
              },
              icon: const Icon(Icons.close, color: Colors.red),
              tooltip: "Ganti Kegiatan",
            ),
          ],
        ),
      );
    }

    if (_isLoadingActivities)
      return const LinearProgressIndicator(minHeight: 2);

    if (_availableActivities.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.orange[50],
          borderRadius: BorderRadius.circular(12),
        ),
        child: const Text(
          "Tidak ada kegiatan aktif.",
          style: TextStyle(color: Colors.orange),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        border: Border.all(color: Colors.grey[300]!),
        borderRadius: BorderRadius.circular(12),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: null,
          hint: const Text("Pilih kegiatan yang ditinggalkan"),
          isExpanded: true,
          items: _availableActivities.map((activity) {
            final dateStr = DateFormat(
              'dd/MM HH:mm',
            ).format(DateTime.parse(activity['start_time']));
            return DropdownMenuItem<String>(
              value: activity['id'].toString(),
              child: Text(
                "${activity['title']} ($dateStr)",
                overflow: TextOverflow.ellipsis,
              ),
            );
          }).toList(),
          onChanged: (val) {
            if (val == null) return;
            final selected = _availableActivities.firstWhere(
              (e) => e['id'].toString() == val,
            );
            setState(() {
              _selectedActivityId = val;
              _selectedActivityData = selected;
              _startDate = DateTime.parse(selected['start_time']);
              _endDate = DateTime.parse(
                selected['end_time'] ?? selected['start_time'],
              );
            });
          },
        ),
      ),
    );
  }

  // --- WIDGET HELPER LAINNYA ---
  Widget _buildDateRangePicker() {
    bool isLocked = _selectedActivityId != null;
    return Row(
      children: [
        Expanded(
          child: InkWell(
            onTap: isLocked
                ? null
                : () async {
                    final d = await showDatePicker(
                      context: context,
                      initialDate: _startDate,
                      firstDate: DateTime(2020),
                      lastDate: DateTime(2030),
                    );
                    if (d != null) setState(() => _startDate = d);
                  },
            child: _dateBox("Mulai", _startDate, isLocked),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: InkWell(
            onTap: isLocked
                ? null
                : () async {
                    final d = await showDatePicker(
                      context: context,
                      initialDate: _endDate,
                      firstDate: _startDate,
                      lastDate: DateTime(2030),
                    );
                    if (d != null) setState(() => _endDate = d);
                  },
            child: _dateBox("Selesai", _endDate, isLocked),
          ),
        ),
      ],
    );
  }

  Widget _dateBox(String label, DateTime date, bool isLocked) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isLocked ? Colors.grey[200] : Colors.white,
        border: Border.all(color: Colors.grey[300]!),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                label,
                style: const TextStyle(fontSize: 10, color: Colors.grey),
              ),
              if (isLocked)
                const Icon(Icons.lock, size: 12, color: Colors.grey),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            DateFormat('dd MMM yyyy').format(date),
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: isLocked ? Colors.grey[700] : Colors.black,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionLabel(String l) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Text(l, style: const TextStyle(fontWeight: FontWeight.bold)),
  );
  Widget _buildTypeDropdown() => Container(
    padding: const EdgeInsets.symmetric(horizontal: 16),
    decoration: BoxDecoration(
      border: Border.all(color: Colors.grey[300]!),
      borderRadius: BorderRadius.circular(12),
    ),
    child: DropdownButtonHideUnderline(
      child: DropdownButton<String>(
        value: _leaveType,
        isExpanded: true,
        items: [
          'Izin',
          'Sakit',
          'Cuti',
        ].map((t) => DropdownMenuItem(value: t, child: Text(t))).toList(),
        onChanged: (v) => setState(() => _leaveType = v!),
      ),
    ),
  );
  Widget _buildFilePicker() => InkWell(
    onTap: _pickFile,
    borderRadius: BorderRadius.circular(12),
    child: Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 16),
      decoration: BoxDecoration(
        color: Colors.grey[50],
        border: Border.all(color: Colors.grey[300]!),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(
            _selectedFile == null
                ? Icons.cloud_upload_outlined
                : Icons.check_circle,
            color: _selectedFile == null ? Colors.grey : _emeraldPrimary,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              _fileName ?? "Klik untuk unggah file (PDF/JPG)",
              style: TextStyle(
                color: _selectedFile == null ? Colors.grey[600] : Colors.black,
                fontWeight: _selectedFile == null
                    ? FontWeight.normal
                    : FontWeight.bold,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          if (_selectedFile != null)
            IconButton(
              icon: const Icon(Icons.close, color: Colors.red),
              onPressed: () => setState(() {
                _selectedFile = null;
                _fileName = null;
              }),
            ),
        ],
      ),
    ),
  );
  Widget _buildReasonField() => TextField(
    controller: _reasonController,
    maxLines: 4,
    decoration: InputDecoration(
      hintText: "Jelaskan alasan...",
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
    ),
  );
  Widget _buildSubmitButton() => SizedBox(
    width: double.infinity,
    height: 55,
    child: ElevatedButton(
      onPressed: _isSubmitting ? null : _submitLeave,
      style: ElevatedButton.styleFrom(
        backgroundColor: _emeraldPrimary,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      child: _isSubmitting
          ? const CircularProgressIndicator(color: Colors.white)
          : const Text(
              "KIRIM PENGAJUAN",
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
            ),
    ),
  );
  void _showSuccessDialog() => showDialog(
    context: context,
    barrierDismissible: false,
    builder: (context) => AlertDialog(
      title: const Text("Berhasil"),
      content: const Text("Terkirim"),
      actions: [
        TextButton(
          onPressed: () =>
              Navigator.popUntil(context, (route) => route.isFirst),
          child: const Text("OK"),
        ),
      ],
    ),
  );
  void _showSnackBar(String m, Color c) => ScaffoldMessenger.of(
    context,
  ).showSnackBar(SnackBar(content: Text(m), backgroundColor: c));
}
