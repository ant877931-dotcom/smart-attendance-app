import 'package:flutter/material.dart';
import 'package:smart_attendance/core/services/attendance_service.dart';
import 'package:intl/intl.dart';

class ActivityPage extends StatefulWidget {
  const ActivityPage({super.key});

  @override
  State<ActivityPage> createState() => _ActivityPageState();
}

class _ActivityPageState extends State<ActivityPage> {
  final AttendanceService _service = AttendanceService();
  final _nameController = TextEditingController();
  final _valueController = TextEditingController();

  List<Map<String, dynamic>> _activities = [];
  bool _isLoading = true;
  final Color _emeraldPrimary = const Color(0xFF2D5A27);

  @override
  void initState() {
    super.initState();
    _loadActivities();
  }

  Future<void> _loadActivities() async {
    setState(() => _isLoading = true);
    final data = await _service.fetchActivities();
    if (mounted) {
      setState(() {
        _activities = data;
        _isLoading = false;
      });
    }
  }

  Future<void> _addActivity() async {
    final name = _nameController.text.trim();
    final valueStr = _valueController.text.trim();

    if (name.isEmpty || valueStr.isEmpty) return;
    final value = double.tryParse(valueStr) ?? 0.0;

    await _service.addActivity(name, value);

    _nameController.clear();
    _valueController.clear();
    if (mounted) Navigator.pop(context);
    _loadActivities();
  }

  Future<void> _deleteActivity(String id) async {
    // Tambahkan dialog konfirmasi sederhana
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: const Text("Hapus Catatan?"),
        content: const Text("Data yang dihapus tidak dapat dikembalikan."),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text("Batal"),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text("Hapus", style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirm == true) {
      await _service.deleteActivity(id);
      _loadActivities();
    }
  }

  void _showAddDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: const Text(
          "Tambah Capaian",
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildDialogField(
              controller: _nameController,
              label: "Nama Aktivitas",
              icon: Icons.edit_note_rounded,
            ),
            const SizedBox(height: 16),
            _buildDialogField(
              controller: _valueController,
              label: "Nilai / Angka",
              icon: Icons.analytics_outlined,
              isNumber: true,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Batal"),
          ),
          ElevatedButton(
            onPressed: _addActivity,
            style: ElevatedButton.styleFrom(
              backgroundColor: _emeraldPrimary,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: const Text("Simpan", style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  Widget _buildDialogField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    bool isNumber = false,
  }) {
    return TextField(
      controller: controller,
      keyboardType: isNumber ? TextInputType.number : TextInputType.text,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon, color: _emeraldPrimary),
        filled: true,
        fillColor: Colors.grey[100],
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide.none,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFBFBFB),
      appBar: AppBar(
        title: const Text(
          "Capaian Kerja",
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: Colors.white,
        foregroundColor: _emeraldPrimary,
        elevation: 0,
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _showAddDialog,
        backgroundColor: _emeraldPrimary,
        elevation: 4,
        child: const Icon(Icons.add, color: Colors.white, size: 30),
      ),
      body: _isLoading
          ? Center(child: CircularProgressIndicator(color: _emeraldPrimary))
          : _activities.isEmpty
          ? _buildEmptyState()
          : RefreshIndicator(
              onRefresh: _loadActivities,
              child: ListView.builder(
                padding: const EdgeInsets.all(24),
                itemCount: _activities.length,
                itemBuilder: (context, index) {
                  final item = _activities[index];
                  final date = DateTime.parse(item['created_at']).toLocal();
                  return _buildActivityCard(item, date);
                },
              ),
            ),
    );
  }

  Widget _buildActivityCard(Map<String, dynamic> item, DateTime date) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.grey.withOpacity(0.1)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.03),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 20,
          vertical: 10,
        ),
        leading: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: _emeraldPrimary.withOpacity(0.1),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Icon(Icons.trending_up_rounded, color: _emeraldPrimary),
        ),
        title: Text(
          item['activity_name'],
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
        ),
        subtitle: Text(
          DateFormat('dd MMM yyyy, HH:mm').format(date),
          style: TextStyle(color: Colors.grey[500], fontSize: 12),
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              item['value'].toString(),
              style: TextStyle(
                fontSize: 20,
                color: _emeraldPrimary,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(width: 8),
            IconButton(
              icon: const Icon(
                Icons.delete_outline_rounded,
                color: Colors.redAccent,
                size: 22,
              ),
              onPressed: () => _deleteActivity(item['id'].toString()),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.insert_chart_outlined_rounded,
            size: 80,
            color: Colors.grey[300],
          ),
          const SizedBox(height: 16),
          Text(
            "Belum ada catatan capaian",
            style: TextStyle(
              color: Colors.grey[500],
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}
