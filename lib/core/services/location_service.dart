import 'package:geolocator/geolocator.dart';

class LocationService {
  /// Mendapatkan posisi saat ini dengan proteksi Anti-Fake GPS
  Future<Position> determinePosition() async {
    bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) return Future.error('GPS dimatikan.');

    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        return Future.error('Izin lokasi ditolak.');
      }
    }

    final position = await Geolocator.getCurrentPosition(
      desiredAccuracy: LocationAccuracy.bestForNavigation,
    );

    if (position.isMocked) {
      return Future.error(
        '⛔ KEAMANAN: Lokasi Palsu Terdeteksi! Matikan Fake GPS.',
      );
    }
    return position;
  }
}
