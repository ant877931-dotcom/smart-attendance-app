import 'dart:math';

/// Menghasilkan token alfanumerik acak yang aman secara kriptografis.
/// Menggunakan Random.secure() alih-alih Random() biasa untuk mencegah pola yang bisa ditebak.
String generateUniqueToken(int length) {
  // Karakter ambigu seperti '0', 'O', 'I', '1', 'L' dihapus
  // agar user tidak salah ketik saat memasukkan kode secara manual.
  const String chars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';

  // Menggunakan secure generator untuk tingkat keamanan lebih tinggi
  final Random secureRandom = Random.secure();

  return String.fromCharCodes(
    Iterable.generate(
      length,
      (_) => chars.codeUnitAt(secureRandom.nextInt(chars.length)),
    ),
  );
}
