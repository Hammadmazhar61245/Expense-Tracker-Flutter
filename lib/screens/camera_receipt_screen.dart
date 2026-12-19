import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';

/// Screen 5: Dark "Scan receipt" screen with animated sweeping scan line,
/// dashed mint frame, pulsing mint shutter button, and gallery picker.
/// Uses `image_picker` under the hood so it works reliably on Android & Windows.
class CameraReceiptScreen extends StatefulWidget {
  const CameraReceiptScreen({super.key});

  @override
  State<CameraReceiptScreen> createState() => _CameraReceiptScreenState();
}

class _CameraReceiptScreenState extends State<CameraReceiptScreen>
    with TickerProviderStateMixin {
  final ImagePicker _picker = ImagePicker();
  late final AnimationController _scanController;
  late final AnimationController _pulseController;

  String? _capturedPath;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _scanController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2400),
    )..repeat(reverse: true);

    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _scanController.dispose();
    _pulseController.dispose();
    super.dispose();
  }

  Future<void> _pickImage(ImageSource source) async {
    if (_busy) return;
    setState(() => _busy = true);

    try {
      // On desktop Windows, camera capture via image_picker falls back cleanly
      // to file picker when ImageSource.gallery is used.
      final effectiveSource =
          (Platform.isWindows || Platform.isLinux || Platform.isMacOS)
              ? ImageSource.gallery
              : source;

      final XFile? file = await _picker.pickImage(
        source: effectiveSource,
        imageQuality: 85,
        maxWidth: 1600,
      );

      if (file == null) return;

      // Persist a copy in the app documents folder so the path stays valid.
      final appDir = await getApplicationDocumentsDirectory();
      final receiptsDir = Directory(p.join(appDir.path, 'receipts'));
      if (!receiptsDir.existsSync()) {
        await receiptsDir.create(recursive: true);
      }
      final fileName =
          'receipt_${DateTime.now().millisecondsSinceEpoch}${p.extension(file.path)}';
      final savedFile = await File(file.path).copy(
        p.join(receiptsDir.path, fileName),
      );

      if (mounted) {
        setState(() => _capturedPath = savedFile.path);
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Could not open camera/gallery: $e'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.maybeOf(context)?.disableAnimations ?? false;

    return Scaffold(
      backgroundColor: AppColors.navyDark,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
          child: Column(
            children: [
              // Header
              Row(
                children: [
                  const WireframeBackButton(darkSurface: true),
                  const SizedBox(width: 14),
                  const Text(
                    'Scan receipt',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 22),

              // Viewfinder or captured preview
              Expanded(
                child: _capturedPath != null
                    ? ClipRRect(
                        borderRadius: BorderRadius.circular(22),
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            Image.file(
                              File(_capturedPath!),
                              fit: BoxFit.cover,
                            ),
                            Positioned(
                              top: 12,
                              right: 12,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 6,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.navyDark.withValues(alpha: 0.78),
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: const Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      Icons.check_circle_rounded,
                                      color: AppColors.mint,
                                      size: 16,
                                    ),
                                    SizedBox(width: 6),
                                    Text(
                                      'Receipt ready',
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      )
                    : LayoutBuilder(
                        builder: (context, constraints) {
                          return CustomPaint(
                            painter: _DashedFramePainter(
                              color: AppColors.mint.withValues(alpha: 0.65),
                            ),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(22),
                              child: Stack(
                                children: [
                                  // Subtle inner dark tint
                                  Container(
                                    color: AppColors.navyMid.withValues(alpha: 0.45),
                                  ),
                                  // Animated mint scan line
                                  if (!reduceMotion)
                                    AnimatedBuilder(
                                      animation: _scanController,
                                      builder: (context, _) {
                                        final top = 20 +
                                            _scanController.value *
                                                (constraints.maxHeight - 44);
                                        return Positioned(
                                          top: top,
                                          left: 16,
                                          right: 16,
                                          child: Container(
                                            height: 3,
                                            decoration: BoxDecoration(
                                              color: AppColors.mint,
                                              borderRadius:
                                                  BorderRadius.circular(4),
                                              boxShadow: [
                                                BoxShadow(
                                                  color: AppColors.mint
                                                      .withValues(alpha: 0.7),
                                                  blurRadius: 14,
                                                  spreadRadius: 2,
                                                ),
                                              ],
                                            ),
                                          ),
                                        );
                                      },
                                    ),
                                  Center(
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 24,
                                      ),
                                      child: Column(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Icon(
                                            Icons.document_scanner_outlined,
                                            size: 42,
                                            color: Colors.white
                                                .withValues(alpha: 0.35),
                                          ),
                                          const SizedBox(height: 12),
                                          Text(
                                            'Align the receipt inside the frame',
                                            textAlign: TextAlign.center,
                                            style: TextStyle(
                                              color: Colors.white
                                                  .withValues(alpha: 0.80),
                                              fontSize: 14,
                                              fontWeight: FontWeight.w500,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
              ),

              const SizedBox(height: 26),

              // Bottom controls: Confirm/Retake OR Gallery + Pulsing Shutter
              if (_capturedPath != null)
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.white,
                          side: BorderSide(
                            color: Colors.white.withValues(alpha: 0.35),
                          ),
                          minimumSize: const Size(0, 52),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        onPressed: () => setState(() => _capturedPath = null),
                        child: const Text('Retake'),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      flex: 2,
                      child: ElevatedButton(
                        onPressed: () =>
                            Navigator.of(context).pop(_capturedPath),
                        child: const Text('Use this receipt'),
                      ),
                    ),
                  ],
                )
              else
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    // Gallery button (left)
                    InkWell(
                      onTap: _busy ? null : () => _pickImage(ImageSource.gallery),
                      borderRadius: BorderRadius.circular(16),
                      child: Container(
                        width: 52,
                        height: 52,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: const Icon(
                          Icons.photo_library_outlined,
                          color: Colors.white,
                          size: 24,
                        ),
                      ),
                    ),

                    // Pulsing mint shutter button (center)
                    AnimatedBuilder(
                      animation: _pulseController,
                      builder: (context, child) {
                        final scale = reduceMotion
                            ? 1.0
                            : (1.0 + _pulseController.value * 0.06);
                        return Transform.scale(scale: scale, child: child);
                      },
                      child: GestureDetector(
                        onTap:
                            _busy ? null : () => _pickImage(ImageSource.camera),
                        child: Container(
                          width: 74,
                          height: 74,
                          padding: const EdgeInsets.all(5),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: Colors.white,
                              width: 3.5,
                            ),
                          ),
                          child: Container(
                            decoration: const BoxDecoration(
                              shape: BoxShape.circle,
                              color: AppColors.mint,
                            ),
                            child: _busy
                                ? const Padding(
                                    padding: EdgeInsets.all(18),
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2.5,
                                      color: AppColors.navyDark,
                                    ),
                                  )
                                : const Icon(
                                    Icons.camera_alt_rounded,
                                    color: AppColors.navyDark,
                                    size: 28,
                                  ),
                          ),
                        ),
                      ),
                    ),

                    // Spacer to keep shutter centered
                    const SizedBox(width: 52),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Paints a rounded dashed viewfinder border matching Screen 5.
class _DashedFramePainter extends CustomPainter {
  final Color color;

  const _DashedFramePainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1.8
      ..style = PaintingStyle.stroke;

    final rrect = RRect.fromRectAndRadius(
      Offset.zero & size,
      const Radius.circular(22),
    );
    final path = Path()..addRRect(rrect);

    const dashLength = 8.0;
    const dashGap = 6.0;
    for (final metric in path.computeMetrics()) {
      double distance = 0;
      while (distance < metric.length) {
        canvas.drawPath(
          metric.extractPath(distance, distance + dashLength),
          paint,
        );
        distance += dashLength + dashGap;
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DashedFramePainter oldDelegate) =>
      oldDelegate.color != color;
}
