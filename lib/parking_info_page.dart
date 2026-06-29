import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ParkingInfoPage extends StatefulWidget {
  const ParkingInfoPage({super.key});

  @override
  State<ParkingInfoPage> createState() => _ParkingInfoPageState();
}

class _ParkingInfoPageState extends State<ParkingInfoPage> {
  String latitude = '-';
  String longitude = '-';
  Uint8List? photo;
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    loadParkingInfo();
  }

  Future<void> loadParkingInfo() async {
    final prefs = await SharedPreferences.getInstance();
    final savedPhoto = prefs.getString('parking_photo');

    if (!mounted) return;

    setState(() {
      latitude = prefs.getString('latitude') ?? '-';
      longitude = prefs.getString('longitude') ?? '-';
      photo = savedPhoto == null ? null : base64Decode(savedPhoto);
      isLoading = false;
    });
  }

  LatLng? get parkingLocation {
    final lat = double.tryParse(latitude);
    final lng = double.tryParse(longitude);

    if (lat == null || lng == null) return null;

    return LatLng(lat, lng);
  }

  Widget _buildPhoto() {
    if (photo == null) {
      return const Center(child: Text('Belum ada foto kendaraan'));
    }

    return Image.memory(
      photo!,
      fit: BoxFit.cover,
      width: double.infinity,
      height: double.infinity,
    );
  }

  Widget _buildMap(LatLng location) {
    return FlutterMap(
      options: MapOptions(
        initialCenter: location,
        initialZoom: 17,
        interactionOptions: const InteractionOptions(
          flags: InteractiveFlag.drag | InteractiveFlag.pinchZoom,
        ),
      ),
      children: [
        TileLayer(
          urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
          userAgentPackageName: 'com.example.gps',
        ),
        MarkerLayer(
          markers: [
            Marker(
              point: location,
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
    );
  }

  @override
  Widget build(BuildContext context) {
    final location = parkingLocation;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Informasi Parkir'),
        actions: [
          IconButton(
            onPressed: loadParkingInfo,
            icon: const Icon(Icons.refresh),
            tooltip: 'Muat ulang',
          ),
        ],
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(20),
              children: [
                SizedBox(
                  height: 220,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      color: Colors.black12,
                      child: _buildPhoto(),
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
                const SizedBox(height: 16),
                SizedBox(
                  height: 260,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      color: Colors.black12,
                      child: location == null
                          ? const Center(
                              child: Text('Belum ada lokasi parkir tersimpan'),
                            )
                          : _buildMap(location),
                    ),
                  ),
                ),
              ],
            ),
    );
  }
}
