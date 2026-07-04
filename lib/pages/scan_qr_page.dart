import 'dart:io';
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

class ScanQRPage extends StatefulWidget {
  const ScanQRPage({super.key});

  @override
  State<ScanQRPage> createState() => _ScanQRPageState();
}

class _ScanQRPageState extends State<ScanQRPage> {
  final MobileScannerController _controller = MobileScannerController();
  final ImagePicker _picker = ImagePicker();

  String? _scannedResult;
  File? _uploadedImage; // hanya terisi jika hasil scan berasal dari upload
  bool _torchOn = false;
  bool _isLocked = false; // true saat layar "freeze" menampilkan hasil
  bool _isProcessingUpload = false;

  bool get _isUrl {
    if (_scannedResult == null) return false;
    final uri = Uri.tryParse(_scannedResult!);
    return uri != null && (uri.scheme == 'http' || uri.scheme == 'https');
  }

  // ---------- Scan via kamera ----------
  void _onDetect(BarcodeCapture capture) {
    if (_isLocked) return;
    final barcode = capture.barcodes.first.rawValue;
    if (barcode != null && barcode.isNotEmpty) {
      _lockResult(data: barcode, imageFile: null);
    }
  }

  // ---------- Scan via upload gambar dari galeri ----------
  Future<void> _pickImageAndScan() async {
    try {
      final XFile? file = await _picker.pickImage(source: ImageSource.gallery);
      if (file == null) return;

      setState(() => _isProcessingUpload = true);

      final bool found = await _controller.analyzeImage(file.path);

      if (!mounted) return;

      if (!found) {
        _showSnackBar('QR Code tidak ditemukan pada gambar tersebut',
            isError: true);
      }
    } catch (e) {
      _showSnackBar('Gagal memproses gambar: $e', isError: true);
    } finally {
      if (mounted) setState(() => _isProcessingUpload = false);
    }
  }

  /// Membekukan (freeze) layar dan menampilkan kartu hasil scan.
  void _lockResult({required String data, File? imageFile}) {
    setState(() {
      _scannedResult = data;
      _uploadedImage = imageFile;
      _isLocked = true;
    });
    _controller.stop();
  }

  void _scanAgain() {
    setState(() {
      _scannedResult = null;
      _uploadedImage = null;
      _isLocked = false;
    });
    _controller.start();
  }

  void _copyResult() {
    if (_scannedResult == null) return;
    Clipboard.setData(ClipboardData(text: _scannedResult!));
    _showSnackBar('Hasil disalin ke clipboard');
  }

  Future<void> _openLink() async {
    if (_scannedResult == null) return;
    final uri = Uri.tryParse(_scannedResult!);
    if (uri == null) return;
    final launched =
        await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!launched && mounted) {
      _showSnackBar('Tidak dapat membuka tautan', isError: true);
    }
  }

  void _showSnackBar(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? Colors.red.shade600 : null,
      ),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      backgroundColor: const Color(0xFF0C255F),
      body: Stack(
        children: [
          // Kamera scanner
          MobileScanner(
            controller: _controller,
            onDetect: _onDetect,
          ),

          if (!_isLocked)
            Align(
              alignment: const Alignment(0, -0.6),
              child: _ScannerOverlay(borderColor: Colors.white),
            ),

          // AppBar transparan kustom
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              child: Row(
                children: [
                  _CircleIconButton(
                    icon: Icons.arrow_back_rounded,
                    onTap: () => Navigator.pop(context),
                  ),
                  const Spacer(),
                  const Text(
                    'Scan QR Code',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                      fontSize: 16,
                    ),
                  ),
                  const Spacer(),
if (!_isLocked)
                                _CircleIconButton(
                                  icon: _torchOn
                                      ? Icons.flash_on_rounded
                                      : Icons.flash_off_rounded,
                                  onTap: () {
                                    _controller.toggleTorch();
                                    setState(() => _torchOn = !_torchOn);
                                  },
                                )
                  else
                    const SizedBox(width: 42),
                ],
              ),
            ),
          ),

          // Instruksi + tombol upload gambar (hanya saat belum ada hasil)
          if (!_isLocked)
            Positioned(
              bottom: 0,
              left: 0,
              right: 0,
              child: SafeArea(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'Arahkan kamera ke QR Code',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 230),
                          fontSize: 14,
                        ),
                      ),
                      const SizedBox(height: 18),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          onPressed:
                              _isProcessingUpload ? null : _pickImageAndScan,
                          icon: _isProcessingUpload
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : const Icon(Icons.image_rounded),
                          label: Text(_isProcessingUpload
                              ? 'Memindai gambar...'
                              : 'Upload Gambar QR Code'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF2F6FED),
                            foregroundColor: Colors.white,
                            padding:
                                const EdgeInsets.symmetric(vertical: 16),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),

          // ----- FREEZE LAYAR: overlay blur + kartu hasil scan -----
          if (_isLocked) ...[
            Positioned.fill(
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                child: Container(color: Colors.black.withValues(alpha: 141)),
              ),
            ),
            Align(
              alignment: const Alignment(0, -0.15),
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 40),
                child: Container(
                  padding: const EdgeInsets.all(22),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(24),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 64),
                        blurRadius: 24,
                        offset: const Offset(0, 10),
                      ),
                    ],
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: const Color(0xFF2F6FED).withValues(alpha: 28),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          Icons.check_circle_rounded,
                          color: const Color(0xFF2F6FED),
                          size: 28,
                        ),
                      ),
                      const SizedBox(height: 12),
                      const Text(
                        'QR Code Berhasil Dipindai',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF1A1A2E),
                        ),
                      ),
                      const SizedBox(height: 18),

                      // Tampilkan gambar QR:
                      // - jika hasil dari upload -> tampilkan gambar aslinya
                      // - jika hasil dari kamera -> tampilkan ulang QR dari data
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          border: Border.all(color: colorScheme.primary.withValues(alpha: 0.14)),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: _uploadedImage != null
                            ? ClipRRect(
                                borderRadius: BorderRadius.circular(8),
                                child: Image.file(
                                  _uploadedImage!,
                                  width: 180,
                                  height: 180,
                                  fit: BoxFit.cover,
                                ),
                              )
                            : QrImageView(
                                data: _scannedResult ?? '',
                                version: QrVersions.auto,
                                size: 180,
                                backgroundColor: Colors.white,
                                eyeStyle: QrEyeStyle(
                                  eyeShape: QrEyeShape.square,
                                  color: const Color(0xFF2F6FED),
                                ),
                                dataModuleStyle: QrDataModuleStyle(
                                  dataModuleShape: QrDataModuleShape.square,
                                  color: const Color(0xFF2F6FED),
                                ),
                              ),
                      ),
                      const SizedBox(height: 18),

                      Align(
                        alignment: Alignment.centerLeft,
                        child: Text(
                          _isUrl ? 'Tautan (Link):' : 'Isi QR Code:',
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: colorScheme.primary,
                          ),
                        ),
                       ),
                      const SizedBox(height: 6),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF5F7FB),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: const Color(0xFF2F6FED).withValues(alpha: 0.18),
                            width: 1.2,
                          ),
                        ),
                        child: Text(
                          _scannedResult ?? '',
                          style: TextStyle(
                            fontSize: 13.5,
                            color: const Color(0xFF2F6FED),
                            decoration:
                                _isUrl ? TextDecoration.underline : null,
                          ),
                        ),
                      ),
                      const SizedBox(height: 18),

                      Align(
                        alignment: Alignment.centerLeft,
                        child: Text(
                          _isUrl ? 'Tautan (Link):' : 'Isi QR Code:',
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: const Color(0xFF2F6FED),
                          ),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF5F7FB),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: const Color(0xFF2F6FED).withValues(alpha: 0.18),
                            width: 1.2,
                          ),
                        ),
                        child: Text(
                          _scannedResult ?? '',
                          style: TextStyle(
                            fontSize: 13.5,
                            color: const Color(0xFF2F6FED),
                            decoration:
                                _isUrl ? TextDecoration.underline : null,
                          ),
                        ),
                      ),
                      const SizedBox(height: 18),

                      if (_isUrl) ...[
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton.icon(
                            onPressed: _openLink,
                            icon: const Icon(Icons.open_in_new_rounded,
                                size: 18),
                            label: const Text('Buka Tautan'),
                             style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFF2F6FED),
                                foregroundColor: Colors.white,
                                padding:
                                    const EdgeInsets.symmetric(vertical: 14),
                              ),
                           ),
                         ),
                        const SizedBox(height: 10),
                      ],

                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: _copyResult,
                              icon: const Icon(Icons.copy_rounded, size: 18),
                              label: const Text('Salin'),
                              style: OutlinedButton.styleFrom(
                                padding:
                                    const EdgeInsets.symmetric(vertical: 14),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              side: BorderSide(
                                color: const Color(0xFF2F6FED).withValues(alpha: 60),
                              ),
                              foregroundColor: const Color(0xFF2F6FED),
                            ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: ElevatedButton.icon(
                              onPressed: _scanAgain,
                              icon: const Icon(
                                  Icons.qr_code_scanner_rounded,
                                  size: 18),
                              label: const Text('Scan Lagi'),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFF2F6FED),
                                foregroundColor: Colors.white,
                                padding:
                                    const EdgeInsets.symmetric(vertical: 14),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Tombol bundar transparan untuk kontrol di atas kamera (back, flash, dsb).
class _CircleIconButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;

  const _CircleIconButton({
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(24),
      child: Container(
        width: 42,
        height: 42,
        decoration: BoxDecoration(
          color: const Color(0xFF2F6FED),
          shape: BoxShape.circle,
        ),
        child: Icon(icon, color: Colors.white, size: 22),
      ),
    );
  }
}

class _ScannerOverlay extends StatelessWidget {
  final Color borderColor;

  const _ScannerOverlay({required this.borderColor});

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Center(
        child: Container(
          width: 260,
          height: 260,
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.15),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: Colors.white, width: 3),
          ),
          child: CustomPaint(
            painter: _CornerPainter(color: Colors.white),
          ),
        ),
      ),
    );
  }
}

class _CornerPainter extends CustomPainter {
  final Color color;
  _CornerPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 5
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    const len = 26.0;

    canvas.drawLine(const Offset(0, 0), const Offset(len, 0), paint);
    canvas.drawLine(const Offset(0, 0), const Offset(0, len), paint);

    canvas.drawLine(Offset(size.width, 0), Offset(size.width - len, 0), paint);
    canvas.drawLine(Offset(size.width, 0), Offset(size.width, len), paint);

    canvas.drawLine(Offset(0, size.height), Offset(len, size.height), paint);
    canvas.drawLine(
        Offset(0, size.height), Offset(0, size.height - len), paint);

    canvas.drawLine(Offset(size.width, size.height),
        Offset(size.width - len, size.height), paint);
    canvas.drawLine(Offset(size.width, size.height),
        Offset(size.width, size.height - len), paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}