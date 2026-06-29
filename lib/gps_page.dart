import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import 'package:shared_preferences/shared_preferences.dart';

class GpsPage extends StatefulWidget {
  const GpsPage({super.key});

  @override
  State<GpsPage> createState() => _GpsPageState();
}

class _GpsPageState extends State<GpsPage> {
  final MapController _mapController = MapController();
  final LatLng _defaultLocation = const LatLng(-6.200000, 106.816666);

  Position? _currentPosition;
  bool _isLoading = false;

  String get latitude => _currentPosition?.latitude.toStringAsFixed(6) ?? '-';
  String get longitude => _currentPosition?.longitude.toStringAsFixed(6) ?? '-';
  LatLng get _mapCenter => _currentPosition == null
      ? _defaultLocation
      : LatLng(_currentPosition!.latitude, _currentPosition!.longitude);

  Future<bool> _ensureLocationReady() async {
    final serviceEnabled = await Geolocator.isLocationServiceEnabled();

    if (!serviceEnabled) {
      if (!mounted) return false;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('GPS belum diaktifkan')),
      );
      return false;
    }

    var permission = await Geolocator.checkPermission();

    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }

    if (permission == LocationPermission.denied) {
      if (!mounted) return false;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Permission lokasi ditolak')),
      );
      return false;
    }

    if (permission == LocationPermission.deniedForever) {
      if (!mounted) return false;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Permission lokasi ditolak permanen'),
        ),
      );
      return false;
    }

    return true;
  }

  Future<void> getLocation() async {
    setState(() {
      _isLoading = true;
    });

    try {
      final isReady = await _ensureLocationReady();
      if (!isReady) return;

      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
        ),
      );

      if (!mounted) return;

      final location = LatLng(position.latitude, position.longitude);

      setState(() {
        _currentPosition = position;
      });

      _mapController.move(location, 17);
    } catch (_) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Gagal mengambil lokasi')),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  Future<void> saveLocation() async {
    if (_currentPosition == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Ambil lokasi terlebih dahulu')),
      );
      return;
    }

    final prefs = await SharedPreferences.getInstance();

    await prefs.setString('latitude', latitude);
    await prefs.setString('longitude', longitude);

    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Lokasi berhasil disimpan')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final markerLocation = _currentPosition == null ? null : _mapCenter;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Lokasi Parkir'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            Expanded(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: FlutterMap(
                  mapController: _mapController,
                  options: MapOptions(
                    initialCenter: _mapCenter,
                    initialZoom: _currentPosition == null ? 13 : 17,
                  ),
                  children: [
                    TileLayer(
                      urlTemplate:
                          'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                      userAgentPackageName: 'com.example.gps',
                    ),
                    if (markerLocation != null)
                      MarkerLayer(
                        markers: [
                          Marker(
                            point: markerLocation,
                            width: 54,
                            height: 54,
                            child: const Icon(
                              Icons.location_on,
                              size: 54,
                              color: Colors.red,
                            ),
                          ),
                        ],
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            Card(
              child: ListTile(
                leading: const Icon(Icons.my_location),
                title: const Text('Latitude'),
                subtitle: Text(latitude),
              ),
            ),
            const SizedBox(height: 10),
            Card(
              child: ListTile(
                leading: const Icon(Icons.location_searching),
                title: const Text('Longitude'),
                subtitle: Text(longitude),
              ),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _isLoading ? null : getLocation,
                icon: _isLoading
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.gps_fixed),
                label: Text(_isLoading ? 'Mengambil Lokasi' : 'Ambil Lokasi'),
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _currentPosition == null ? null : saveLocation,
                icon: const Icon(Icons.save),
                label: const Text('Simpan Lokasi'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
