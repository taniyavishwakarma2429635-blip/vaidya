import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';

/// ─────────────────────────────────────────────────────────────────────────
/// LIVE CAMERA PREVIEW
/// A reusable widget that opens the device's real back camera and shows a
/// live feed inside the app (not the native camera app) — used by
/// Document Scanner and the Medicine Cabinet's "Scan Strip" sheet.
///
/// Usage:
///   LiveCameraPreview(
///     overlay: MyScannerFrameWidget(),          // drawn on top of the feed
///     onControllerReady: (controller) => _controller = controller,
///   )
/// The parent screen keeps its own capture button and calls
/// `controller.takePicture()` on tap — this widget only owns camera
/// lifecycle (init/permission/dispose), not the capture UI.
/// ─────────────────────────────────────────────────────────────────────────
class LiveCameraPreview extends StatefulWidget {
  final Widget? overlay;
  final void Function(CameraController controller) onControllerReady;
  final double borderRadius;

  const LiveCameraPreview({
    super.key,
    required this.onControllerReady,
    this.overlay,
    this.borderRadius = 14,
  });

  @override
  State<LiveCameraPreview> createState() => _LiveCameraPreviewState();
}

class _LiveCameraPreviewState extends State<LiveCameraPreview> {
  CameraController? _controller;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _setup();
  }

  Future<void> _setup() async {
    final status = await Permission.camera.status;
    if (!status.isGranted) {
      final result = await Permission.camera.request();
      if (!result.isGranted) {
        if (!mounted) return;
        setState(() => _errorMessage = 'Camera permission was denied.');
        return;
      }
    }

    try {
      final cameras = await availableCameras();
      if (cameras.isEmpty) {
        if (!mounted) return;
        setState(() => _errorMessage = 'No camera found on this device.');
        return;
      }

      final backCamera = cameras.firstWhere(
        (c) => c.lensDirection == CameraLensDirection.back,
        orElse: () => cameras.first,
      );

      final controller = CameraController(
        backCamera,
        ResolutionPreset.medium,
        enableAudio: false,
      );

      await controller.initialize();
      if (!mounted) {
        controller.dispose();
        return;
      }

      setState(() => _controller = controller);
      widget.onControllerReady(controller);
    } catch (e) {
      if (!mounted) return;
      setState(() => _errorMessage = 'Could not start the camera. Please try again.');
    }
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(widget.borderRadius),
      child: Container(
        color: const Color(0xFF1B2426),
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (_errorMessage != null)
              Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(
                    _errorMessage!,
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.white70, fontSize: 12),
                  ),
                ),
              )
            else if (_controller == null || !_controller!.value.isInitialized)
              const Center(
                child: CircularProgressIndicator(color: Colors.white54),
              )
            else
              LayoutBuilder(
                builder: (context, constraints) {
                  // Standard "cover fit" trick: scale the camera's native
                  // preview size up to fill the available box, cropping
                  // any overflow, instead of showing it letterboxed.
                  return OverflowBox(
                    alignment: Alignment.center,
                    child: FittedBox(
                      fit: BoxFit.cover,
                      child: SizedBox(
                        width: _controller!.value.previewSize?.height ?? constraints.maxWidth,
                        height: _controller!.value.previewSize?.width ?? constraints.maxHeight,
                        child: CameraPreview(_controller!),
                      ),
                    ),
                  );
                },
              ),
            if (widget.overlay != null) widget.overlay!,
          ],
        ),
      ),
    );
  }
}