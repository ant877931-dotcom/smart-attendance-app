// lib/models/chat_message.dart
enum MessageSender {
  user,
  ai,
  sql,
} // SQL akan kita gunakan untuk menampilkan query mentah

class ChatMessage {
  final String text;
  final MessageSender sender;
  final DateTime timestamp;

  ChatMessage({
    required this.text,
    required this.sender,
    required this.timestamp,
  });
}
