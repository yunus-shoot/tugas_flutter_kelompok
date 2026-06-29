import 'dart:convert';
import 'dart:typed_data';

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';

class CameraPage extends StatefulWidget {
  const CameraPage({super.key});

  @override
  State<CameraPage> createState() => _CameraPageState();
}

class _CameraPageState extends State<CameraPage> {
  final ImagePicker _imagePicker = ImagePicker();
  CameraController? _controller;
  List<CameraDescription> _cameras = [];
  CameraDescription? _selectedCamera;
  Uint8List? _capturedImage;
  bool _isInitializing = true;
  bool _isTakingPicture = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _initializeCamera();
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  CameraDescription _preferredCamera(List<CameraDescription> cameras) {
    final preferredByName = cameras.where((camera) {
      final name = camera.name.toLowerCase();
      return name.contains('camera(3)') ||
          name.contains('camera 3') ||
          name.contains('camera3') ||
          name.contains('cam3') ||
          name.contains('webcam(3)') ||
          name.contains('webcam 3');
    }).firstOrNull;

    if (preferredByName != null) return preferredByName;

    final iriunCamera = cameras.where((camera) {
      return camera.name.toLowerCase().contains('iriun');
    }).firstOrNull;

    if (iriunCamera != null) return iriunCamera;

    return cameras.firstWhere(
      (camera) => camera.lensDirection == CameraLensDirection.external,
      orElse: () => cameras.first,
    );
  }

  CameraDescription _resolveCamera(
    List<CameraDescription> cameras,
    CameraDescription? requestedCamera,
  ) {
    if (requestedCamera == null) {
      return _preferredCamera(cameras);
    }

    return cameras.firstWhere(
      (camera) =>
          camera.name == requestedCamera.name &&
          camera.lensDirection == requestedCamera.lensDirection,
      orElse: () => _preferredCamera(cameras),
    );
  }

  String _cameraLabel(CameraDescription camera) {
    final index = _cameras.indexOf(camera) + 1;
    final name = camera.name.trim().isEmpty ? 'Kamera $index' : camera.name;
    final lens = switch (camera.lensDirection) {
      CameraLensDirection.front => 'Depan',
      CameraLensDirection.back => 'Belakang',
      CameraLensDirection.external => 'Eksternal',
    };

    return '$name ($lens)';
  }

  String _friendlyCameraError(CameraException error) {
    final message = error.description ?? 'Kamera tidak bisa digunakan.';

    if (message.toLowerCase().contains('not readable') ||
        message.toLowerCase().contains('hardware error')) {
      return 'Kamera yang dipilih tidak bisa dibaca. Pilih Iriun Webcam di daftar kamera, pastikan aplikasi Iriun sudah aktif, dan tutup aplikasi lain yang sedang memakai kamera.';
    }

    return message;
  }

  Future<void> _initializeCamera([CameraDescription? camera]) async {
    setState(() {
      _isInitializing = true;
      _errorMessage = null;
    });

    CameraController? nextController;
    var loadedCameras = <CameraDescription>[];
    CameraDescription? attemptedCamera;

    try {
      loadedCameras = await availableCameras();

      if (loadedCameras.isEmpty) {
        throw CameraException(
          'no_camera',
          'Kamera tidak ditemukan di perangkat ini.',
        );
      }

      attemptedCamera = _resolveCamera(
        loadedCameras,
        camera ?? _selectedCamera,
      );

      await _controller?.dispose();
      _controller = null;

      nextController = CameraController(
        attemptedCamera,
        ResolutionPreset.medium,
        enableAudio: false,
      );

      await nextController.initialize();

      if (!mounted) {
        await nextController.dispose();
        return;
      }

      setState(() {
        _cameras = loadedCameras;
        _selectedCamera = attemptedCamera;
        _controller = nextController;
        _isInitializing = false;
      });
    } on CameraException catch (error) {
      await nextController?.dispose();

      if (!mounted) return;

      setState(() {
        _cameras = loadedCameras.isEmpty ? _cameras : loadedCameras;
        _selectedCamera = attemptedCamera ?? camera ?? _selectedCamera;
        _controller = null;
        _errorMessage = _friendlyCameraError(error);
        _isInitializing = false;
      });
    } catch (_) {
      await nextController?.dispose();

      if (!mounted) return;

      setState(() {
        _controller = null;
        _errorMessage = 'Kamera tidak bisa digunakan.';
        _isInitializing = false;
      });
    }
  }

  Future<void> _savePhoto(Uint8List bytes, String message) async {
    final prefs = await SharedPreferences.getInstance();

    await prefs.setString('parking_photo', base64Encode(bytes));

    if (!mounted) return;

    setState(() {
      _capturedImage = bytes;
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  Future<void> _takePicture() async {
    final controller = _controller;

    if (controller == null ||
        !controller.value.isInitialized ||
        _isTakingPicture) {
      return;
    }

    setState(() {
      _isTakingPicture = true;
    });

    try {
      final photo = await controller.takePicture();
      final bytes = await photo.readAsBytes();
      await _savePhoto(bytes, 'Foto berhasil disimpan');
    } on CameraException catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error.description ?? 'Gagal mengambil foto.')),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isTakingPicture = false;
        });
      }
    }
  }

  Future<void> _pickImageFromGallery() async {
    try {
      final image = await _imagePicker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 85,
      );

      if (image == null) return;

      final bytes = await image.readAsBytes();
      await _savePhoto(bytes, 'Foto dari galeri berhasil disimpan');
    } catch (_) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Gagal mengambil foto dari galeri')),
      );
    }
  }

  Widget _buildCameraPicker() {
    if (_cameras.isEmpty) {
      return const SizedBox.shrink();
    }

    return DropdownButtonFormField<CameraDescription>(
      initialValue: _selectedCamera,
      isExpanded: true,
      decoration: const InputDecoration(
        labelText: 'Pilih Kamera',
        border: OutlineInputBorder(),
      ),
      items: _cameras.map((camera) {
        return DropdownMenuItem(
          value: camera,
          child: Text(
            _cameraLabel(camera),
            overflow: TextOverflow.ellipsis,
          ),
        );
      }).toList(),
      onChanged: _isInitializing
          ? null
          : (camera) {
              if (camera != null) {
                _initializeCamera(camera);
              }
            },
    );
  }

  Widget _buildCameraView() {
    final controller = _controller;

    if (_isInitializing) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_errorMessage != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            _errorMessage!,
            textAlign: TextAlign.center,
          ),
        ),
      );
    }

    if (controller == null || !controller.value.isInitialized) {
      return const Center(child: Text('Kamera belum siap.'));
    }

    return CameraPreview(controller);
  }

  Widget _buildPhotoPreview() {
    if (_capturedImage == null) {
      return const Center(child: Text('Belum ada foto'));
    }

    return Image.memory(
      _capturedImage!,
      fit: BoxFit.cover,
      width: double.infinity,
      height: double.infinity,
    );
  }

  @override
  Widget build(BuildContext context) {
    final canTakePicture = _controller?.value.isInitialized == true &&
        !_isTakingPicture &&
        !_isInitializing;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Foto Kendaraan'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            _buildCameraPicker(),
            if (_cameras.isNotEmpty) const SizedBox(height: 12),
            Expanded(
              flex: 3,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  width: double.infinity,
                  color: Colors.black12,
                  child: _buildCameraView(),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Expanded(
              flex: 2,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  width: double.infinity,
                  color: Colors.black12,
                  child: _buildPhotoPreview(),
                ),
              ),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              height: 55,
              child: ElevatedButton.icon(
                onPressed: canTakePicture ? _takePicture : null,
                icon: _isTakingPicture
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.camera_alt),
                label: Text(_isTakingPicture ? 'Mengambil Foto' : 'Ambil Foto'),
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              height: 55,
              child: OutlinedButton.icon(
                onPressed: _pickImageFromGallery,
                icon: const Icon(Icons.photo_library),
                label: const Text('Ambil dari Galeri'),
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: _isInitializing
                    ? null
                    : () => _initializeCamera(_selectedCamera),
                icon: const Icon(Icons.refresh),
                label: const Text('Muat Ulang Kamera'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
