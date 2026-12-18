import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/foto_dokumentasi.dart';
import '../providers/dokumentasi_provider.dart';
import '../utils/izin_perangkat.dart';
import '../widgets/empty_state.dart';
import '../widgets/foto_card.dart';
import 'detail_foto_screen.dart';
import 'kamera_preview_screen.dart';

/// Pilihan urutan tampilan foto pada galeri.
enum UrutanFoto { terbaru, terlama, judulAZ, judulZA }

/// Layar utama galeri dengan edit judul, multi-seleksi, filter, dan pengurutan.
class GaleriScreen extends StatefulWidget {
  const GaleriScreen({super.key});

  @override
  State<GaleriScreen> createState() => _GaleriScreenState();
}

class _GaleriScreenState extends State<GaleriScreen> {
  final Set<String> _idTerpilih = {};
  final TextEditingController _pencarianController = TextEditingController();
  String _kataKunci = '';
  UrutanFoto _urutan = UrutanFoto.terbaru;

  bool get _modeSeleksi => _idTerpilih.isNotEmpty;

  @override
  void dispose() {
    _pencarianController.dispose();
    super.dispose();
  }

  List<FotoDokumentasi> _filterDanUrutkan(List<FotoDokumentasi> sumber) {
    final kataKunci = _kataKunci.trim().toLowerCase();
    final hasil = sumber.where((foto) {
      if (kataKunci.isEmpty) return true;
      return foto.judul.toLowerCase().contains(kataKunci);
    }).toList();

    switch (_urutan) {
      case UrutanFoto.terbaru:
        hasil.sort((a, b) => b.waktuAmbil.compareTo(a.waktuAmbil));
      case UrutanFoto.terlama:
        hasil.sort((a, b) => a.waktuAmbil.compareTo(b.waktuAmbil));
      case UrutanFoto.judulAZ:
        hasil.sort(
          (a, b) => a.judul.toLowerCase().compareTo(b.judul.toLowerCase()),
        );
      case UrutanFoto.judulZA:
        hasil.sort(
          (a, b) => b.judul.toLowerCase().compareTo(a.judul.toLowerCase()),
        );
    }

    return hasil;
  }

  String _labelUrutan(UrutanFoto urutan) {
    switch (urutan) {
      case UrutanFoto.terbaru:
        return 'Waktu: Terbaru';
      case UrutanFoto.terlama:
        return 'Waktu: Terlama';
      case UrutanFoto.judulAZ:
        return 'Judul: A-Z';
      case UrutanFoto.judulZA:
        return 'Judul: Z-A';
    }
  }

  void _aktifkanSeleksi(String id) {
    setState(() {
      _idTerpilih.add(id);
    });
  }

  void _alihSeleksi(String id) {
    setState(() {
      if (_idTerpilih.contains(id)) {
        _idTerpilih.remove(id);
      } else {
        _idTerpilih.add(id);
      }
    });
  }

  void _keluarModeSeleksi() {
    setState(() {
      _idTerpilih.clear();
    });
  }

  FotoDokumentasi? _cariFotoTunggal(List<FotoDokumentasi> daftar) {
    if (_idTerpilih.length != 1) return null;
    final idTarget = _idTerpilih.first;
    for (final foto in daftar) {
      if (foto.id == idTarget) return foto;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<DokumentasiProvider>();
    final sedangMemuat = provider.sedangMemuat;
    final daftarTampil = _filterDanUrutkan(provider.daftarFoto);
    final fotoTunggal = _cariFotoTunggal(provider.daftarFoto);

    return Scaffold(
      appBar: _bangunAppBar(provider, fotoTunggal),
      body: _bangunBody(provider, daftarTampil),
      floatingActionButton: _modeSeleksi
          ? null
          : FloatingActionButton(
              onPressed: sedangMemuat
                  ? null
                  : () => _tampilkanPilihanSumber(context),
              tooltip: 'Tambah foto',
              child: sedangMemuat
                  ? const CircularProgressIndicator()
                  : const Icon(Icons.add_a_photo),
            ),
    );
  }

  PreferredSizeWidget _bangunAppBar(
    DokumentasiProvider provider,
    FotoDokumentasi? fotoTunggal,
  ) {
    if (_modeSeleksi) {
      return AppBar(
        leading: IconButton(
          onPressed: _keluarModeSeleksi,
          icon: const Icon(Icons.close),
          tooltip: 'Batalkan seleksi',
        ),
        title: Text('${_idTerpilih.length} dipilih'),
        backgroundColor: Colors.deepPurple,
        foregroundColor: Colors.white,
        actions: [
          if (fotoTunggal != null)
            IconButton(
              onPressed: () async {
                await _tampilkanDialogUbahJudul(context, fotoTunggal);
                if (mounted) _keluarModeSeleksi();
              },
              icon: const Icon(Icons.edit),
              tooltip: 'Ubah judul',
            ),
          IconButton(
            onPressed: () => _hapusTerpilih(provider),
            icon: const Icon(Icons.delete),
            tooltip: 'Hapus terpilih',
          ),
        ],
      );
    }

    return AppBar(
      title: const Text('Dokumentasi Lapangan'),
      backgroundColor: Colors.deepPurple,
      foregroundColor: Colors.white,
      actions: [
        PopupMenuButton<UrutanFoto>(
          icon: const Icon(Icons.sort),
          tooltip: 'Urutkan foto',
          initialValue: _urutan,
          onSelected: (pilihan) {
            setState(() {
              _urutan = pilihan;
            });
          },
          itemBuilder: (_) => UrutanFoto.values.map((urutan) {
            final aktif = urutan == _urutan;
            return PopupMenuItem<UrutanFoto>(
              value: urutan,
              child: Row(
                children: [
                  Icon(
                    aktif ? Icons.check : Icons.sort,
                    size: 18,
                    color: aktif ? Colors.deepPurple : Colors.grey,
                  ),
                  const SizedBox(width: 8),
                  Text(_labelUrutan(urutan)),
                ],
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _bangunBody(
    DokumentasiProvider provider,
    List<FotoDokumentasi> daftarTampil,
  ) {
    if (provider.kosong) {
      return const EmptyState();
    }

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
          child: TextField(
            controller: _pencarianController,
            onChanged: (nilai) {
              setState(() {
                _kataKunci = nilai;
              });
            },
            decoration: InputDecoration(
              hintText: 'Cari judul foto...',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: _kataKunci.isEmpty
                  ? null
                  : IconButton(
                      onPressed: () {
                        _pencarianController.clear();
                        setState(() {
                          _kataKunci = '';
                        });
                      },
                      icon: const Icon(Icons.close),
                      tooltip: 'Hapus pencarian',
                    ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              isDense: true,
            ),
          ),
        ),
        Expanded(
          child: daftarTampil.isEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(
                      'Tidak ada foto dengan judul "$_kataKunci".',
                      textAlign: TextAlign.center,
                    ),
                  ),
                )
              : GridView.builder(
                  padding: const EdgeInsets.all(16),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                    childAspectRatio: 0.85,
                  ),
                  itemCount: daftarTampil.length,
                  itemBuilder: (context, indeks) {
                    final foto = daftarTampil[indeks];
                    return _itemGaleri(context, provider, foto);
                  },
                ),
        ),
      ],
    );
  }

  Widget _itemGaleri(
    BuildContext context,
    DokumentasiProvider provider,
    FotoDokumentasi foto,
  ) {
    final terpilih = _idTerpilih.contains(foto.id);

    return Dismissible(
      key: ValueKey(foto.id),
      direction:
          _modeSeleksi ? DismissDirection.none : DismissDirection.endToStart,
      background: Container(
        color: Colors.red,
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 16),
        child: const Icon(Icons.delete, color: Colors.white),
      ),
      confirmDismiss: (_) => _konfirmasiHapus(context, foto),
      onDismissed: (_) {
        provider.hapusFoto(foto.id);
        setState(() {
          _idTerpilih.remove(foto.id);
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Foto "${foto.judul}" dihapus')),
        );
      },
      child: FotoCard(
        foto: foto,
        modeSeleksi: _modeSeleksi,
        terpilih: terpilih,
        onTap: () {
          if (_modeSeleksi) {
            _alihSeleksi(foto.id);
          } else {
            _bukaDetail(context, foto);
          }
        },
        onLongPress: () {
          if (_modeSeleksi) {
            _alihSeleksi(foto.id);
          } else {
            _aktifkanSeleksi(foto.id);
          }
        },
        onOpsiPressed: () => _tampilkanOpsi(context, provider, foto),
      ),
    );
  }

  void _bukaDetail(BuildContext context, FotoDokumentasi foto) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => DetailFotoScreen(foto: foto, pathFoto: foto.pathFoto),
      ),
    );
  }

  Future<bool> _konfirmasiHapus(
    BuildContext context,
    FotoDokumentasi foto,
  ) async {
    final hasil = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Hapus Foto'),
        content: Text('Hapus foto "${foto.judul}" dari galeri?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    return hasil ?? false;
  }

  Future<void> _hapusTerpilih(DokumentasiProvider provider) async {
    final jumlah = _idTerpilih.length;
    final yakin = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Hapus Foto Terpilih'),
        content: Text('Hapus $jumlah foto terpilih dari galeri?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );

    if (!(yakin ?? false) || !mounted) return;
    provider.hapusBanyak(_idTerpilih);
    setState(() {
      _idTerpilih.clear();
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('$jumlah foto berhasil dihapus')),
    );
  }

  Future<void> _tampilkanDialogUbahJudul(
    BuildContext context,
    FotoDokumentasi foto,
  ) async {
    final judulBaru = await showDialog<String>(
      context: context,
      builder: (_) => _DialogUbahJudul(judulAwal: foto.judul),
    );

    if (judulBaru == null || !context.mounted) return;
    context.read<DokumentasiProvider>().ubahJudul(foto.id, judulBaru);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Judul diubah menjadi "$judulBaru"')),
    );
  }

  void _tampilkanOpsi(
    BuildContext context,
    DokumentasiProvider provider,
    FotoDokumentasi foto,
  ) {
    showModalBottomSheet<void>(
      context: context,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.visibility),
              title: const Text('Lihat Detail'),
              onTap: () {
                Navigator.of(sheetContext).pop();
                _bukaDetail(context, foto);
              },
            ),
            ListTile(
              leading: const Icon(Icons.edit),
              title: const Text('Ubah Judul'),
              onTap: () {
                Navigator.of(sheetContext).pop();
                _tampilkanDialogUbahJudul(context, foto);
              },
            ),
            ListTile(
              leading: const Icon(Icons.delete),
              title: const Text('Hapus Foto'),
              onTap: () async {
                Navigator.of(sheetContext).pop();
                final yakin = await _konfirmasiHapus(context, foto);
                if (yakin && mounted) {
                  provider.hapusFoto(foto.id);
                  setState(() {
                    _idTerpilih.remove(foto.id);
                  });
                }
              },
            ),
          ],
        ),
      ),
    );
  }

  void _tampilkanPilihanSumber(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_camera),
              title: const Text('Ambil dari Kamera'),
              onTap: () {
                Navigator.of(sheetContext).pop();
                _tambahFoto(context, dariKamera: true);
              },
            ),
            ListTile(
              leading: const Icon(Icons.camera),
              title: const Text('Pratinjau Kamera Langsung'),
              onTap: () {
                Navigator.of(sheetContext).pop();
                _bukaKameraLangsung(context);
              },
            ),
            ListTile(
              leading: const Icon(Icons.photo_library),
              title: const Text('Pilih dari Galeri'),
              onTap: () {
                Navigator.of(sheetContext).pop();
                _tambahFoto(context, dariKamera: false);
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _bukaKameraLangsung(BuildContext context) async {
    final berhasil = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => const KameraPreviewScreen(),
      ),
    );
    if (berhasil == true && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Foto berhasil ditambahkan dari pratinjau kamera'),
        ),
      );
    }
  }

  Future<void> _tambahFoto(
    BuildContext context, {
    required bool dariKamera,
  }) async {
    final status =
        dariKamera ? await mintaIzinKamera() : StatusIzin.diizinkan;
    if (!context.mounted) return;
    if (status == StatusIzin.ditolak) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Izin ditolak. Aktifkan izin untuk melanjutkan.'),
        ),
      );
      return;
    }
    if (status == StatusIzin.ditolakPermanen) {
      await _tampilkanDialogPengaturan(context);
      return;
    }
    final provider = context.read<DokumentasiProvider>();
    if (dariKamera) {
      await provider.tambahDariKamera();
    } else {
      await provider.tambahDariGaleri();
    }
  }

  Future<void> _tampilkanDialogPengaturan(BuildContext context) async {
    final buka = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Izin Diperlukan'),
        content: const Text(
          'Izin kamera/galeri ditolak permanen. '
          'Aktifkan izin melalui Pengaturan aplikasi.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Nanti'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Buka Pengaturan'),
          ),
        ],
      ),
    );
    if (buka ?? false) await bukaPengaturanAplikasi();
  }
}

class _DialogUbahJudul extends StatefulWidget {
  const _DialogUbahJudul({required this.judulAwal});

  final String judulAwal;

  @override
  State<_DialogUbahJudul> createState() => _DialogUbahJudulState();
}

class _DialogUbahJudulState extends State<_DialogUbahJudul> {
  late final TextEditingController _controller;
  String? _pesanError;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.judulAwal);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _simpan() {
    final teks = _controller.text.trim();
    if (teks.isEmpty) {
      setState(() {
        _pesanError = 'Judul foto tidak boleh kosong';
      });
      return;
    }
    Navigator.of(context).pop(teks);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Ubah Judul Foto'),
      content: TextField(
        controller: _controller,
        autofocus: true,
        textInputAction: TextInputAction.done,
        onSubmitted: (_) => _simpan(),
        decoration: InputDecoration(
          labelText: 'Judul foto',
          errorText: _pesanError,
          border: const OutlineInputBorder(),
        ),
        onChanged: (_) {
          if (_pesanError != null) {
            setState(() {
              _pesanError = null;
            });
          }
        },
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Batal'),
        ),
        ElevatedButton(
          onPressed: _simpan,
          child: const Text('Simpan'),
        ),
      ],
    );
  }
}