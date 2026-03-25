import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:geolocator/geolocator.dart';

class LocationPickerPage extends StatefulWidget {
  final double? initialLatitude;
  final double? initialLongitude;
  final double? initialRadius;

  const LocationPickerPage({
    super.key,
    this.initialLatitude,
    this.initialLongitude,
    this.initialRadius,
  });

  @override
  State<LocationPickerPage> createState() => _LocationPickerPageState();
}

class _LocationPickerPageState extends State<LocationPickerPage> {
  final MapController _mapController = MapController();

  // Default location (Jakarta)
  late double _currentLat;
  late double _currentLng;
  late double _radius;

  bool _isLoadingLocation = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _radius = widget.initialRadius ?? 200;
    _currentLat = widget.initialLatitude ?? -6.2088;
    _currentLng = widget.initialLongitude ?? 106.8456;
    _getCurrentLocation();
  }

  Future<void> _getCurrentLocation() async {
    setState(() {
      _isLoadingLocation = true;
      _errorMessage = null;
    });

    try {
      // Check location service
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        setState(() {
          _errorMessage = 'Layanan lokasi tidak aktif';
          _isLoadingLocation = false;
        });
        return;
      }

      // Check permission
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          setState(() {
            _errorMessage = 'Izin lokasi ditolak';
            _isLoadingLocation = false;
          });
          return;
        }
      }

      if (permission == LocationPermission.deniedForever) {
        setState(() {
          _errorMessage = 'Izin lokasi dinonaktifkan permanen';
          _isLoadingLocation = false;
        });
        return;
      }

      // Get current position
      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
        ),
      );

      if (mounted) {
        setState(() {
          _currentLat = position.latitude;
          _currentLng = position.longitude;
          _isLoadingLocation = false;
        });

        // Move map to current location
        _mapController.move(LatLng(_currentLat, _currentLng), 16);
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage = 'Gagal mendapatkan lokasi: $e';
          _isLoadingLocation = false;
        });
      }
    }
  }

  void _onMapTap(LatLng point) {
    setState(() {
      _currentLat = point.latitude;
      _currentLng = point.longitude;
    });
  }

  void _onRadiusChanged(double value) {
    setState(() {
      _radius = value;
    });
  }

  void _confirmLocation() {
    final result = {
      'latitude': _currentLat,
      'longitude': _currentLng,
      'radius': _radius,
    };
    Navigator.of(context).pop(result);
  }

  @override
  Widget build(BuildContext context) {
    final Color emeraldPrimary = const Color(0xFF2D5A27);
    final Color emeraldDark = const Color(0xFF1B4332);

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Pilih Lokasi',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
        flexibleSpace: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(colors: [emeraldDark, emeraldPrimary]),
          ),
        ),
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.my_location),
            onPressed: _getCurrentLocation,
            tooltip: 'Lokasi Saya',
          ),
        ],
      ),
      body: Column(
        children: [
          // Map Section
          Expanded(
            child: Stack(
              children: [
                FlutterMap(
                  mapController: _mapController,
                  options: MapOptions(
                    initialCenter: LatLng(_currentLat, _currentLng),
                    initialZoom: 16,
                    onTap: (tapPosition, point) => _onMapTap(point),
                  ),
                  children: [
                    // OpenStreetMap Tile Layer
                    TileLayer(
                      urlTemplate:
                          'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                      userAgentPackageName: 'com.example.smart_attendance',
                    ),
                    // Radius Circle
                    CircleLayer(
                      circles: [
                        CircleMarker(
                          point: LatLng(_currentLat, _currentLng),
                          radius: _radius,
                          useRadiusInMeter: true,
                          color: emeraldPrimary.withOpacity(0.2),
                          borderColor: emeraldPrimary,
                          borderStrokeWidth: 2,
                        ),
                      ],
                    ),
                    // Marker
                    MarkerLayer(
                      markers: [
                        Marker(
                          point: LatLng(_currentLat, _currentLng),
                          width: 50,
                          height: 50,
                          child: const Icon(
                            Icons.location_pin,
                            color: Colors.red,
                            size: 50,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                // Loading indicator
                if (_isLoadingLocation)
                  Container(
                    color: Colors.black26,
                    child: const Center(
                      child: CircularProgressIndicator(color: Colors.white),
                    ),
                  ),
                // Error message
                if (_errorMessage != null)
                  Positioned(
                    top: 10,
                    left: 10,
                    right: 10,
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.red[100],
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.error, color: Colors.red),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              _errorMessage!,
                              style: const TextStyle(color: Colors.red),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
          // Bottom Panel with Radius Slider
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.1),
                  blurRadius: 10,
                  offset: const Offset(0, -5),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                // Location Info
                Row(
                  children: [
                    Icon(Icons.location_on, color: emeraldPrimary, size: 20),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Lat: ${_currentLat.toStringAsFixed(6)}, Lng: ${_currentLng.toStringAsFixed(6)}',
                        style: const TextStyle(
                          fontSize: 12,
                          fontFamily: 'monospace',
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                // Radius Slider
                Row(
                  children: [
                    Icon(Icons.radar, color: emeraldPrimary, size: 20),
                    const SizedBox(width: 8),
                    const Text(
                      'Radius:',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    Expanded(
                      child: Slider(
                        value: _radius,
                        min: 50,
                        max: 1000,
                        divisions: 19,
                        label: '${_radius.toInt()} m',
                        activeColor: emeraldPrimary,
                        onChanged: _onRadiusChanged,
                      ),
                    ),
                    SizedBox(
                      width: 60,
                      child: Text(
                        '${_radius.toInt()} m',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: emeraldPrimary,
                        ),
                        textAlign: TextAlign.right,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                // Confirm Button
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton(
                    onPressed: _confirmLocation,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: emeraldPrimary,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.check, color: Colors.white),
                        SizedBox(width: 8),
                        Text(
                          'PILIH LOKASI INI',
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
