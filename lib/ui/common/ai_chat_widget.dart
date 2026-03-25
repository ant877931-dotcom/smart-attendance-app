import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import 'package:markdown/markdown.dart' as md;
import 'package:smart_attendance/core/services/ai_service.dart';
import 'package:smart_attendance/core/services/service_locator.dart';
import 'package:smart_attendance/ui/widgets/simple_chart_widget.dart';

class AiChatWidget extends StatefulWidget {
  final Map<String, dynamic> userProfile;

  const AiChatWidget({super.key, required this.userProfile});

  @override
  State<AiChatWidget> createState() => _AiChatWidgetState();
}

// 1. Buat Custom Builder untuk merender grafik dari JSON AI
class ChartBuilder extends MarkdownElementBuilder {
  @override
  Widget? visitElementAfter(md.Element element, TextStyle? preferredStyle) {
    if (element.attributes['class'] == 'language-json_chart') {
      try {
        final data = jsonDecode(element.textContent);
        if (data is List) {
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 8.0),
            child: SimpleChartWidget(data: data),
          );
        }
      } catch (e) {
        return Text(
          "Gagal merender grafik: $e",
          style: const TextStyle(color: Colors.red),
        );
      }
    }
    // Return null agar kode dengan bahasa lain tetap dirender sebagai teks biasa
    return null;
  }
}

class _AiChatWidgetState extends State<AiChatWidget> {
  final TextEditingController _controller = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  // Menggunakan AiService dari ServiceLocator
  final AiService _aiService = ServiceLocator.instance.aiService;

  final List<Map<String, String>> _messages = [];
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _addMessage(
      'system',
      'Halo! Saya S.A.R.A. Ada yang bisa saya bantu terkait data absensi?',
    );
  }

  void _addMessage(String role, String content) {
    if (mounted) {
      setState(() {
        _messages.add({'role': role, 'content': content});
      });
      _scrollToBottom();
    }
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _sendMessage() async {
    final text = _controller.text.trim();
    if (text.isEmpty) return;
    if (!mounted) return;

    _controller.clear();
    _addMessage('user', text);
    setState(() => _isLoading = true);

    try {
      // Panggil AiService.executeRawQuery
      // Service ini sudah menangani konteks user dan eksekusi SQL jika perlu
      final results = await _aiService.executeRawQuery(text);

      if (results != null && results.isNotEmpty) {
        final firstItem = results.first;

        // Cek apakah ada error dari service
        if (firstItem.containsKey('error')) {
          _addMessage('assistant', firstItem['error']);
          return;
        }

        // Item pertama biasanya berisi penjelasan (EXPLANATION)
        final explanation =
            firstItem['EXPLANATION'] as String? ?? "Berikut datanya:";

        String messageContent = explanation;

        final chartData = firstItem['CHART_DATA'];
        if (chartData != null && chartData is List && chartData.isNotEmpty) {
          final chartJson = jsonEncode(chartData);
          messageContent += "\n\n```json_chart\n$chartJson\n```";
        }

        _addMessage('assistant', messageContent);

        // Jika ada data hasil query (lebih dari 1 item)
        if (results.length > 1) {
          String dataString = "\n\n**Data Hasil:**\n";
          // Tampilkan maksimal 10 baris agar chat tidak penuh
          int limit = results.length > 11 ? 11 : results.length;

          for (var i = 1; i < limit; i++) {
            dynamic row = results[i];
            String rowString = "";
            if (row is Map) {
              List<String> formattedPairs = [];
              row.forEach((key, value) {
                final lowerKey = key.toString().toLowerCase();
                // Sembunyikan field 'id' atau field yang berakhiran '_id'
                if (lowerKey != 'id' &&
                    !lowerKey.endsWith('_id') &&
                    value != null) {
                  // Rapikan nama label (contoh: full_name -> Full Name)
                  String prettyKey = key
                      .toString()
                      .split('_')
                      .map(
                        (w) => w.isNotEmpty
                            ? '${w[0].toUpperCase()}${w.substring(1)}'
                            : '',
                      )
                      .join(' ');

                  formattedPairs.add("**$prettyKey**: $value");
                }
              });
              rowString = formattedPairs.join('  •  ');
            } else {
              rowString = row.toString();
            }
            dataString += "- $rowString\n\n";
          }

          if (results.length > 11) {
            dataString += "\n*(...dan ${results.length - 11} baris lainnya)*";
          }

          _addMessage('assistant', dataString);
        }
      } else {
        _addMessage(
          'assistant',
          'Maaf, saya tidak menemukan data yang relevan atau terjadi kesalahan format.',
        );
      }
    } catch (e) {
      _addMessage('assistant', 'Terjadi kesalahan sistem: $e');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // Header
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.05),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: const Color(0xFF2D5A27).withOpacity(0.1),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.auto_awesome, color: Color(0xFF2D5A27)),
              ),
              const SizedBox(width: 12),
              const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    "S.A.R.A Assistant",
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                  ),
                  Text(
                    "Smart Attendance Reliability Agent",
                    style: TextStyle(fontSize: 10, color: Colors.grey),
                  ),
                ],
              ),
              const Spacer(),
              IconButton(
                icon: const Icon(Icons.close),
                onPressed: () => Navigator.pop(context),
              ),
            ],
          ),
        ),

        // Chat Area
        Expanded(
          child: ListView.builder(
            controller: _scrollController,
            padding: const EdgeInsets.all(16),
            itemCount: _messages.length,
            itemBuilder: (context, index) {
              final msg = _messages[index];
              final isUser = msg['role'] == 'user';
              return Align(
                alignment: isUser
                    ? Alignment.centerRight
                    : Alignment.centerLeft,
                child: Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  constraints: BoxConstraints(
                    maxWidth: MediaQuery.of(context).size.width * 0.8,
                  ),
                  decoration: BoxDecoration(
                    color: isUser ? const Color(0xFF2D5A27) : Colors.grey[100],
                    borderRadius: BorderRadius.only(
                      topLeft: const Radius.circular(16),
                      topRight: const Radius.circular(16),
                      bottomLeft: Radius.circular(isUser ? 16 : 4),
                      bottomRight: Radius.circular(isUser ? 4 : 16),
                    ),
                  ),
                  child: MarkdownBody(
                    data: msg['content'] ?? '',
                    builders: {
                      'code': ChartBuilder(), // 2. Daftarkan builder di sini
                    },
                    styleSheet: MarkdownStyleSheet(
                      p: TextStyle(
                        color: isUser ? Colors.white : Colors.black87,
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),

        // Input Area
        if (_isLoading)
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 16),
            child: LinearProgressIndicator(
              color: Color(0xFF2D5A27),
              minHeight: 2,
            ),
          ),

        Container(
          padding: const EdgeInsets.all(16),
          color: Colors.white,
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _controller,
                  decoration: InputDecoration(
                    hintText: "Tanya S.A.R.A...",
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(24),
                      borderSide: BorderSide.none,
                    ),
                    filled: true,
                    fillColor: Colors.grey[100],
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 14,
                    ),
                  ),
                  onSubmitted: (_) => _sendMessage(),
                ),
              ),
              const SizedBox(width: 8),
              FloatingActionButton(
                onPressed: _sendMessage,
                backgroundColor: const Color(0xFF2D5A27),
                mini: true,
                elevation: 0,
                child: const Icon(Icons.send, color: Colors.white, size: 18),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
