import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../core/api_exception.dart';
import '../state/analysis_flow_controller.dart';
import 'analysis_screen.dart';

/// FR-11: AI Tarama arayuzu — kamera cercevesi + kose braketleri.
/// Kamera ile cek veya galeriden sec (JPEG/PNG/WebP, en fazla 10 MB).
class PhotoScreen extends StatefulWidget {
  const PhotoScreen({super.key});

  @override
  State<PhotoScreen> createState() => _PhotoScreenState();
}

class _PhotoScreenState extends State<PhotoScreen> {
  final _picker = ImagePicker();
  File? _photo;

  Future<void> _pick(ImageSource source) async {
    try {
      final picked = await _picker.pickImage(
        source: source,
        maxWidth: 2048,
        maxHeight: 2048,
        imageQuality: 85,
      );
      if (picked == null || !mounted) return;
      final file = File(picked.path);
      final size = await file.length();
      // Sozlesme 2.4: 413 Payload Too Large — mumkunse istemcide yakala.
      if (size > 10 * 1024 * 1024) {
        throw const ApiException(
          code: 'FILE_TOO_LARGE',
          message:
              'Fotograf 10 MB sinirini asiyor. Daha kucuk bir fotograf secin.',
        );
      }
      setState(() => _photo = file);
      context.read<AnalysisFlowController>().setPhoto(file);
    } on ApiException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.message)));
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content:
                  Text('Fotograf alinamadi. Izinleri kontrol edin.')),
        );
      }
    }
  }

  void _startAnalysis() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const AnalysisScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Tarama cercevesi
          AspectRatio(
            aspectRatio: 3 / 4,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(24),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  ColoredBox(
                    color: scheme.onSurface.withOpacity(0.85),
                    child: _photo == null
                        ? Icon(Icons.eco_outlined,
                            size: 64, color: Colors.white.withOpacity(0.25))
                        : Image.file(_photo!, fit: BoxFit.cover),
                  ),
                  // Kose braketleri
                  const _ScanCorner(
                      top: 20, left: 20, isTop: true, isLeft: true),
                  const _ScanCorner(
                      top: 20, right: 20, isTop: true, isLeft: false),
                  const _ScanCorner(
                      bottom: 20, left: 20, isTop: false, isLeft: true),
                  const _ScanCorner(
                      bottom: 20, right: 20, isTop: false, isLeft: false),
                  Positioned(
                    top: 16,
                    left: 0,
                    right: 0,
                    child: Text(
                      'Yapragi cerceveye yerlestir',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.9),
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                  if (_photo != null)
                    Positioned(
                      bottom: 16,
                      left: 0,
                      right: 0,
                      child: Center(
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 6),
                          decoration: BoxDecoration(
                            color: Colors.black.withOpacity(0.5),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: const Text('Fotograf hazir',
                              style: TextStyle(
                                  color: Colors.white, fontSize: 12)),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => _pick(ImageSource.camera),
                  icon: const Icon(Icons.photo_camera_outlined),
                  label: const Text('Kamera'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => _pick(ImageSource.gallery),
                  icon: const Icon(Icons.photo_library_outlined),
                  label: const Text('Galeri'),
                ),
              ),
            ],
          ),
          const Spacer(),
          FilledButton.icon(
            onPressed: _photo == null ? null : _startAnalysis,
            style: FilledButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 14),
            ),
            icon: const Icon(Icons.document_scanner_outlined),
            label: const Text('Analizi Baslat'),
          ),
        ],
      ),
    );
  }
}

/// Tarama cercevesinin koselerindeki beyaz L braketleri.
class _ScanCorner extends StatelessWidget {
  final double? top, bottom, left, right;
  final bool isTop, isLeft;
  const _ScanCorner({
    this.top,
    this.bottom,
    this.left,
    this.right,
    required this.isTop,
    required this.isLeft,
  });

  @override
  Widget build(BuildContext context) {
    return Positioned(
      top: top,
      bottom: bottom,
      left: left,
      right: right,
      child: Container(
        width: 32,
        height: 32,
        decoration: BoxDecoration(
          border: Border(
            top: isTop
                ? const BorderSide(color: Colors.white, width: 3)
                : BorderSide.none,
            bottom: !isTop
                ? const BorderSide(color: Colors.white, width: 3)
                : BorderSide.none,
            left: isLeft
                ? const BorderSide(color: Colors.white, width: 3)
                : BorderSide.none,
            right: !isLeft
                ? const BorderSide(color: Colors.white, width: 3)
                : BorderSide.none,
          ),
          borderRadius: BorderRadius.only(
            topLeft: isTop && isLeft ? const Radius.circular(12) : Radius.zero,
            topRight:
                isTop && !isLeft ? const Radius.circular(12) : Radius.zero,
            bottomLeft:
                !isTop && isLeft ? const Radius.circular(12) : Radius.zero,
            bottomRight:
                !isTop && !isLeft ? const Radius.circular(12) : Radius.zero,
          ),
        ),
      ),
    );
  }
}
