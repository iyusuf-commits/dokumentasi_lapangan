import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/foto_dokumentasi.dart';
import '../providers/dokumentasi_provider.dart';
import '../utils/izin_perangkat.dart';

/// Layar pratinjau kamera belakang langsung di dalam aplikasi.
class KameraPreviewScreen extends StatefulWidget {
  const KameraPreviewScreen({super.key});

  @override
  State<KameraPreviewScreen> createState() => _KameraPreviewScreenState();
}

class _KameraPreviewScreenState extends State<KameraPreviewScreen> {
  CameraController? _controller;
  bool _memuat = true;
  bool _sedangMemotret = false;
  StatusIzin _statusIzin = StatusIzin.diizinkan;
  String? _pesanError;

  @override
  void initState() {
    super.initState();
    _inisialisasiKamera();
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  Future<void> _inisialisasiKamera() async {
    setState(() {
      _memuat = true;
      _pesanError = null;
      _statusIzin = StatusIzin.diizinkan;
    });

    final status = await mintaIzinKamera();
    if (!mounted) return;

    if (status != StatusIzin.diizinkan) {
      setState(() {
        _statusIzin = status;
        _memuat = false;
      });
      return;
    }

    try {
      final daftarKamera = await availableCameras();
      if (daftarKamera.isEmpty) {
        if (!mounted) return;
        setState(() {
          _pesanError = 'Tidak ada kamera yang tersedia pada perangkat ini.';
          _memuat = false;
        });
        return;
      }

      final kameraBelakang = daftarKamera.firstWhere(
        (kamera) => kamera.lensDirection == CameraLensDirection.back,
        orElse: () => daftarKamera.first,
      );

      final controllerLama = _controller;
      _controller = null;
      await controllerLama?.dispose();

      final controller = CameraController(
        kameraBelakang,
        ResolutionPreset.high,
        enableAudio: false,
      );

      await controller.initialize();
      if (!mounted) {
        await controller.dispose();
        return;
      }

      setState(() {
        _controller = controller;
        _memuat = false;
      });
    } on CameraException catch (e) {
      if (!mounted) return;
      setState(() {
        _pesanError = 'Gagal membuka kamera: ${e.description ?? e.code}';
        _memuat = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _pesanError = 'Terjadi kesalahan saat memuat pratinjau kamera.';
        _memuat = false;
      });
    }
  }

  Future<void> _ambilFoto() async {
    final controller = _controller;
    if (controller == null ||
        !controller.value.isInitialized ||
        _sedangMemotret) {
      return;
    }

    setState(() {
      _sedangMemotret = true;
    });

    try {
      final XFile hasil = await controller.takePicture();
      if (!mounted) return;
      context.read<DokumentasiProvider>().tambahFoto(
            FotoDokumentasi.dariPath(hasil.path),
          );
      Navigator.of(context).pop(true);
    } on CameraException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal mengambil foto: ${e.description ?? e.code}'),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _sedangMemotret = false;
        });
      }
    }
  }

  Widget _bangunIsi() {
    if (_memuat) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_statusIzin == StatusIzin.ditolak) {
      return _tampilanPesan(
        ikon: Icons.no_photography_outlined,
        judul: 'Izin Kamera Ditolak',
        deskripsi:
            'Berikan izin kamera untuk menampilkan pratinjau langsung dan mengambil foto.',
        labelAksi: 'Coba Lagi',
        onAksi: _inisialisasiKamera,
      );
    }

    if (_statusIzin == StatusIzin.ditolakPermanen) {
      return _tampilanPesan(
        ikon: Icons.settings_outlined,
        judul: 'Izin Kamera Ditolak Permanen',
        deskripsi:
            'Aktifkan izin kamera melalui halaman Pengaturan aplikasi agar pratinjau dapat digunakan.',
        labelAksi: 'Buka Pengaturan',
        onAksi: () async {
          await bukaPengaturanAplikasi();
        },
        labelSekunder: 'Muat Ulang',
        onSekunder: _inisialisasiKamera,
      );
    }

    if (_pesanError != null ||
        _controller == null ||
        !_controller!.value.isInitialized) {
      return _tampilanPesan(
        ikon: Icons.error_outline,
        judul: 'Kamera Tidak Siap',
        deskripsi: _pesanError ?? 'Pratinjau kamera gagal diinisialisasi.',
        labelAksi: 'Coba Lagi',
        onAksi: _inisialisasiKamera,
      );
    }

    return Stack(
      fit: StackFit.expand,
      children: [
        Center(child: CameraPreview(_controller!)),
        Positioned(
          left: 0,
          right: 0,
          bottom: 32,
          child: Center(
            child: GestureDetector(
              onTap: _sedangMemotret ? null : _ambilFoto,
              child: Container(
                width: 72,
                height: 72,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white,
                  border: Border.all(color: Colors.deepPurple, width: 4),
                ),
                child: _sedangMemotret
                    ? const Padding(
                        padding: EdgeInsets.all(18),
                        child: CircularProgressIndicator(strokeWidth: 3),
                      )
                    : const Icon(
                        Icons.camera_alt,
                        color: Colors.deepPurple,
                        size: 32,
                      ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _tampilanPesan({
    required IconData ikon,
    required String judul,
    required String deskripsi,
    required String labelAksi,
    required VoidCallback onAksi,
    String? labelSekunder,
    VoidCallback? onSekunder,
  }) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(ikon, size: 64, color: Colors.white70),
            const SizedBox(height: 16),
            Text(
              judul,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              deskripsi,
              style: const TextStyle(color: Colors.white70),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: onAksi,
              child: Text(labelAksi),
            ),
            if (labelSekunder != null && onSekunder != null) ...[
              const SizedBox(height: 8),
              TextButton(
                onPressed: onSekunder,
                child: Text(
                  labelSekunder,
                  style: const TextStyle(color: Colors.white),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        title: const Text('Pratinjau Kamera'),
        backgroundColor: Colors.deepPurple,
        foregroundColor: Colors.white,
      ),
      body: _bangunIsi(),
    );
  }
}