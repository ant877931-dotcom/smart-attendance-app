import 'dart:convert';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;
import 'package:flutter_dotenv/flutter_dotenv.dart';

class GeminiChatService {
  final _storage = const FlutterSecureStorage();

  // --- KONFIGURASI BARU (LITELLM / OPENAI FORMAT) ---
  String get _baseUrl => dotenv.env['AI_BASE_URL'] ?? '';

  String get _apiKey => dotenv.env['AI_API_KEY'] ?? '';

  // Sesuaikan nama model jika perlu. LiteLLM biasanya mendukung banyak nama.
  // Kita coba gunakan 'gemini-2.5-flash' atau 'gpt-3.5-turbo' tergantung settingan server Anda.
  // Jika error "model not found", coba ganti jadi 'gpt-3.5-turbo' atau tanyakan admin server model apa yang tersedia.
  final String _model = 'gemini-2.5-flash';

  static const String _systemInstruction = """
Anda adalah AI Analis Data & Admin Asisten bernama 'S.A.R.A.'.
Tugas Anda:
1. Jika user ingin MELIHAT data (Read), buat query PostgreSQL dalam tag [SQL]...[/SQL].
2. Jika user ingin VISUALISASI GRAFIK, buat data JSON dalam tag [CHART]...[/CHART].
3. Jika user ingin MENYIMPAN/MENCATAT data kegiatan (Create), buat JSON dalam tag [SAVE]...[/SAVE].
   Format Save: [SAVE] {"name": "Nama Kegiatan", "value": 10.5} [/SAVE]
   Contoh: "Saya lari 5km" -> [SAVE] {"name": "Lari", "value": 5} [/SAVE]
   Untuk grafik absensi, berikan data dummy Time Series jika diminta.
4. Jika user minta GRAFIK atau VISUALISASI, berikan data JSON di dalam tag [CHART]...[/CHART].
     Format JSON WAJIB: [{"label": "Senin", "value": 10}, {"label": "Selasa", "value": 15}].
     JANGAN tambahkan TEKS penjelasan sebelum atau sesudah tag [CHART].
     HANYA OUTPUT JSON DI DALAM TAG.
""";

  bool _isServiceInitialized = false;

  Future<String?> initialize() async {
    // Karena kita hardcode untuk sementara, kita anggap selalu sukses
    _isServiceInitialized = true;
    return null;
  }

  Future<String> sendMessage(String message) async {
    // Validasi sederhana
    if (_baseUrl.isEmpty || _apiKey.isEmpty) {
      return "Error: Konfigurasi AI (Base URL/API Key) tidak ditemukan di .env.";
    }

    final url = Uri.parse('$_baseUrl/chat/completions');

    // --- PERUBAHAN FORMAT JSON (STANDAR OPENAI) ---
    final payload = {
      "model": _model,
      "messages": [
        // 1. System Instruction (Format OpenAI menggunakan role 'system')
        {"role": "system", "content": _systemInstruction},
        // 2. Pesan User
        {"role": "user", "content": message},
      ],
      "temperature": 0.7, // Kreativitas (opsional)
    };

    try {
      final response = await http.post(
        url,
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $_apiKey', // Format Header OpenAI
        },
        body: jsonEncode(payload),
      );

      if (response.statusCode == 200) {
        final jsonResponse = jsonDecode(response.body);

        // --- PARSING RESPONSE (STANDAR OPENAI) ---
        // Struktur: choices[0].message.content
        final choices = jsonResponse['choices'];
        if (choices != null && choices.isNotEmpty) {
          final content = choices[0]?['message']?['content'];
          return content ?? "Tidak ada respons dari AI (Content kosong).";
        }
        return "Respons Server tidak valid (Missing choices).";
      } else {
        String errorDetail = "";
        try {
          final errorJson = jsonDecode(response.body);
          // OpenAI error biasanya ada di error.message
          errorDetail = errorJson['error']['message'] ?? response.body;
        } catch (_) {
          errorDetail = response.body;
        }

        print("HTTP Error: ${response.statusCode} - $errorDetail");
        return "Terjadi Error HTTP ${response.statusCode}. Detail: $errorDetail";
      }
    } catch (e) {
      print("Network/Encoding Error: $e");
      return "Terjadi Error saat berkomunikasi: $e";
    }
  }
}
