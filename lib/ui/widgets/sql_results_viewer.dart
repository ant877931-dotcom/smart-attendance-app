import 'package:flutter/material.dart';

class SqlResultsViewer extends StatelessWidget {
  final List<Map<String, dynamic>> results;

  const SqlResultsViewer({super.key, required this.results});

  @override
  Widget build(BuildContext context) {
    // --- KONFIGURASI TEMA EMERALD ---
    final Color emeraldPrimary = const Color(0xFF2D5A27);
    final Color rowAccentColor = emeraldPrimary.withOpacity(0.04);
    final Color borderColor = Colors.grey.withOpacity(0.1);

    if (results.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(24),
        alignment: Alignment.center,
        child: Text(
          "Data tidak ditemukan.",
          style: TextStyle(
            color: Colors.grey[400],
            fontStyle: FontStyle.italic,
          ),
        ),
      );
    }

    final columns = results.first.keys.toList();

    return Container(
      margin: const EdgeInsets.symmetric(vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: borderColor),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.02),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minWidth: MediaQuery.of(context).size.width - 64,
            ),
            child: DataTable(
              // --- PERBAIKAN DI SINI ---
              headingRowColor: WidgetStateProperty.all(emeraldPrimary),
              headingRowHeight: 52, // Sebelumnya 'headingHeight' (Salah)
              dataRowMaxHeight: 60,
              dataRowMinHeight: 48,
              columnSpacing: 32,
              horizontalMargin: 20,

              headingTextStyle: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w900,
                fontSize: 12,
                letterSpacing: 1.0,
              ),

              dividerThickness: 0.5,
              showCheckboxColumn: false,

              columns: columns.map((col) {
                return DataColumn(
                  label: Text(col.toUpperCase().replaceAll('_', ' ')),
                );
              }).toList(),

              rows: results.asMap().entries.map((entry) {
                final index = entry.key;
                final row = entry.value;
                final isEven = index % 2 == 0;

                return DataRow(
                  color: WidgetStateProperty.resolveWith<Color?>((states) {
                    if (states.contains(WidgetState.pressed)) {
                      return emeraldPrimary.withOpacity(0.1);
                    }
                    return isEven ? Colors.white : rowAccentColor;
                  }),
                  cells: columns.map((col) {
                    final value = row[col];
                    return DataCell(
                      Text(
                        value != null ? value.toString() : '-',
                        style: const TextStyle(
                          color: Colors.black87,
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    );
                  }).toList(),
                );
              }).toList(),
            ),
          ),
        ),
      ),
    );
  }
}
