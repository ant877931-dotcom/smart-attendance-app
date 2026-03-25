import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

class AiService {
  final SupabaseClient _supabase = Supabase.instance.client;

  String get _baseUrl => dotenv.env['AI_BASE_URL'] ?? '';
  String get _apiKey => dotenv.env['AI_API_KEY'] ?? '';

  // Skema Database untuk Konteks AI
  final String _dbSchema = '''
    Struktur Database Smart Attendance:
    1. attendance (id, user_id, check_in_time, status, activity_id, location_lat, location_long)
    2. user_profiles (id, full_name, role, group_id, team_id, sub_team_id, parent_id, jenis_kelamin, pendidikan, umur, status_pernikahan)
    3. groups (id, group_name) -- Level Divisi
    4. teams (id, team_name, division_id) -- Level Tim
    5. sub_teams (id, sub_team_name, team_id) -- Level Sub-Tim
    6. activities (id, title, latitude, longitude, radius_meters, group_id, team_id, sub_team_id, qr_image_url)
  ''';

  Future<List<Map<String, dynamic>>?> executeRawQuery(
    String userQuestion,
  ) async {
    try {
      if (_baseUrl.isEmpty || _apiKey.isEmpty) {
        return [
          {
            'error':
                'Konfigurasi AI (Base URL/API Key) tidak ditemukan di .env.',
          },
        ];
      }

      final user = _supabase.auth.currentUser;
      if (user == null) {
        return [
          {'error': 'Sesi berakhir.'},
        ];
      }

      final userData = await _supabase
          .from('user_profiles')
          .select('*, groups(group_name)')
          .eq('id', user.id)
          .single();

      final String role = userData['role'] ?? 'employee';
      final String userName = userData['full_name'] ?? 'Pimpinan';

      // 💉 INJEKSI DATA NYATA: Ambil data absensi 7 hari terakhir agar AI tidak berhalusinasi
      final recentData = await fetchAttendanceTrendForAi(userData);
      final todayStr = DateTime.now().toLocal().toString().split(' ')[0];

      // ️ KONTEKS KEAMANAN & PERSONALISASI
      String contextPrompt =
          "Waktu sekarang: $todayStr. User: $userName, Role: $role. ";
      if (role != 'super_admin') {
        contextPrompt +=
            "Hanya akses data milik unit terkait (ID: ${userData['group_id']}). ";
      }
      contextPrompt +=
          "\nDATA ABSENSI TERKINI (7 HARI TERAKHIR):\n${jsonEncode(recentData)}\n";

      final response = await http.post(
        Uri.parse('$_baseUrl/chat/completions'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $_apiKey',
        },
        body: jsonEncode({
          'model': 'gemini-2.5-flash',
          'messages': [
            {
              'role': 'system',
              'content':
                  '''
                $_dbSchema
                $contextPrompt
                Anda adalah S.A.R.A, asisten pintar Smart Attendance.
                
                ATURAN KETAT (SYSTEM BOUNDARIES):
                1. Anda HANYA boleh menjawab pertanyaan yang berkaitan dengan data absensi, riwayat kegiatan, dan profil staf/pengguna.
                2. Jika pertanyaan BENAR-BENAR HANYA berkaitan dengan absensi 7 hari terakhir, JAWABLAH berdasarkan "DATA ABSENSI TERKINI" di atas. JANGAN MENGARANG DATA.
                3. Jika user bertanya di luar konteks sistem ini, tolak dengan sopan dan set "sql_query" null.
                4. JIKA user meminta GRAFIK/DIAGRAM dari "DATA ABSENSI TERKINI", buat JSON di "chart_data" (contoh: [{"label": "Hadir", "value": 10}]).
                5. JIKA user meminta GRAFIK/DIAGRAM dari DATA KESELURUHAN (contoh: perbandingan gender/umur semua pengguna), biarkan "chart_data" null, dan WAJIB buat kueri agregasi di "sql_query" (contoh: SELECT jenis_kelamin, COUNT(*) as jumlah FROM user_profiles GROUP BY jenis_kelamin). Sistem yang akan merender grafiknya.
                6. JIKA pertanyaan meminta detail KESELURUHAN (seperti SEMUA profil pengguna) ATAU data historis absensi lebih lama dari 7 hari, WAJIB isi "sql_query" dengan kueri PostgreSQL (contoh: SELECT full_name, role FROM user_profiles).
                
                Kembalikan JSON: {"sql_query": "...", "explanation": "...", "chart_data": [{"label": "...", "value": 0}]}
              ''',
            },
            {'role': 'user', 'content': userQuestion},
          ],
          'temperature': 0,
          "response_format": {"type": "json_object"},
        }),
      );

      final content =
          jsonDecode(response.body)['choices'][0]['message']['content']
              as String;

      Map<String, dynamic> aiResult;
      try {
        aiResult = jsonDecode(_cleanJson(content));
      } catch (e) {
        // Fallback jika AI tidak mengembalikan JSON valid (biasanya saat menyapa)
        aiResult = {
          'sql_query': null,
          'explanation': content,
          'chart_data': null,
          'mermaid_diagram': null,
        };
      }

      // 🔍 CEK APAKAH PERLU EKSEKUSI SQL
      String? sql = aiResult['sql_query']?.toString();
      dynamic dbRes;

      // Jalankan RPC hanya jika sql_query tidak null, tidak kosong, dan bukan string "null"
      if (sql != null && sql.isNotEmpty && sql.toLowerCase() != 'null') {
        String cleanSql = sql
            .replaceAll('```sql', '')
            .replaceAll('```', '')
            .trim();

        // 🛡️ VALIDASI SQL SEDERHANA
        if (_isQueryDangerous(cleanSql)) {
          aiResult['explanation'] =
              "Maaf, permintaan tersebut diblokir demi keamanan data.";
        } else {
          try {
            // 🛡️ MENGGUNAKAN DATABASE RPC (STORED PROCEDURE)
            final response = await _supabase.rpc(
              'execute_ai_query',
              params: {'query_text': cleanSql},
            );
            dbRes = response;

            // --- AUTO CHART GENERATOR UNTUK DATA KESELURUHAN ---
            // Jika user minta grafik dan AI menghasilkan data agregasi (COUNT/SUM)
            if ((aiResult['chart_data'] == null ||
                    (aiResult['chart_data'] as List).isEmpty) &&
                dbRes != null &&
                dbRes is List &&
                dbRes.isNotEmpty) {
              bool wantsChart = RegExp(
                r'grafik|diagram|chart|perbandingan|statistik',
              ).hasMatch(userQuestion.toLowerCase());
              if (wantsChart) {
                List<Map<String, dynamic>> autoChart = [];
                for (var row in dbRes) {
                  if (row is Map) {
                    String? label;
                    num? value;
                    row.forEach((k, v) {
                      if (v is num && value == null) {
                        value = v;
                      } else if (label == null &&
                          k.toString().toLowerCase() != 'id') {
                        label = v?.toString() ?? 'N/A';
                      }
                    });
                    if (label != null && value != null) {
                      autoChart.add({"label": label, "value": value});
                    }
                  }
                }
                if (autoChart.isNotEmpty) aiResult['chart_data'] = autoChart;
              }
            }
          } catch (e) {
            debugPrint("Database RPC Error: $e");
            dbRes = [
              {'Info': 'Sistem gagal mengambil data spesifik dari database.'},
            ];
          }
        }
      }

      // 📦 KEMBALIKAN HASIL WRAPPING
      List<Map<String, dynamic>> finalResult = [
        {
          'EXPLANATION':
              aiResult['explanation'] ?? aiResult['Explanation'] ?? '',
          'CHART_DATA': aiResult['chart_data'],
          'DIAGRAM_CODE':
              aiResult['mermaid_diagram'] ?? aiResult['mermaid'] ?? '',
        },
      ];

      if (dbRes != null && dbRes is List) {
        finalResult.addAll(
          dbRes.map((e) => Map<String, dynamic>.from(e)).toList(),
        );
      }

      return finalResult;
    } catch (e) {
      debugPrint("❌ S.A.R.A Error: $e");
      return [
        {
          'error':
              'S.A.R.A mengalami kendala teknis saat memproses permintaan Anda.\n(Detail: $e)',
        },
      ];
    }
  }

  String _cleanJson(String raw) {
    if (raw.contains('```json')) {
      raw = raw.split('```json')[1].split('```')[0];
    } else if (raw.contains('```')) {
      raw = raw.split('```')[1].split('```')[0];
    }
    return raw.trim();
  }

  bool _isQueryDangerous(String query) {
    final dangerousKeywords = [
      'drop',
      'delete',
      'truncate',
      'alter',
      'update',
      'insert',
      'grant',
      'revoke',
      'create',
      'shutdown',
      'kill',
      'comment',
      'rename',
    ];
    final lowerQuery = query.toLowerCase();

    // 🛡️ Hardened Check: Harus dimulai dengan SELECT dan tidak mengandung keyword berbahaya
    bool isSelectOnly = lowerQuery.startsWith('select');
    bool hasNoDangerousWords = !dangerousKeywords.any(
      (keyword) => RegExp('\\b$keyword\\b').hasMatch(lowerQuery),
    ); // Menggunakan word boundary

    return !isSelectOnly || !hasNoDangerousWords;
  }

  Future<List<Map<String, dynamic>>> fetchAttendanceTrendForAi(
    Map<String, dynamic> leaderProfile,
  ) async {
    try {
      final sevenDaysAgo = DateTime.now()
          .subtract(const Duration(days: 7))
          .toIso8601String();
      final String role = (leaderProfile['role'] ?? 'employee')
          .toString()
          .toLowerCase();

      var query = _supabase
          .from('attendance')
          .select(
            'check_in_time, status, user_profiles!inner(full_name, group_id, team_id, sub_team_id, jenis_kelamin, pendidikan, umur)',
          );

      if (role == 'division_head' || role == 'group_head') {
        query = query.eq('user_profiles.group_id', leaderProfile['group_id']);
      } else if (role == 'team_lead' || role == 'team_head') {
        query = query.eq('user_profiles.team_id', leaderProfile['team_id']);
      } else if (role == 'sub_team_lead') {
        query = query.eq(
          'user_profiles.sub_team_id',
          leaderProfile['sub_team_id'],
        );
      }

      final response = await query
          .gte('check_in_time', sevenDaysAgo)
          .order('check_in_time', ascending: true);

      final List<Map<String, dynamic>> results =
          List<Map<String, dynamic>>.from(response);

      for (var record in results) {
        if (record['check_in_time'] != null) {
          record['check_in_time'] = DateTime.parse(
            record['check_in_time'],
          ).toLocal().toString();
        }
      }

      return results;
    } catch (e) {
      debugPrint("❌ Error Scoped Data AI: $e");
      return [];
    }
  }
}
