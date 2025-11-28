import 'package:flutter/material.dart';
import 'package:camera/camera.dart';
import 'package:matamuseo/screens/home/welcome.dart';
import 'package:matamuseo/screens/visitor/map_screen.dart';
import 'package:matamuseo/screens/visitor/about.dart';
import 'package:matamuseo/screens/visitor/history.dart';
import 'package:curved_navigation_bar/curved_navigation_bar.dart';
import 'package:pytorch_lite/pytorch_lite.dart';
import 'package:flutter/services.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'dart:convert';

// Define the TtsState enum here, as it's not defined in the package itself.
enum TtsState { playing, stopped, paused, continued }

class VisitorAccessScreen extends StatefulWidget {
  const VisitorAccessScreen({super.key});

  @override
  State<VisitorAccessScreen> createState() => _VisitorAccessScreenState();
}

class _VisitorAccessScreenState extends State<VisitorAccessScreen> {
  int _currentIndex = 2; // Start directly on Real-Time page
  CameraController? _cameraController;
  bool isCameraInitialized = false;
  // A flag to track if the image stream was running before TTS paused it
  bool _streamWasRunning = false;

  // State variables to hold camera info
  List<CameraDescription> _availableCameras = [];

  // --- Camera Zoom Variables (NEW) ---
  double _currentZoomLevel = 1.0;
  double _maxZoomLevel = 1.0;
  // Track the zoom level when the pinch gesture first started
  double _zoomLevelAtStartOfGesture = 1.0;

  // --- PyTorch Lite Model Variables --
  ClassificationModel? pytorchModel; // Model for classification (Prediction)
  bool modelLoading = true; // Flag to track if the model is loading
  bool isDetecting = false; // Flag to prevent overlapping inference calls

  // Status message for UI feedback
  String statusMessage = "Initializing camera...";

  // Predicted class label
  String? predictedClassLabel;

  // --- TTS Variables ---
  late FlutterTts flutterTts;
  TtsState ttsState = TtsState.stopped;
  bool get isSpeaking => ttsState == TtsState.playing;

// --- Smoothing/throttling (you already have these) ---
  int _frameIdx = 0;
  static const int _processEveryN = 2;

  String? _candidateId;
  int _candidateCount = 0;
  String? _committedId;

  static const int _minConsecutiveForCommit = 5; // slightly stricter
  static const int _minConsecutiveForSwitch = 6;

  DateTime _lastUiCommit = DateTime.fromMillisecondsSinceEpoch(0);
  static const Duration _minUiUpdateGap = Duration(milliseconds: 800);

// --- Texture gating (NEW) ---
  static const bool _useLowTextureGate = true;
  static const int _textureSampleStride = 8;         // coarser = faster
  static const double _textureVarianceThresh = 30;   // whole-frame threshold
  static const double _centerTextureVarThresh = 34;  // center crop threshold
  bool _lastTextureWasLow = false;                   // for bias gating

// Auto-clear if we stop reaffirming the committed label for a while
  static const Duration _autoClearAfter = Duration(seconds: 2);
  DateTime _lastSeenCommitted = DateTime.fromMillisecondsSinceEpoch(0);

// Bias handling (make certain IDs harder to commit when blank)
  final Set<String> _highBiasIds = {'jewelries'};
  int _requiredFramesFor(String id, {required bool switching}) {
    return _highBiasIds.contains(id.toLowerCase())
        ? (switching ? 9 : 8) // stricter for biased IDs
        : (switching ? _minConsecutiveForSwitch : _minConsecutiveForCommit);
  }

// Debug to tune gates
  static const bool _debugTextureStats = false;

  // Artifacts data loaded from JSON (id -> {title, description, ...})
  Map<String, dynamic> _artifactsById = {};
  bool _artifactsLoaded = false;

  Future<void> _loadArtifactsJson() async {
    try {
      final s = await rootBundle.loadString('assets/fluttermodels/artifacts.json');
      final data = jsonDecode(s) as Map<String, dynamic>;
      if (mounted) {
        setState(() {
          _artifactsById = data;
          _artifactsLoaded = true;
        });
      }
      debugPrint('Artifacts JSON loaded: ${_artifactsById.length} items');
    } catch (e) {
      debugPrint('Failed to load artifacts.json: $e');
      if (mounted) {
        setState(() {
          _artifactsById = {};
          _artifactsLoaded = false;
        });
      }
    }
  }

  String titleFor(String id) {
    final v = _artifactsById[id];
    final t = v is Map ? v['title'] as String? : null;
    // Fallback to ID if title is empty/missing
    if (t != null && t.trim().isNotEmpty) return t;
    return id;
  }

  String descriptionFor(String id) {
    final v = _artifactsById[id];
    final d = v is Map ? v['description'] as String? : null;
    // Fallback to default if description is empty/missing
    if (d != null && d.trim().isNotEmpty) return d;
    return defaultDescription;
  }
  bool _isLowTexture(CameraImage img) {
    // Whole-frame luma variance
    final yPlane = img.planes[0];
    final bytes = yPlane.bytes;
    final w = img.width, h = img.height, rowStride = yPlane.bytesPerRow;
    int stride = _textureSampleStride;
    int count = 0; double sum = 0, sum2 = 0;

    for (int y = 0; y < h; y += stride) {
      final rowStart = y * rowStride;
      for (int x = 0; x < w; x += stride) {
        final idx = rowStart + x;
        final v = bytes[idx];
        sum += v; sum2 += v * v; count++;
      }
    }
    if (count == 0) return true;
    final mean = sum / count;
    final variance = sum2 / count - mean * mean;
    if (_debugTextureStats) debugPrint('VAR(full)=${variance.toStringAsFixed(1)}');
    return variance < _textureVarianceThresh;
  }

  bool _isCenterLowTexture(CameraImage img) {
    // Center 40% region luma variance
    final yPlane = img.planes[0];
    final bytes = yPlane.bytes;
    final w = img.width, h = img.height, rowStride = yPlane.bytesPerRow;

    final x0 = (w * 0.3).floor(), x1 = (w * 0.7).floor();
    final y0 = (h * 0.3).floor(), y1 = (h * 0.7).floor();

    int stride = _textureSampleStride;
    int count = 0; double sum = 0, sum2 = 0;

    for (int y = y0; y < y1; y += stride) {
      final rowStart = y * rowStride;
      for (int x = x0; x < x1; x += stride) {
        final idx = rowStart + x;
        final v = bytes[idx];
        sum += v; sum2 += v * v; count++;
      }
    }
    if (count == 0) return true;
    final mean = sum / count;
    final variance = sum2 / count - mean * mean;
    if (_debugTextureStats) debugPrint('VAR(center)=${variance.toStringAsFixed(1)}');
    return variance < _centerTextureVarThresh;
  }

  void _absorbPrediction(String id) {
    final now = DateTime.now();

    // Track reaffirmation of committed label
    if (_committedId != null && id == _committedId) {
      _lastSeenCommitted = now;
    } else if (_committedId != null &&
        now.difference(_lastSeenCommitted) > _autoClearAfter) {
      // Auto-clear after a while without reaffirmation
      _committedId = null;
      _candidateId = null;
      _candidateCount = 0;
      if (mounted) {
        setState(() {
          predictedClassLabel = null;
          statusMessage = "Scanning…";
        });
      }
    }

    // If last frame was low texture and the candidate is a biased class, ignore this frame
    if (_lastTextureWasLow && _highBiasIds.contains(id.toLowerCase())) {
      return;
    }

    // Rolling candidate
    if (_candidateId == id) {
      _candidateCount++;
    } else {
      _candidateId = id;
      _candidateCount = 1;
    }

    final bool switching = (_committedId != null && _committedId != id);
    final int need = _requiredFramesFor(id, switching: switching);
    final bool timeOk = now.difference(_lastUiCommit) >= _minUiUpdateGap;

    if (_candidateCount >= need && timeOk) {
      _committedId = id;
      _lastUiCommit = now;
      _lastSeenCommitted = now;

      if (mounted) {
        setState(() {
          predictedClassLabel = id;
          statusMessage = "Prediction: ${titleFor(id)}";
        });
      }
    } else if (predictedClassLabel == null) {
      if (mounted) {
        setState(() {
          statusMessage = "Scanning…";
        });
      }
    }
  }



  // A default description if the predicted label is not found in the map
  final String defaultDescription =
      "No specific description available for this object. This means the detected item is not recognized by the current model. Please try focusing on another artifact.";

  // --- Camera View Height Multiplier (40% of screen height) ---
  final double _cameraHeightMultiplier = 0.4;

  // --- Scroll Controllers for the Boxes ---
  final ScrollController _predictionScrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);

    // Async bootstrap
    (() async {
      await _loadArtifactsJson();   // load JSON first
      await _initializeTts();       // then TTS
      await _initializeCameraAndModel(); // then camera+model
    })();
  }

  // --- TTS Initialization --
  Future<void> _initializeTts() async {
    flutterTts = FlutterTts();

    // Set up handlers for state changes
    flutterTts.setStartHandler(() {
      if (mounted) setState(() => ttsState = TtsState.playing);
      debugPrint("TTS Started");
    });

    flutterTts.setCompletionHandler(() async { // Made async to allow await restart
      if (mounted) setState(() => ttsState = TtsState.stopped);
      debugPrint("TTS Completed");

      // IMPORTANT GUARDRAIL: Do not attempt to restart if the flag was manually reset
      if (!_streamWasRunning) {
        debugPrint("Stream flag was reset. Aborting auto-restart.");
        return;
      }

      // Restart the image stream if we are still on the camera tab (index 2)
      // AND if the stream was running before TTS started.
      if (_currentIndex == 2 &&
          _streamWasRunning &&
          _cameraController != null &&
          _cameraController!.value.isInitialized &&
          !_cameraController!.value.isStreamingImages) {

        // Safety check to prevent rapid restarts if model is still loading
        if (!modelLoading) {
          await _cameraController!.startImageStream((CameraImage img) {
            processCameraImage(img);
          });
          _streamWasRunning = false; // Reset flag after successful restart
          debugPrint("Image stream restarted after TTS completion.");
        }
      }
    });

    flutterTts.setErrorHandler((msg) {
      if (mounted) setState(() => ttsState = TtsState.stopped);
      debugPrint("TTS Error: $msg");
    });

    // Optional: Set default language and rate
    await flutterTts.awaitSpeakCompletion(true);
    await flutterTts.setLanguage("en-US");
    await flutterTts.setSpeechRate(0.5);
  }

  // --- TTS Speak Method (MODIFIED) --
  bool _pausingForTts = false; // Moved here as a global state flag
  Future<void> speakArtifactDescription(String label, String description) async {
    if (_pausingForTts) return;
    _pausingForTts = true;

    // Use the original label for the spoken text, but the retrieved description
    final textToSpeak = "Artifact identified as: $label. Description: $description";

    try {
      // Prevent stale auto-restart from a previous session
      _streamWasRunning = false;

      // Ensure stop() returns quickly and doesn’t block
      await flutterTts.awaitSpeakCompletion(false);
      await _stopSpeaking(manual: false);

      // Pause the image stream
      bool wasStreaming = false;
      if (_cameraController?.value.isStreamingImages == true) {
        await _cameraController!.stopImageStream();
        wasStreaming = true;
        debugPrint("Image stream temporarily paused for TTS.");
      }
      _streamWasRunning = wasStreaming;

      // Fire-and-forget speak (do NOT await)
      flutterTts.speak(textToSpeak);

      // Optional: restore await mode for any other code that might call speak and expect awaiting
      // (not strictly necessary if you rely on handlers)
      flutterTts.awaitSpeakCompletion(true);
    } finally {
      // Release guard immediately; stream is paused so no inference will run anyway
      _pausingForTts = false;
    }
  }


  // --- Automatic Scroll to End Method (Kept for reference but not called) ---
  void _scrollToEnd() {
    // Check if the controller is attached and has a max scroll extent
    if (_predictionScrollController.hasClients) {
      // Use a slight delay to ensure the content has rendered and maxScrollExtent is correct
      Future.delayed(const Duration(milliseconds: 100), () {
        _predictionScrollController.animateTo(
          _predictionScrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 500),
          curve: Curves.easeOut,
        );
      });
    }
  }


  // --- TTS Stop Method (FIX APPLIED) --
  Future<void> _stopSpeaking({bool manual = true}) async {
    // If user manually stopped, prevent completion-handler auto-restart
    if (manual) {
      _streamWasRunning = false;
      _pausingForTts = false; // only clear the guard on manual stop
    }

    try {
      await flutterTts.awaitSpeakCompletion(false); // make stop non-blocking
    } catch (_) {}

    try {
      await flutterTts.stop();
    } catch (e) {
      debugPrint("TTS stop error: $e");
    }

    if (mounted) {
      setState(() => ttsState = TtsState.stopped);
      debugPrint("TTS Stopped");
    }

    // On manual stop, restart the camera stream immediately
    if (manual &&
        mounted &&
        _currentIndex == 2 &&
        _cameraController?.value.isInitialized == true &&
        !_cameraController!.value.isStreamingImages &&
        !modelLoading) {
      try {
        await _cameraController!.startImageStream((CameraImage img) {
          processCameraImage(img);
        });
        debugPrint("Image stream restarted after manual TTS stop.");
      } catch (e) {
        debugPrint("Failed to restart stream after manual stop: $e");
      }
    }
  }

  // --- Simplified Camera Setup --
  Future<void> _initializeCameraAndModel() async {
    try {
      if (mounted) {
        setState(() {
          statusMessage = "Setting up camera...";
          modelLoading = true;
        });
      }

      // Get available cameras - this will automatically request permission if needed
      _availableCameras = await availableCameras();
      debugPrint("Cameras found: ${_availableCameras.length}");

      if (_availableCameras.isEmpty) {
        if (mounted) {
          setState(() {
            statusMessage = "No cameras found on this device.";
            isCameraInitialized = false;
            modelLoading = false;
          });
        }
        return;
      }

      // Initialize camera
      await _initializeCamera();

      // Load the model
      await loadModel();

    } catch (e) {
      debugPrint('Error setting up camera: $e');
      if (mounted) {
        setState(() {
          statusMessage = "Camera setup failed. Please check permissions in app settings.";
          isCameraInitialized = false;
          modelLoading = false;
        });
      }
    }
  }

  // --- Camera Initialization (UPDATED for Zoom) --
  Future<void> _initializeCamera() async {
    // Check if cameras are available
    if (_availableCameras.isEmpty) {
      debugPrint("No cameras available for initialization.");
      return;
    }

    // Dispose previous controller if any
    if (_cameraController != null) {
      await _cameraController!.dispose();
      _cameraController = null;
    }

    try {
      // Select the rear camera
      final rearCamera = _availableCameras.firstWhere(
              (camera) => camera.lensDirection == CameraLensDirection.back,
          orElse: () => _availableCameras.first);

      _cameraController = CameraController(
        rearCamera,
        ResolutionPreset.low, // Use low resolution to prevent buffer overflow for real-time processing
        enableAudio: false,
        imageFormatGroup: ImageFormatGroup.yuv420,
      );

      // Initialize the controller
      await _cameraController!.initialize();

      // Fetch the max zoom level and set initial zoom level
      _maxZoomLevel = await _cameraController!.getMaxZoomLevel();
      _currentZoomLevel = await _cameraController!.getMinZoomLevel(); // Typically 1.0

      if (!mounted) return;

      setState(() {
        isCameraInitialized = true;
        statusMessage = "Camera ready, loading model...";
      });

      debugPrint("Camera initialized successfully. Max Zoom: $_maxZoomLevel x");

    } catch (e) {
      debugPrint('Error initializing camera: $e');
      if (mounted) {
        setState(() {
          statusMessage = "Camera initialization failed.";
          isCameraInitialized = false;
        });
      }

      _cameraController?.dispose();
      _cameraController = null;
    }
  }

  // --- Zoom Gesture Handlers (NEW) ---
  void _handleZoomStart(ScaleStartDetails details) {
    // Record the current zoom level when the pinch gesture begins
    _zoomLevelAtStartOfGesture = _currentZoomLevel;
    debugPrint("Zoom gesture started. Base zoom: $_zoomLevelAtStartOfGesture");
  }

  // --- OPTIMIZED ZOOM UPDATE HANDLER TO REDUCE LAG ---
  void _handleZoomUpdate(ScaleUpdateDetails details) async {
    if (_cameraController == null || !_cameraController!.value.isInitialized) {
      return;
    }

    // Calculate the desired zoom level based on the base zoom and the current scale factor.
    // details.scale is relative to the start of the current gesture.
    double desiredZoomLevel = _zoomLevelAtStartOfGesture * details.scale;

    // Define the clamp bounds. Use 1.0 for min zoom as it's the standard minimum and avoids an async call.
    const double minZoom = 1.0;
    double newZoomLevel = desiredZoomLevel.clamp(minZoom, _maxZoomLevel);

    // Only update if the new zoom level is significantly different to prevent unnecessary
    // setState and API calls on tiny changes (throttling), which reduces lag.
    const double zoomThreshold = 0.02; // Only update if change is >= 2%

    if ((newZoomLevel - _currentZoomLevel).abs() >= zoomThreshold) {
      try {
        // Apply the new zoom level
        await _cameraController!.setZoomLevel(newZoomLevel);

        // Update the state for UI tracking and for the next calculation
        if (mounted) {
          setState(() {
            _currentZoomLevel = newZoomLevel;
          });
        }
      } catch (e) {
        debugPrint("Error setting zoom level: $e");
      }
    }
  }

  void _handleZoomEnd(ScaleEndDetails details) {
    // When the gesture ends, the last calculated _currentZoomLevel is the new base.
    debugPrint("Zoom gesture ended. Final zoom: $_currentZoomLevel");
  }


  // --- Model Loading (LOAD ONLY THE PRIMARY MODEL) --
  Future<void> loadModel() async {
    if (mounted) {
      setState(() {
        modelLoading = true;
        statusMessage = "Loading model...";
      });
    }

    try {
      // 1. Load the Primary Classification Model (Prediction)
      pytorchModel = await PytorchLite.loadClassificationModel(
        "assets/fluttermodels/matamuseo124vitv1_99.ptl", // Path for the Prediction Model
        224, // Model input width
        224, // Model input height
        124, // Number of classes
        labelPath: "assets/fluttermodels/class_labels.txt",
      );
      debugPrint("Prediction Model loaded successfully.");

      if (mounted) {
        setState(() {
          statusMessage = "Ready! Point camera at an artifact.";
        });
      }

      // Start camera stream if camera is ready
      if (_cameraController != null &&
          _cameraController!.value.isInitialized &&
          !_cameraController!.value.isStreamingImages) {
        _cameraController!.startImageStream((CameraImage img) {
          processCameraImage(img);
        });
        debugPrint("Camera stream started.");
      }

    } catch (e) {
      debugPrint("Error loading model: $e");
      if (mounted) {
        setState(() {
          statusMessage = "Error loading model. Please restart the app.";
        });
      }
      pytorchModel = null;
    } finally {
      if (mounted) {
        setState(() {
          modelLoading = false;
        });
      }
    }
  }

// --- Image Processing Callback from Camera Stream --
  void processCameraImage(CameraImage img) async {
    if (_pausingForTts || isSpeaking || !isCameraInitialized || isDetecting || pytorchModel == null || modelLoading) {
      return;
    }

    // Skip frames to reduce load/jitter
    _frameIdx = (_frameIdx + 1) % _processEveryN;
    if (_frameIdx != 0) return;

    // Early gate: blank scene → do not classify
    if (_useLowTextureGate) {
      final lowFull = _isLowTexture(img);
      final lowCenter = _isCenterLowTexture(img);
      _lastTextureWasLow = (lowFull || lowCenter);
      if (_lastTextureWasLow) {
        // Reset candidate so we don't accidentally commit on noise
        _candidateId = null;
        _candidateCount = 0;
        if (mounted && predictedClassLabel == null) {
          setState(() => statusMessage = "Scanning…");
        }
        return;
      }
    } else {
      _lastTextureWasLow = false;
    }

    isDetecting = true;
    try {
      if (_cameraController != null && _cameraController!.value.isStreamingImages) {
        String prediction = await pytorchModel!.getCameraImagePrediction(
          img,
          rotation: _cameraController?.description.sensorOrientation ?? 0,
          mean: [0.485, 0.456, 0.406],
          std: [0.229, 0.224, 0.225],
        );
        final id = prediction.trim();

        // Feed to temporal smoother (UI updates only on commit)
        _absorbPrediction(id);
      }
    } catch (e) {
      debugPrint("Error during inference: $e");
      if (mounted) {
        setState(() {
          statusMessage = "Detection error";
        });
      }
    } finally {
      isDetecting = false;
    }
  }

  // --- Clean Up (FIX APPLIED) ---
  // Combined disposal logic for re-use
  Future<void> _cleanupResources() async {
    if (_cameraController != null && _cameraController!.value.isStreamingImages) {
      await _cameraController?.stopImageStream();
    }

    if (_cameraController != null) {
      await _cameraController!.dispose();
      _cameraController = null;
    }
    pytorchModel = null;

    // Prevent completion handler from auto-restarting while tearing down
    _streamWasRunning = false;
    await _stopSpeaking(manual: false);

    if (mounted) {
      setState(() {
        isCameraInitialized = false;
        predictedClassLabel = null;
        statusMessage = "Scanning...";
        _currentZoomLevel = 1.0; // Reset zoom level
        // Reset smoothing/gating state
        _candidateId = null;
        _candidateCount = 0;
        _committedId = null;
        _lastUiCommit = DateTime.fromMillisecondsSinceEpoch(0);
        _lastSeenCommitted = DateTime.fromMillisecondsSinceEpoch(0);
        _lastTextureWasLow = false;
        _frameIdx = 0;
        // _streamWasRunning is already false
      });
    }

    debugPrint("Camera, models, and TTS resources cleaned up.");
  }

  // --- Dispose Override ---
  @override
  void dispose() {
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    // Explicitly call cleanup for final screen disposal
    _cleanupResources();
    _predictionScrollController.dispose(); // Dispose the scroll controller

    super.dispose();
  }


  // --- Build UI --
  @override
  Widget build(BuildContext context) {
    // Check readiness for camera preview
    bool canShowCameraPreview = _availableCameras.isNotEmpty &&
        _cameraController != null &&
        _cameraController!.value.isInitialized &&
        !modelLoading;

    double screenHeight = MediaQuery.of(context).size.height;
    double cameraPreviewHeight = screenHeight * _cameraHeightMultiplier;
    const double topPadding = 20.0;

    // --- Re-added box height constants ---
    const double maxPredictionBoxHeight = 200.0;
    // Removed fixed height for recommendation box to avoid overflow
    const double verticalSpacing = 16.0;


    List<Widget> pages = [
      const SafeArea(child: WelcomeScreen()),
      const SafeArea(child: MuseoMapScreen()),
      // --- Real-Time Camera Page (index 2) --
      _currentIndex == 2 && canShowCameraPreview
          ? SafeArea(
        child: SingleChildScrollView( // WRAP THE CONTENT IN SCROLLVIEW
          child: Column( // Use Column instead of Stack for scrolling layout
            children: [
              // 1. Camera Preview
              Align(
                alignment: Alignment.topCenter,
                child: SizedBox(
                  width: MediaQuery.of(context).size.width, // Example: full width
                  height: cameraPreviewHeight,
                  child: Container(
                    decoration: BoxDecoration(
                      border: Border.all(
                        color: Colors.brown[500]!,
                        width: 5.0,        // Border Thickness
                      ),
                    ),
                    child: _cameraController != null && _cameraController!.value.isInitialized
                        ? GestureDetector(
                        onScaleStart: _handleZoomStart,
                        onScaleUpdate: _handleZoomUpdate,
                        onScaleEnd: _handleZoomEnd,
                        child: CameraPreview(_cameraController!)
                    )
                        : Center( // Fallback UI in case of a brief state change
                      child: Text(
                        statusMessage,
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontSize: 16, color: Colors.white),
                      ),
                    ),
                  ),
                ),
              ),

              SizedBox(height: topPadding), // Padding below camera

              // 2. Text Output and Description Container (Prediction Box)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8.0),
                child: Container(
                  constraints: const BoxConstraints(
                    maxHeight: maxPredictionBoxHeight, // Limit the maximum height (200.0)
                  ),
                  padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 16.0),
                  decoration: BoxDecoration(
                    color: Colors.brown[600]!.withOpacity(0.9), // Darker, less transparent brown background
                    borderRadius: BorderRadius.circular(10.0), // Rounded corners
                    border: Border.all(
                      color: Colors.brown[400]!, // Light Brown Border
                      width: 3.0,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // --- Status/Prediction Text and Speaker Button ---
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(
                              predictedClassLabel != null
                                  ? "Prediction: ${titleFor(predictedClassLabel!)}"
                                  : statusMessage,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          // The Speaker Icon Button
                          if (predictedClassLabel != null) // Only show if a prediction is available
                            IconButton(
                              icon: Icon(
                                // Toggle icon based on TTS state
                                isSpeaking ? Icons.volume_up_outlined : Icons.volume_up,
                                color: isSpeaking ? Colors.yellowAccent : Colors.white,
                                size: 28, // Slightly larger icon
                              ),
                              onPressed: () {
                                if (_pausingForTts) return;
                                final currentLabel = predictedClassLabel;
                                if (currentLabel != null) {
                                  final id = predictedClassLabel!;
                                  final title = titleFor(id);
                                  final description = descriptionFor(id);

                                  if (isSpeaking) {
                                    _stopSpeaking(manual: true);
                                  } else {
                                    speakArtifactDescription(title, description);
                                  }
                                }
                              },
                            ),
                        ],
                      ),
                      // --- Prediction Description with ScrollView ---
                      if (predictedClassLabel != null) ...[
                            () {
                          final id = predictedClassLabel ?? '';
                          return Expanded( // Use Expanded inside the Constrained box
                            child: SingleChildScrollView(
                              controller: _predictionScrollController, // Attach the scroll controller
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const SizedBox(height: 8),
                                  Text(
                                    descriptionFor(id),
                                    textAlign: TextAlign.start,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 15,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        }(),
                      ]
                    ],
                  ),
                ),
              ),

              SizedBox(height: verticalSpacing), // Spacing

              // 3. Recommendation Box (Now flows naturally)
              if (predictedClassLabel != null)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8.0),
                  child: Container(
                    // Removed fixed height
                    padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 8.0),
                    decoration: BoxDecoration(
                      color: Colors.brown[500]!.withOpacity(0.7),
                      borderRadius: BorderRadius.circular(10.0),
                      border: Border.all(color: Colors.brown[400]!, width: 3.0),
                    ),
                    child: Builder(
                      builder: (context) {
                        final currentId = predictedClassLabel!;
                        final recs = getRecommendationsFor(currentId);

                        if (recs.isEmpty) {
                          return const Center(
                            child: Text(
                              'Sorry, there are no recommendations available for this artifact. Please scan another one.',
                              style: TextStyle(color: Colors.white, fontSize: 14),
                              textAlign: TextAlign.center,
                            ),
                          );
                        }

                        // --- Content for Recommendations ---
                        return Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // 1. Header Text
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                const Text(
                                  'Related artifacts you might enjoy:',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 16,
                                  ),
                                ),
                                // 2. Clickable Icon Cue
                                const Icon(
                                  Icons.touch_app,
                                  size: 18,
                                  color: Colors.white70,
                                ),
                              ],
                            ),
                            const SizedBox(height: 8), // Spacing between header and chips

                            // 3. Recommendation Chips (Wrap for responsiveness)
                            Wrap(
                              alignment: WrapAlignment.center,
                              spacing: 8,
                              runSpacing: 8,
                              children: recs.take(3).map((recId) {
                                final recTitle = titleFor(recId);
                                return GestureDetector(
                                  onTap: () => _showRecommendationDialog(context, recId),
                                  child: Container(
                                    // Calculate width to ensure exactly 3 columns with spacing
                                    width: (MediaQuery.of(context).size.width - 64) / 3,
                                    padding: const EdgeInsets.all(8),
                                    decoration: BoxDecoration(
                                      color: Colors.white.withOpacity(0.85),
                                      borderRadius: BorderRadius.circular(8),
                                      border: Border.all(color: Colors.brown[300]!, width: 1),
                                    ),
                                    child: Center(
                                      child: Text(
                                        recTitle,
                                        textAlign: TextAlign.center,
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          color: Colors.brown,
                                          fontWeight: FontWeight.bold,
                                          fontSize: 13,
                                        ),
                                      ),
                                    ),
                                  ),
                                );
                              }).toList(),
                            ),
                            const SizedBox(height: 4),

                            // 4. Instructional Text Cue
                            const Center(
                              child: Text(
                                'Tap artifact to view details.',
                                style: TextStyle(
                                  color: Colors.white70,
                                  fontSize: 12,
                                  fontStyle: FontStyle.italic,
                                ),
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                  ),
                ),
              const SizedBox(height: 100), // Extra padding for CurvedNavigationBar
            ],
          ),
        ),
      )
          : Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (_currentIndex == 2 && modelLoading)
              const CircularProgressIndicator()
            else if (_currentIndex == 2)
              const Icon(Icons.camera_alt_outlined, size: 80, color: Colors.grey),

            // Only show message on the camera screen
            if (_currentIndex == 2) ...[
              const SizedBox(height: 20),
              Padding(
                padding: const EdgeInsets.all(16.0),
                child: Text(
                  statusMessage,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 18, color: Colors.grey),
                ),
              ),
              if (!canShowCameraPreview && !modelLoading)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16.0),
                  child: Text(
                    "Camera setup failed. Please check camera permissions in your device settings and restart the app.",
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 14, color: Colors.grey),
                  ),
                ),
            ],
            // For other pages, the SafeArea widget is responsible for the content
            if (_currentIndex != 2) const SizedBox.shrink()
          ],
        ),
      ),
      const SafeArea(child: HistoryScreen()),
      const SafeArea(child: AboutScreen()),
    ];

    List<String> appBarTitles = [
      'Visitor Access',
      'Museo Map',
      'Real-Time Detection',
      'History',
      'About',
    ];

    final curvedItems = <Widget>[
      _buildNavItem(Icons.home_outlined, 'Home'),
      _buildNavItem(Icons.map_outlined, 'Map'),
      _buildNavItem(Icons.camera_alt_outlined, 'Detect'),
      _buildNavItem(Icons.history_edu_outlined, 'History'),
      _buildNavItem(Icons.info_outlined, 'About'),
    ];

    return Scaffold(
      extendBody: true,
      appBar: AppBar(
        title: Text(
          appBarTitles[_currentIndex],
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
        backgroundColor: Colors.brown[500],
        foregroundColor: Colors.white,
        automaticallyImplyLeading: false,
        leading: _currentIndex == 0 ? null : const SizedBox.shrink(),
      ),
      body: IndexedStack(
        index: _currentIndex,
        children: pages,
      ),
      bottomNavigationBar: CurvedNavigationBar(
        backgroundColor: Colors.transparent,
        color: Colors.brown,
        buttonBackgroundColor: Colors.brown,
        height: 75,
        index: _currentIndex,
        animationCurve: Curves.easeInOut,
        animationDuration: const Duration(milliseconds: 300),
        items: curvedItems,
        onTap: (index) async {
          final int previousIndex = _currentIndex;

          // --- Logic for stopping/disposing camera when leaving the 'Detect' tab (index 2) ---
          if (previousIndex == 2 && index != 2) {
            await _cleanupResources(); // Use the combined cleanup method
          }

          // --- Home Button Confirmation Logic ---
          if (index == 0) {
            bool confirm = await showDialog(
              context: context,
              builder: (BuildContext context) {
                return AlertDialog(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                  ),
                  backgroundColor: Colors.brown[50],
                  title: const Row(
                    children: [
                      Icon(Icons.home_outlined, color: Colors.brown),
                      SizedBox(width: 8), // Add some spacing
                      Text(
                        'Return to Home',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                  content: const Text(
                    'Are you sure you want to return to the home screen?',
                    style: TextStyle(fontSize: 16),
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.of(context).pop(false),
                      style: TextButton.styleFrom(
                        foregroundColor: Colors.grey[800],
                      ),
                      child: const Text('Cancel'),
                    ),
                    TextButton(
                      onPressed: () => Navigator.of(context).pop(true),
                      style: TextButton.styleFrom(
                        foregroundColor: Colors.brown,
                      ),
                      child: const Text('Yes'),
                    ),
                  ],
                );
              },
            );

            if (confirm) {
              await _cleanupResources(); // Ensure cleanup before navigation
              debugPrint("Navigating home.");

              Navigator.of(context).pushAndRemoveUntil(
                MaterialPageRoute(builder: (_) => const WelcomeScreen()),
                    (route) => false,
              );
              return;
            } else {
              // If canceled, stay on the current page, potentially restart camera if it was page 2
              if (previousIndex == 2) {
                _initializeCameraAndModel(); // Re-run the setup process
              }
              if (mounted) {
                setState(() {
                  // No state change needed if just canceling, but setState is good practice
                });
              }
              return;
            }
          } else {
            // For other tabs, just change the index
            setState(() {
              _currentIndex = index;
            });

            // If navigating TO the camera page (index == 2), setup camera
            if (index == 2) {
              _initializeCameraAndModel(); // Setup camera when entering camera tab
            }
          }
        },
      ),
    );
  }

  Widget _buildNavItem(IconData icon, String label) {
    return SizedBox(
      height: 50,
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 20, color: Colors.white),
            Text(label,
                style: const TextStyle(fontSize: 14, color: Colors.white)),
          ],
        ),
      ),
    );
  }

  // RECOMMENDATIONS - FIX APPLIED HERE: Used 'recommendation' (singular)
  List<String> getRecommendationsFor(String id) {
    if (_artifactsById.containsKey(id) && _artifactsById[id]['recommendation'] != null) {
      final List<dynamic> recList = _artifactsById[id]['recommendation'];
      return recList.take(3).map((r) => r.toString()).toList(); // exactly 3
    }
    return [];
  }

  // Recommended artifact dialog (layout same as map_screen.dart)
  void _showRecommendationDialog(BuildContext context, String artifactId) {
    final artifact = _artifactsById[artifactId] ?? {};
    final title = artifact['title'] ?? 'Unknown Artifact';
    final asset = artifact['asset'] ?? 'assets/images/placeholder.png';
    final room = artifact['room'] ?? 'Room info not specified';

    showDialog(
      context: context,
      barrierColor: Colors.black.withOpacity(0.6), // 60% opacity background
      builder: (context) => AlertDialog(
        backgroundColor: Colors.white,
        title: Text(
          title,
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            color: Colors.black,
          ),
        ),
        contentPadding: const EdgeInsets.only(left: 10, right: 10, top: 10),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              GestureDetector(
                onTap: () {
                  showDialog(
                    context: context,
                    barrierColor: Colors.black.withOpacity(0.8),
                    builder: (_) => Dialog(
                      backgroundColor: Colors.transparent,
                      insetPadding: const EdgeInsets.all(10),
                      child: InteractiveViewer(
                        panEnabled: true,
                        minScale: 0.5,
                        maxScale: 4,
                        child: Image.asset(
                          asset,
                          fit: BoxFit.contain,
                          errorBuilder: (context, error, stackTrace) {
                            return Container(
                              width: 200,
                              height: 150,
                              color: Colors.grey[300],
                              child: const Center(child: Text('Image not found')),
                            );
                          },
                        ),
                      ),
                    ),
                  );
                },
                child: Image.asset(
                  asset,
                  width: 200,
                  height: 150,
                  fit: BoxFit.contain,
                  errorBuilder: (context, error, stackTrace) {
                    return Container(
                      width: 200,
                      height: 150,
                      color: Colors.grey[300],
                      child: const Center(child: Text('Image not found')),
                    );
                  },
                ),
              ),
              const SizedBox(height: 10),
              const Text(
                'Tap image to zoom',
                style: TextStyle(fontSize: 12, fontStyle: FontStyle.italic, color: Colors.grey),
              ),
              const SizedBox(height: 10),
              Text(
                room,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 10),
            ],
          ),
        ),
        actions: [
          TextButton(
            child: const Text('Close'),
            onPressed: () => Navigator.of(context).pop(),
          ),
        ],
      ),
    );
  }
}