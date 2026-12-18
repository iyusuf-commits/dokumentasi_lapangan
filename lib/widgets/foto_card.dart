import 'dart:io';

import 'package:flutter/material.dart';

import '../models/foto_dokumentasi.dart';

/// Kartu satu foto pada galeri dokumentasi beserta status seleksi.
class FotoCard extends StatelessWidget {
  const FotoCard({
    super.key,
    required this.foto,
    required this.onTap,
    this.onLongPress,
    this.onOpsiPressed,
    this.modeSeleksi = false,
    this.terpilih = false,
  });

  final FotoDokumentasi foto;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;
  final VoidCallback? onOpsiPressed;
  final bool modeSeleksi;
  final bool terpilih;

  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: terpilih
            ? const BorderSide(color: Colors.deepPurple, width: 2.5)
            : BorderSide.none,
      ),
      child: InkWell(
        onTap: onTap,
        onLongPress: onLongPress,
        child: Stack(
          fit: StackFit.expand,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: Image.file(
                    File(foto.pathFoto),
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) {
                      return const Center(
                        child: Icon(Icons.broken_image, size: 40),
                      );
                    },
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 6,
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          foto.judul,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ),
                      if (!modeSeleksi && onOpsiPressed != null)
                        InkWell(
                          borderRadius: BorderRadius.circular(16),
                          onTap: onOpsiPressed,
                          child: const Padding(
                            padding: EdgeInsets.all(4),
                            child: Icon(Icons.more_vert, size: 18),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
            if (terpilih)
              const Positioned.fill(
                child: ColoredBox(color: Color(0x40673AB7)),
              ),
            if (modeSeleksi)
              Positioned(
                top: 8,
                right: 8,
                child: Container(
                  decoration: BoxDecoration(
                    color: terpilih ? Colors.white : Colors.black45,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    terpilih
                        ? Icons.check_circle
                        : Icons.radio_button_unchecked,
                    color: terpilih ? Colors.deepPurple : Colors.white,
                    size: 24,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}