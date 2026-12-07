import 'dart:async';

import 'dart:ui';

import 'package:flutter/material.dart';

import 'package:video_player/video_player.dart';
import 'package:camera/camera.dart';

import 'package:vaidya/theme/app_theme.dart';

class _PrescribedMedicine {

  final String name;

  final String dose;

  const _PrescribedMedicine({required this.name, required this.dose});

}

/// ─────────────────────────────────────────────────────────────────────────

/// VIDEO CALL / TELECONSULTATION SCREEN — v3 (demo video)

///   • Plays a pre-recorded demo doctor video once "connected"

///     (assets/videos/doctor_demo.mp4). If the video is missing or fails

///     to load, it falls back to the doctor-initial avatar.

///   • In-call digital prescription sheet (DraggableScrollableSheet)

///   • Pulsing emerald connection dot + "256-bit Encrypted" badge

///   • Fully glassmorphic bottom control bar

///

/// DEMO ONLY: the doctor video is a recording, not a live call. Replace

/// with a real video SDK (Jitsi, Agora, flutter_webrtc) for real calls.

/// ─────────────────────────────────────────────────────────────────────────

class VideoCallScreen extends StatefulWidget {

  final String doctorName;

  const VideoCallScreen({super.key, this.doctorName = 'Dr. Rajesh Sharma'});

  @override

  State<VideoCallScreen> createState() => _VideoCallScreenState();

}

class _VideoCallScreenState extends State<VideoCallScreen> with TickerProviderStateMixin {

  static const String _demoVideoAsset = 'assets/videos/doctor_demo.mp4';

  static const String _videoDoctorName = 'Dr. Rajesh Sharma';

  bool _isMuted = false;

  bool _isCameraOff = false;

  bool _isConnected = false;

  Timer? _timer;

  int _elapsedSeconds = 0;

  VideoPlayerController? _videoController;

  bool _videoReady = false;
  CameraController? _cameraController;
  List<CameraDescription> _cameras = [];
  int _cameraIndex = 0;
  bool _cameraReady = false;

  late final AnimationController _pulseController;

  late final AnimationController _flipController;

  late final Animation<double> _flipAnimation;

  static const String _diagnosisNotes =

      'Patient presents with mild seasonal fever and sore throat, likely '

      'viral. No signs of bacterial infection. Advised rest, fluids, and '

      'follow-up if symptoms persist beyond 4 days.';

  static const List<_PrescribedMedicine> _medicines = [

    _PrescribedMedicine(name: 'Paracetamol 500mg', dose: '1-0-1, after food'),

    _PrescribedMedicine(name: 'Cetirizine 10mg', dose: '0-0-1, at night'),

    _PrescribedMedicine(name: 'ORS Sachets', dose: 'As needed, with water'),

  ];

  @override

  void initState() {

    super.initState();

    _pulseController = AnimationController(

      vsync: this,

      duration: const Duration(milliseconds: 1200),

    )..repeat(reverse: true);

    _flipController = AnimationController(

      vsync: this,

      duration: const Duration(milliseconds: 400),

    );

    _flipAnimation = Tween<double>(begin: 0, end: 1).animate(

      CurvedAnimation(parent: _flipController, curve: Curves.easeInOutBack),

    );

    // Demo video plays only for Dr. Rajesh Sharma; other doctors show the avatar.

    if (widget.doctorName == _videoDoctorName) _initDemoVideo();
    _initCamera();

    // Simulate connecting, then start the call timer and the doctor video.

    Future.delayed(const Duration(milliseconds: 2500), () {

      if (!mounted) return;

      setState(() => _isConnected = true);

      if (_videoReady) _videoController?.play();

      _timer = Timer.periodic(const Duration(seconds: 1), (_) {

        if (mounted) setState(() => _elapsedSeconds++);

      });

    });

  }

  Future<void> _initDemoVideo() async {

    try {

      final controller = VideoPlayerController.asset(_demoVideoAsset);

      _videoController = controller;

      await controller.initialize();

      await controller.setLooping(true);

      if (!mounted) return;

      setState(() => _videoReady = true);

      // If the "call" already connected while the video was loading.

      if (_isConnected) controller.play();

    } catch (_) {

      // Video missing or unsupported: keep the avatar fallback.

      if (mounted) setState(() => _videoReady = false);

    }

  }

  Future<void> _initCamera() async {
    try {
      _cameras = await availableCameras();
      if (_cameras.isEmpty) return;
      final frontIndex = _cameras.indexWhere(
        (camera) => camera.lensDirection == CameraLensDirection.front,
      );
      _cameraIndex = frontIndex >= 0 ? frontIndex : 0;
      await _startCamera();
    } catch (_) {
      if (mounted) setState(() => _cameraReady = false);
    }
  }

  Future<void> _startCamera() async {
    if (_cameras.isEmpty || _isCameraOff) return;
    final oldController = _cameraController;
    _cameraController = null;
    if (oldController != null) await oldController.dispose();

    final controller = CameraController(
      _cameras[_cameraIndex],
      ResolutionPreset.medium,
      enableAudio: false,
    );
    _cameraController = controller;
    try {
      await controller.initialize();
      if (!mounted) {
        await controller.dispose();
        return;
      }
      setState(() => _cameraReady = true);
    } catch (_) {
      if (mounted) setState(() => _cameraReady = false);
    }
  }

  Future<void> _toggleCamera() async {
    if (_isCameraOff) {
      setState(() => _isCameraOff = false);
      await _startCamera();
    } else {
      setState(() {
        _isCameraOff = true;
        _cameraReady = false;
      });
      final controller = _cameraController;
      _cameraController = null;
      await controller?.dispose();
    }
  }

  @override
  void dispose() {

    _timer?.cancel();

    _videoController?.dispose();
    _cameraController?.dispose();

    _pulseController.dispose();

    _flipController.dispose();

    super.dispose();

  }

  String get _formattedDuration {

    final minutes = (_elapsedSeconds ~/ 60).toString().padLeft(2, '0');

    final seconds = (_elapsedSeconds % 60).toString().padLeft(2, '0');

    return '$minutes:$seconds';

  }

  Future<void> _handleCameraFlip() async {
    _flipController.forward(from: 0);
    if (_cameras.length < 2 || _isCameraOff) return;
    final currentDirection = _cameras[_cameraIndex].lensDirection;
    final nextIndex = _cameras.indexWhere(
      (camera) => camera.lensDirection != currentDirection,
    );
    if (nextIndex >= 0) {
      _cameraIndex = nextIndex;
      await _startCamera();
    }
  }

  @override

  Widget build(BuildContext context) {

    return Scaffold(

      backgroundColor: const Color(0xFF0C1416),

      body: Stack(

        children: [

          _buildDoctorFeed(),

          SafeArea(child: _buildTopInfo()),

          SafeArea(child: _buildSelfPreview()),

          SafeArea(child: _buildControlBar()),

        ],

      ),

    );

  }

  // ── Full-screen doctor feed: demo video, or avatar fallback ─────────

  Widget _buildDoctorFeed() {

    final showVideo = _isConnected &&

        _videoReady &&

        _videoController != null &&

        _videoController!.value.isInitialized;

    if (showVideo) {

      final size = _videoController!.value.size;

      return SizedBox(

        width: double.infinity,

        height: double.infinity,

        child: Stack(

          fit: StackFit.expand,

          children: [

            // Video fills the screen (cropped to cover, like a real call).

            FittedBox(

              fit: BoxFit.cover,

              child: SizedBox(

                width: size.width,

                height: size.height,

                child: VideoPlayer(_videoController!),

              ),

            ),

            // Dark gradient at top and bottom so text/buttons stay readable.

            DecoratedBox(

              decoration: BoxDecoration(

                gradient: LinearGradient(

                  begin: Alignment.topCenter,

                  end: Alignment.bottomCenter,

                  colors: [

                    Colors.black.withOpacity(0.55),

                    Colors.transparent,

                    Colors.transparent,

                    Colors.black.withOpacity(0.6),

                  ],

                  stops: const [0.0, 0.25, 0.7, 1.0],

                ),

              ),

            ),

          ],

        ),

      );

    }

    return Container(

      width: double.infinity,

      height: double.infinity,

      decoration: const BoxDecoration(

        gradient: LinearGradient(

          begin: Alignment.topCenter,

          end: Alignment.bottomCenter,

          colors: [Color(0xFF1B2426), Color(0xFF0C1416)],

        ),

      ),

      child: Center(

        child: Column(

          mainAxisSize: MainAxisSize.min,

          children: [

            SizedBox(

              width: 116,

              height: 116,

              child: Stack(

                alignment: Alignment.center,

                children: [

                  if (!_isConnected)

                    const SizedBox(

                      width: 116,

                      height: 116,

                      child: CircularProgressIndicator(

                        strokeWidth: 2.5,

                        color: VaidyaAppColors.cyanAccent,

                      ),

                    )

                  else

                    AnimatedBuilder(

                      animation: _pulseController,

                      builder: (context, child) {

                        return Container(

                          width: 116,

                          height: 116,

                          decoration: BoxDecoration(

                            shape: BoxShape.circle,

                            border: Border.all(

                              color: VaidyaAppColors.emerald

                                  .withOpacity(0.5 - _pulseController.value * 0.4),

                              width: 2,

                            ),

                          ),

                        );

                      },

                    ),

                  CircleAvatar(

                    radius: 48,

                    backgroundColor: VaidyaAppColors.deepTeal.withOpacity(0.3),

                    child: Text(

                      widget.doctorName.split(' ').last[0],

                      style: const TextStyle(

                          fontSize: 34, color: Colors.white, fontWeight: FontWeight.w700),

                    ),

                  ),

                ],

              ),

            ),

            const SizedBox(height: 18),

            Text(widget.doctorName, style: const TextStyle(color: Colors.white70, fontSize: 14)),

            const SizedBox(height: 4),

            Text(

              _isConnected ? 'Video connected' : 'Establishing Secure WebRTC Connection...',

              textAlign: TextAlign.center,

              style: const TextStyle(color: Colors.white38, fontSize: 11),

            ),

          ],

        ),

      ),

    );

  }

  // ── Top info: animated status pill + encryption badge + doctor name ──

  Widget _buildTopInfo() {

    return Padding(

      padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),

      child: Column(

        crossAxisAlignment: CrossAxisAlignment.start,

        children: [

          Row(

            children: [

              _buildStatusPill(),

              const Spacer(),

              Text(

                widget.doctorName,

                style: const TextStyle(

                    color: Colors.white, fontSize: 14, fontWeight: FontWeight.w600),

              ),

            ],

          ),

          const SizedBox(height: 8),

          _buildEncryptionBadge(),

        ],

      ),

    );

  }

  Widget _buildStatusPill() {

    final color = _isConnected ? VaidyaAppColors.emerald : const Color(0xFFE8A93A);

    return Container(

      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),

      decoration: BoxDecoration(

        color: Colors.black.withOpacity(0.4),

        borderRadius: BorderRadius.circular(20),

        border: Border.all(color: color.withOpacity(0.4)),

      ),

      child: Row(

        mainAxisSize: MainAxisSize.min,

        children: [

          AnimatedBuilder(

            animation: _pulseController,

            builder: (context, child) {

              final scale = _isConnected ? 0.8 + (_pulseController.value * 0.6) : 1.0;

              final opacity = _isConnected ? 1.0 - (_pulseController.value * 0.5) : 1.0;

              return Opacity(

                opacity: opacity,

                child: Transform.scale(

                  scale: scale,

                  child: Container(

                    width: 7,

                    height: 7,

                    decoration: BoxDecoration(color: color, shape: BoxShape.circle),

                  ),

                ),

              );

            },

          ),

          const SizedBox(width: 6),

          Text(

            _isConnected ? _formattedDuration : 'Connecting',

            style: TextStyle(color: color, fontSize: 11.5, fontWeight: FontWeight.w600),

          ),

        ],

      ),

    );

  }

  Widget _buildEncryptionBadge() {

    return Row(

      children: [

        Icon(Icons.lock_outline_rounded, color: Colors.white.withOpacity(0.5), size: 12),

        const SizedBox(width: 5),

        Text(

          '256-bit Encrypted',

          style: TextStyle(color: Colors.white.withOpacity(0.5), fontSize: 10.5),

        ),

      ],

    );

  }

  // ── Floating self-camera preview ─────────────────────────────────────

  Widget _buildSelfPreview() {

    return Align(

      alignment: Alignment.topRight,

      child: Padding(

        padding: const EdgeInsets.fromLTRB(0, 68, 20, 0),

        child: AnimatedBuilder(

          animation: _flipAnimation,

          builder: (context, child) {

            final scaleX = (1 - _flipAnimation.value * 2).abs();

            return Transform(

              alignment: Alignment.center,

              transform: Matrix4.identity()..scale(scaleX, 1.0),

              child: child,

            );

          },

          child: Container(

            width: 96,

            height: 130,

            decoration: BoxDecoration(

              color: const Color(0xFF2A3538),

              borderRadius: BorderRadius.circular(14),

              border: Border.all(color: Colors.white24, width: 1.2),

              boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.4), blurRadius: 12)],

            ),

            child: ClipRRect(
              borderRadius: BorderRadius.circular(13),
              child: _isCameraOff
                  ? const Center(
                      child: Icon(
                        Icons.videocam_off_rounded,
                        color: Colors.white38,
                        size: 30,
                      ),
                    )
                  : (_cameraReady &&
                          _cameraController != null &&
                          _cameraController!.value.isInitialized)
                      ? SizedBox.expand(
                          child: CameraPreview(_cameraController!),
                        )
                      : const Center(
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: VaidyaAppColors.emerald,
                          ),
                        ),
            ),
          ),

        ),

      ),

    );

  }

  // ── Glassmorphic bottom control bar ─────────────────────────────────

  Widget _buildControlBar() {

    return Align(

      alignment: Alignment.bottomCenter,

      child: Padding(

        padding: const EdgeInsets.only(bottom: 28),

        child: ClipRRect(

          borderRadius: BorderRadius.circular(40),

          child: BackdropFilter(

            filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),

            child: Container(

              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),

              decoration: BoxDecoration(

                color: Colors.white.withOpacity(0.12),

                borderRadius: BorderRadius.circular(40),

                border: Border.all(color: Colors.white.withOpacity(0.2)),

              ),

              child: Row(

                mainAxisSize: MainAxisSize.min,

                children: [

                  _controlButton(

                    icon: _isMuted ? Icons.mic_off_rounded : Icons.mic_rounded,

                    active: _isMuted,

                    onTap: () => setState(() => _isMuted = !_isMuted),

                  ),

                  const SizedBox(width: 12),

                  _controlButton(

                    icon: Icons.cameraswitch_rounded,

                    active: false,

                    onTap: _handleCameraFlip,

                  ),

                  const SizedBox(width: 12),

                  _controlButton(

                    icon: Icons.description_outlined,

                    active: false,

                    onTap: () => _showRxNotesSheet(context),

                  ),

                  const SizedBox(width: 12),

                  _controlButton(

                    icon: _isCameraOff ? Icons.videocam_off_rounded : Icons.videocam_rounded,

                    active: _isCameraOff,

                    onTap: _toggleCamera,

                  ),

                  const SizedBox(width: 12),

                  GestureDetector(

                    onTap: () => Navigator.of(context).pop(),

                    child: Container(

                      width: 50,

                      height: 50,

                      decoration: const BoxDecoration(

                        color: VaidyaAppColors.error,

                        shape: BoxShape.circle,

                      ),

                      child: const Icon(Icons.call_end_rounded, color: Colors.white, size: 22),

                    ),

                  ),

                ],

              ),

            ),

          ),

        ),

      ),

    );

  }

  Widget _controlButton({

    required IconData icon,

    required bool active,

    required VoidCallback onTap,

  }) {

    return GestureDetector(

      onTap: onTap,

      child: Container(

        width: 46,

        height: 46,

        decoration: BoxDecoration(

          color: active ? Colors.white : Colors.white.withOpacity(0.12),

          shape: BoxShape.circle,

        ),

        child: Icon(icon, color: active ? const Color(0xFF0C1416) : Colors.white, size: 19),

      ),

    );

  }

  // ── Rx Notes: glassmorphic draggable prescription sheet ─────────────

  void _showRxNotesSheet(BuildContext context) {

    showModalBottomSheet(

      context: context,

      backgroundColor: Colors.transparent,

      isScrollControlled: true,

      builder: (context) => DraggableScrollableSheet(

        initialChildSize: 0.55,

        minChildSize: 0.35,

        maxChildSize: 0.9,

        expand: false,

        builder: (context, scrollController) {

          return ClipRRect(

            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),

            child: BackdropFilter(

              filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),

              child: Container(

                decoration: BoxDecoration(

                  color: const Color(0xFF1B2426).withOpacity(0.9),

                  borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),

                  border: Border(

                    top: BorderSide(color: Colors.white.withOpacity(0.15)),

                  ),

                ),

                child: ListView(

                  controller: scrollController,

                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),

                  children: [

                    Center(

                      child: Container(

                        width: 40,

                        height: 4,

                        margin: const EdgeInsets.only(bottom: 20),

                        decoration: BoxDecoration(

                          color: Colors.white24,

                          borderRadius: BorderRadius.circular(4),

                        ),

                      ),

                    ),

                    const Row(

                      children: [

                        Icon(Icons.description_outlined,

                            color: VaidyaAppColors.emerald, size: 20),

                        SizedBox(width: 10),

                        Text(

                          'Consultation Notes',

                          style: TextStyle(

                              color: Colors.white, fontSize: 16, fontWeight: FontWeight.w700),

                        ),

                      ],

                    ),

                    const SizedBox(height: 14),

                    Text(

                      _diagnosisNotes,

                      style: TextStyle(

                          color: Colors.white.withOpacity(0.75), fontSize: 12.5, height: 1.6),

                    ),

                    const SizedBox(height: 24),

                    const Text(

                      'Prescribed Medicines',

                      style: TextStyle(

                          color: Colors.white, fontSize: 14, fontWeight: FontWeight.w700),

                    ),

                    const SizedBox(height: 12),

                    ..._medicines.map((med) => _buildMedicineTile(med)),

                    const SizedBox(height: 20),

                    SizedBox(

                      width: double.infinity,

                      child: ElevatedButton.icon(

                        onPressed: () {

                          ScaffoldMessenger.of(context).showSnackBar(

                            const SnackBar(content: Text('Preparing your prescription PDF...')),

                          );

                        },

                        style: ElevatedButton.styleFrom(

                          backgroundColor: VaidyaAppColors.emerald,

                          foregroundColor: const Color(0xFF0C1416),

                          padding: const EdgeInsets.symmetric(vertical: 14),

                        ),

                        icon: const Icon(Icons.download_rounded, size: 18),

                        label: const Text('Download Digital Rx PDF',

                            style: TextStyle(fontWeight: FontWeight.w700)),

                      ),

                    ),

                  ],

                ),

              ),

            ),

          );

        },

      ),

    );

  }

  Widget _buildMedicineTile(_PrescribedMedicine medicine) {

    return Container(

      margin: const EdgeInsets.only(bottom: 10),

      padding: const EdgeInsets.all(12),

      decoration: BoxDecoration(

        color: Colors.white.withOpacity(0.06),

        borderRadius: BorderRadius.circular(12),

        border: Border.all(color: Colors.white.withOpacity(0.08)),

      ),

      child: Row(

        children: [

          Container(

            width: 34,

            height: 34,

            decoration: BoxDecoration(

              color: VaidyaAppColors.emerald.withOpacity(0.15),

              borderRadius: BorderRadius.circular(10),

            ),

            child: const Icon(Icons.medication_rounded, color: VaidyaAppColors.emerald, size: 17),

          ),

          const SizedBox(width: 12),

          Expanded(

            child: Text(

              medicine.name,

              style:

                  const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w600),

            ),

          ),

          Container(

            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),

            decoration: BoxDecoration(

              color: VaidyaAppColors.cyanAccent.withOpacity(0.15),

              borderRadius: BorderRadius.circular(20),

            ),

            child: Text(

              medicine.dose,

              style: const TextStyle(

                  color: VaidyaAppColors.cyanAccent, fontSize: 10, fontWeight: FontWeight.w600),

            ),

          ),

        ],

      ),

    );

  }

}