import 'dart:io';
import 'dart:async';
import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:geolocator/geolocator.dart';
import 'package:get/get.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';

import '../../core/plate_ocr_service.dart';
import '../../core/utils/image_crop_util.dart';
import '../../data/networking/plate_recognizer_service.dart';
import '../../data/models/scan_object.dart';
import '../../data/repositories/ScanObjectRepository.dart';
import '../../data/repositories/auth_repository.dart';
import '../../data/repositories/parking_repository.dart';
import '../../theme/colors.dart';
import '../controllers/FacilityController.dart';
import '../dialogs/manual_entry_dialog.dart';
import 'plates_list_screen.dart';

class SingleScanScreen extends StatefulWidget {
  static const String id = 'SingleScanScreen';
  final String? editingVehicleGuid;
  final VehicleData? vehicleToEdit;
  final String? lotId;
  final String? facilityId;

  const SingleScanScreen({
    super.key,
    this.editingVehicleGuid,
    this.vehicleToEdit,
    this.lotId,
    this.facilityId,
  });

  @override
  State<SingleScanScreen> createState() => _SingleScanScreenState();
}

class _SingleScanScreenState extends State<SingleScanScreen>
    with WidgetsBindingObserver {
  final FacilityController facilityController =
      Get.isRegistered<FacilityController>()
          ? Get.find<FacilityController>()
          : Get.put<FacilityController>(
              FacilityController(
                Get.find<ParkingRepository>(),
                Get.find<AuthRepository>(),
                Get.find<ScanObjectRepository>(),
              ),
              permanent: true,
            );
  final PlateOcrService _ocrService = PlateOcrService();
  final PlateRecognizerService _plateRecognizerService =
      Get.isRegistered<PlateRecognizerService>()
          ? Get.find<PlateRecognizerService>()
          : PlateRecognizerService();
  final GlobalKey _previewKey = GlobalKey();
  final GlobalKey _overlayKey = GlobalKey();

  String? get _editingVehicleGuid {
    if (widget.editingVehicleGuid != null) {
      return widget.editingVehicleGuid;
    }
    if (Get.arguments is Map && Get.arguments['editingVehicleGuid'] != null) {
      return Get.arguments['editingVehicleGuid'] as String;
    }
    return facilityController.editingVehicleGuid.value;
  }

  VehicleData? get _vehicleToEdit {
    if (widget.vehicleToEdit != null) {
      return widget.vehicleToEdit;
    }
    if (Get.arguments is Map && Get.arguments['vehicleToEdit'] != null) {
      return Get.arguments['vehicleToEdit'] as VehicleData;
    }
    final guid = _editingVehicleGuid;
    if (guid != null && guid.isNotEmpty) {
      try {
        return facilityController.vehiclesData.firstWhere((v) => v.id == guid);
      } catch (_) {
        return null;
      }
    }
    return null;
  }

  bool get _isEditMode => _editingVehicleGuid != null;

  CameraController? _cameraController;
  List<CameraDescription>? _cameras;
  bool _isCameraReady = false;
  bool _isProcessing = false;
  bool _isFlashOn = false;
  
  StreamSubscription<double>? _volumeSubscription;

  /// Holds a human-readable error if any permission gate fails.
  /// Displayed on the viewfinder instead of the camera preview.
  String? _permissionErrorMessage;

  // ─────────────────────────────────────────────────────────────────────────
  // Lifecycle
  // ─────────────────────────────────────────────────────────────────────────

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    HardwareKeyboard.instance.addHandler(_handleKeyEvent);
    SystemChrome.setPreferredOrientations([
      DeviceOrientation.portraitUp,
      DeviceOrientation.portraitDown,
    ]);

    final editGuid = _editingVehicleGuid;
    if (editGuid != null) {
      facilityController.editingVehicleGuid.value = editGuid;
    }

    // Custom Native EventChannel for Volume Buttons
    try {
      const EventChannel('com.hlpi.hlpi/volume')
          .receiveBroadcastStream()
          .listen((event) {
        if (event == "VolumeButtonPress") {
          if (!_isProcessing && _isCameraReady && _cameraController != null && _cameraController!.value.isInitialized) {
            _onScanPressed();
          }
        }
      });
    } catch (_) {}

    // Resolve lotId / facilityId and trigger asynchronous data fetching if provided
    final argLotId = widget.lotId ??
        (Get.arguments is Map ? Get.arguments['lotId']?.toString() : null);
    final argFacilityId = widget.facilityId ??
        (Get.arguments is Map ? Get.arguments['facilityId']?.toString() : null);

    if (argFacilityId != null && argFacilityId.isNotEmpty) {
      facilityController.selectedFacilityId.value = argFacilityId;
    }
    if (argLotId != null && argLotId.isNotEmpty) {
      if (facilityController.selectedLot.value?.lot_id != argLotId) {
        facilityController.selectLotByIdSync(argLotId, argFacilityId);
      }
      facilityController.fetchScansForLot(argLotId);
    }

    // Run the strict sequential permission gate after the first frame.
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final isLocationValid = await facilityController.enforceLocationGuard();
      if (!isLocationValid) return;

      _initWithPermissions();
      if (Get.arguments is Map && Get.arguments['openManual'] == true) {
        showManualEntryDialog(context);
      }
    });
  }

  bool _handleKeyEvent(KeyEvent event) {
    if (event is KeyDownEvent) {
      final key = event.logicalKey;
      
      // DEBUG: Show a tiny popup on screen with the key ID so the user can find the Top/Side button IDs
      if (mounted) {
        try {
          ScaffoldMessenger.of(context).clearSnackBars();
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Button Pressed! ID: ${key.keyId} | Label: ${key.keyLabel}'),
              duration: const Duration(seconds: 2),
              behavior: SnackBarBehavior.floating,
            ),
          );
        } catch (_) {}
      }

      if (key == LogicalKeyboardKey.camera ||
          key.keyLabel.toLowerCase().contains('scan') ||
          key.keyId == 293 ||
          key.keyId == 139) {
        if (!_isProcessing &&
            _isCameraReady &&
            _cameraController != null &&
            _cameraController!.value.isInitialized) {
          _onScanPressed();
          return true;
        }
      }
    }
    return false;
  }

  @override
  void dispose() {
    _volumeSubscription?.cancel();
    HardwareKeyboard.instance.removeHandler(_handleKeyEvent);
    facilityController.editingVehicleGuid.value = null;
    WidgetsBinding.instance.removeObserver(this);
    _ocrService.dispose();
    _cameraController?.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _checkPermissionsOnResume();
    }
  }

  Future<void> _checkPermissionsOnResume() async {
    final gpsEnabled = await Geolocator.isLocationServiceEnabled();
    if (gpsEnabled) {
      if (Get.isDialogOpen == true) {
        Get.back();
      }
    }
    // Re-check gates. If GPS is now on, it will initialize the camera.
    if (mounted) {
      _initWithPermissions();
    }
  }

  // ─────────────────────────────────────────────────────────────────────────
  // Step 1-3: Strict sequential permission gate
  // ─────────────────────────────────────────────────────────────────────────

  /// Runs camera permission → location permission → GPS service check in order.
  /// Camera is only initialised after all three gates pass.
  Future<void> _initWithPermissions() async {
    // ── Gate 1: Camera permission ────────────────────────────────────────
    final cameraStatus = await Permission.camera.request();
    if (!mounted) return;

    if (!cameraStatus.isGranted) {
      setState(() {
        _permissionErrorMessage =
            'Camera permission denied.\nPlease grant camera access in Settings to use this scanner.';
      });
      debugPrint('[Permission] Camera denied.');
      return;
    }
    debugPrint('[Permission] Camera granted.');

    // ── Gate 2: Location permission ──────────────────────────────────────
    LocationPermission locPermission = await Geolocator.checkPermission();
    if (locPermission == LocationPermission.denied) {
      locPermission = await Geolocator.requestPermission();
    }
    if (!mounted) return;

    if (locPermission == LocationPermission.denied ||
        locPermission == LocationPermission.deniedForever) {
      setState(() {
        _permissionErrorMessage = locPermission ==
                LocationPermission.deniedForever
            ? 'Location permission permanently denied.\nOpen Settings → App Permissions to grant it.'
            : 'Location permission denied.\nGPS coordinates cannot be recorded without it.';
      });
      debugPrint(
          '[Permission] Location denied (forever: ${locPermission == LocationPermission.deniedForever}).');
      return;
    }
    debugPrint('[Permission] Location granted.');

    // ── Gate 3: GPS service enabled ──────────────────────────────────────
    final isLocationValid = await facilityController.enforceLocationGuard();
    if (!mounted) return;

    if (!isLocationValid) {
      debugPrint('[Permission] Location guard failed — blocking camera initialization.');
      return;
    }
    debugPrint('[Permission] Location guard passed.');

    // ── All gates passed: initialise camera ──────────────────────────────
    await _initCamera();
  }

  Future<void> _initCamera() async {
    try {
      _cameras = await availableCameras();
      if (_cameras != null && _cameras!.isNotEmpty) {
        _cameraController = CameraController(
          _cameras![0],
          ResolutionPreset.medium,
          enableAudio: false,
          imageFormatGroup: ImageFormatGroup.jpeg,
        );
        await _cameraController!.initialize();
        try {
          await _cameraController!.setFlashMode(FlashMode.off);
        } catch (_) {}
        if (mounted) {
          setState(() {
            _isCameraReady = true;
            _permissionErrorMessage = null; // clear any stale message
          });
        }
      }
    } catch (e) {
      debugPrint('Camera initialization error: $e');
      if (mounted) {
        setState(() {
          _permissionErrorMessage =
              'Camera could not be initialised.\nPlease restart the app.';
        });
      }
    }
  }


  void _showPermissionSnackbar(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.warning_amber_rounded,
                color: Colors.white, size: 18),
            const SizedBox(width: 8),
            Expanded(
              child: Text(message,
                  style: const TextStyle(color: Colors.white, fontSize: 13)),
            ),
          ],
        ),
        backgroundColor: Colors.orange.shade800,
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 3),
      ),
    );
  }

  // ─────────────────────────────────────────────────────────────────────────
  // Flash toggle
  // ─────────────────────────────────────────────────────────────────────────

  Future<void> _toggleFlash() async {
    if (_cameraController == null || !_cameraController!.value.isInitialized) {
      return;
    }
    try {
      if (_isFlashOn) {
        await _cameraController!.setFlashMode(FlashMode.off);
      } else {
        await _cameraController!.setFlashMode(FlashMode.torch);
      }
      setState(() {
        _isFlashOn = !_isFlashOn;
      });
    } catch (e) {
      debugPrint('Flash toggle error: $e');
    }
  }

  // ─────────────────────────────────────────────────────────────────────────
  // Scan action
  // ─────────────────────────────────────────────────────────────────────────

  Future<void> _onScanPressed() async {
    if (_isProcessing) return;

    final isLocationValid = await facilityController.enforceLocationGuard();
    if (!isLocationValid) return;

    final controller = _cameraController;
    if (controller == null || !controller.value.isInitialized) {
      _showPermissionSnackbar('Camera is not ready. Please wait or restart.');
      return;
    }

    // Step 1: Immediate UI Feedback — spinner appears on button tap
    setState(() => _isProcessing = true);

    try {
      // Step 2: Instant Shutter — trigger takePicture IMMEDIATELY on the very first line!
      final takePictureFuture = controller.takePicture();

      // Step 3: Trigger GPS location concurrently in the background (NEVER blocks camera or OCR)
      final Future<Position?> gpsFuture =
          facilityController.fetchCurrentLocation();

      // Calculate relative coordinates of red overlay on the camera preview
      final previewBox =
          _previewKey.currentContext?.findRenderObject() as RenderBox?;
      final overlayBox =
          _overlayKey.currentContext?.findRenderObject() as RenderBox?;

      Rect? relativeCropRect;
      Size? previewRenderSize;

      if (previewBox != null && overlayBox != null) {
        previewRenderSize = previewBox.size;
        relativeCropRect = ImageCropUtil.calculateRelativeRect(
          previewBox: previewBox,
          overlayBox: overlayBox,
        );
      }

      // Step 4: Await instant shutter capture
      final XFile photo = await takePictureFuture;

      // Step 5: Fast Native Compression (< 60ms) using flutter_image_compress
      // Target max width/height 1080px, quality 75% -> payload 150KB-250KB
      final String originalPath = photo.path;
      final String compressedPath = originalPath.replaceAll(
        RegExp(r'\.jpe?g$', caseSensitive: false),
        '_compressed.jpg',
      );

      final XFile? compressedXFile =
          await FlutterImageCompress.compressAndGetFile(
        originalPath,
        compressedPath,
        minWidth: 1080,
        minHeight: 1080,
        quality: 75,
        format: CompressFormat.jpeg,
      );

      final File fullImageFile = compressedXFile != null
          ? File(compressedXFile.path)
          : File(originalPath);
      final Uint8List fullImageBytes = await fullImageFile.readAsBytes();

      debugPrint(
          '[Image Compression] Compressed payload size: ${fullImageBytes.length} bytes');

      // Asynchronously delete uncompressed original in the background
      if (compressedXFile != null) {
        File(originalPath).delete().catchError((_, __) => File(originalPath));
      }

      // Step 6: Dispatch Plate Recognizer API IMMEDIATELY with compressed full vehicle bytes!
      // Plate Recognizer ALPR detects the vehicle and plate with highest accuracy & speed.
      final Future<PlateRecognizerResult?> apiFuture =
          _plateRecognizerService.recognizePlateBytes(
        fullImageBytes,
        filename: 'scan.jpg',
      );

      // Step 7: Run crop concurrently in background for dialog UI preview while API call is in flight
      final Future<File?> cropFuture = _cropPlateArea(
        fullImageFile,
        relativeRect: relativeCropRect,
        previewSize: previewRenderSize,
      );

      // Step 8: Await Plate Recognizer API result (network I/O takes ~400-600ms)
      final apiResult = await apiFuture;
      String detectedPlate = '';
      String? detectedState;

      if (apiResult != null && apiResult.plate.isNotEmpty) {
        detectedPlate = apiResult.plate;
        detectedState = apiResult.state;
      }

      // Step 9: Fast fallback ONLY if Plate Recognizer returned nothing or failed
      File? croppedFile;
      if (detectedPlate.isEmpty) {
        croppedFile = await cropFuture;
        PlateOcrResult? ocrResult;
        if (croppedFile != null && croppedFile.existsSync()) {
          ocrResult = await _ocrService.recognizePlate(croppedFile.path);
        }
        if (ocrResult == null || ocrResult.plateNumber.isEmpty) {
          final fullOcr = await _ocrService.recognizePlate(fullImageFile.path);
          if (fullOcr != null) {
            ocrResult = PlateOcrResult(
              plateNumber: fullOcr.plateNumber.isNotEmpty
                  ? fullOcr.plateNumber
                  : (ocrResult?.plateNumber ?? ''),
              detectedState: fullOcr.detectedState ?? ocrResult?.detectedState,
              confidence: fullOcr.confidence > (ocrResult?.confidence ?? 0)
                  ? fullOcr.confidence
                  : (ocrResult?.confidence ?? 0),
            );
          }
        }
        if (ocrResult != null && ocrResult.plateNumber.isNotEmpty) {
          detectedPlate = ocrResult.plateNumber.trim();
          detectedState ??= ocrResult.detectedState;
        }
      } else {
        // API succeeded: retrieve cropped file for preview (already completed during network wait)
        croppedFile = await cropFuture.catchError((_) => null);
      }

      // Step 10: Retrieve GPS location (by now already resolved, or fallback immediately)
      Position? scanPosition;
      try {
        scanPosition = await gpsFuture.timeout(
          const Duration(milliseconds: 250),
          onTimeout: () => facilityController.currentPosition.value,
        );
      } catch (_) {
        scanPosition = facilityController.currentPosition.value;
      }

      if (mounted) {
        setState(() => _isProcessing = false);

        final existingVehicle = _vehicleToEdit;
        final fallbackPlate = detectedPlate.isNotEmpty
            ? detectedPlate
            : (existingVehicle?.plateNumber ?? '');

        // Normalize state with facilityController.states if applicable
        String? normalizedState = detectedState;
        if (normalizedState != null &&
            !facilityController.states.contains(normalizedState)) {
          final withPrefix = 'US-$normalizedState';
          if (facilityController.states.contains(withPrefix)) {
            normalizedState = withPrefix;
          }
        }

        final fallbackState = normalizedState ??
            existingVehicle?.state ??
            facilityController.selectedState ??
            'US-CA';



        _showPlateInputDialog(
          fullImagePath: fullImageFile.path,
          croppedImagePath: croppedFile?.path,
          initialPlate: fallbackPlate,
          initialState: fallbackState,
          scanLatitude: scanPosition?.latitude,
          scanLongitude: scanPosition?.longitude,
        );
      }

    } catch (e) {
      debugPrint('Capture error: $e');
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  Future<File?> _cropPlateArea(
    File imageFile, {
    Rect? relativeRect,
    Size? previewSize,
  }) async {
    final Rect targetRect =
        relativeRect ?? const Rect.fromLTWH(0.175, 0.36, 0.65, 0.28);

    return await ImageCropUtil.cropImageByRelativeRect(
      imageFile: imageFile,
      relativeRect: targetRect,
      previewSize: previewSize,
    );
  }

  void _showPlateInputDialog({
    String? fullImagePath,
    String? croppedImagePath,
    String? initialPlate,
    String? initialState,
    double? scanLatitude,
    double? scanLongitude,
  }) {
    final TextEditingController plateCtrl =
        TextEditingController(text: initialPlate ?? '');
    String currentSelectedState =
        initialState ?? facilityController.selectedState ?? 'US-CA';
    bool isProcessing = false;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext ctx) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            final hasCrop =
                croppedImagePath != null && File(croppedImagePath).existsSync();

            return Dialog(
              backgroundColor: const Color(0xFF222222),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14)),
              insetPadding:
                  const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 580),
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: SingleChildScrollView(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              _isEditMode
                                  ? "Update Scanned Plate"
                                  : "Verify Scanned Plate",
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            IconButton(
                              icon: const Icon(Icons.close,
                                  color: Colors.white70),
                              padding: EdgeInsets.zero,
                              constraints: const BoxConstraints(),
                              onPressed: () => Navigator.pop(ctx),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        // Stacked vertically for portrait
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            if (hasCrop)
                              Container(
                                width: double.infinity,
                                height: 100,
                                margin: const EdgeInsets.only(bottom: 14),
                                decoration: BoxDecoration(
                                  color: Colors.black,
                                  borderRadius: BorderRadius.circular(8),
                                  border:
                                      Border.all(color: Colors.grey.shade700),
                                ),
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(7),
                                  child: Image.file(
                                    File(croppedImagePath),
                                    fit: BoxFit.contain,
                                  ),
                                ),
                              ),
                            TextField(
                              controller: plateCtrl,
                              autofocus: true,
                              textCapitalization: TextCapitalization.characters,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                                letterSpacing: 2,
                              ),
                              decoration: InputDecoration(
                                labelText: "License Plate",
                                labelStyle:
                                    const TextStyle(color: Colors.white70),
                                hintText: "ABC1234",
                                hintStyle:
                                    TextStyle(color: Colors.grey.shade600),
                                isDense: true,
                                filled: true,
                                fillColor: const Color(0xFF2E2E2E),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(8),
                                  borderSide:
                                      BorderSide(color: Colors.grey.shade700),
                                ),
                                enabledBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(8),
                                  borderSide:
                                      BorderSide(color: Colors.grey.shade700),
                                ),
                                focusedBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(8),
                                  borderSide: BorderSide(color: blue, width: 2),
                                ),
                                prefixIcon: const Icon(
                                    Icons.confirmation_number_outlined,
                                    color: Colors.white70),
                              ),
                            ),
                            const SizedBox(height: 10),
                            DropdownButtonFormField<String>(
                              value: facilityController.states
                                      .contains(currentSelectedState)
                                  ? currentSelectedState
                                  : facilityController.states.first,
                              dropdownColor: const Color(0xFF2E2E2E),
                              style: const TextStyle(
                                  color: Colors.white, fontSize: 14),
                              isDense: true,
                              decoration: InputDecoration(
                                labelText: "State / Jurisdiction",
                                labelStyle:
                                    const TextStyle(color: Colors.white70),
                                filled: true,
                                fillColor: const Color(0xFF2E2E2E),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(8),
                                  borderSide:
                                      BorderSide(color: Colors.grey.shade700),
                                ),
                                enabledBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(8),
                                  borderSide:
                                      BorderSide(color: Colors.grey.shade700),
                                ),
                                prefixIcon: const Icon(Icons.map_outlined,
                                    color: Colors.white70),
                              ),
                              items: facilityController.states.map((st) {
                                return DropdownMenuItem<String>(
                                  value: st,
                                  child: Text(st,
                                      style:
                                          const TextStyle(color: Colors.white)),
                                );
                              }).toList(),
                              onChanged: (val) {
                                if (val != null) {
                                  setModalState(() {
                                    currentSelectedState = val;
                                  });
                                  facilityController.selectedState = val;
                                }
                              },
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            OutlinedButton(
                              onPressed: () => Navigator.pop(ctx),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: Colors.white70,
                                side: BorderSide(color: Colors.grey.shade600),
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 18, vertical: 10),
                                shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(8)),
                              ),
                              child: const Text("Cancel"),
                            ),
                            const SizedBox(width: 10),
                            ElevatedButton(
                              onPressed: () {
                                if (isProcessing) return;
                                isProcessing = true;

                                final plate =
                                    plateCtrl.text.trim().toUpperCase();
                                if (plate.isEmpty &&
                                    fullImagePath == null) {
                                  isProcessing = false;
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text(
                                          "Please enter a plate number or take a photo"),
                                    ),
                                  );
                                  return;
                                }

                                if (_isEditMode) {
                                  final editGuid = _editingVehicleGuid!;
                                  facilityController
                                      .updateScannedVehicleLocally(
                                    guid: editGuid,
                                    plateNumber: plate,
                                    state: currentSelectedState,
                                    vehicleImage: croppedImagePath ?? fullImagePath,
                                    croppedImage: croppedImagePath,
                                    latitude: scanLatitude,
                                    longitude: scanLongitude,
                                  );
                                } else {
                                  debugPrint(
                                      '--- NEW VEHICLE SCANNED & ADDED: $plate ---');

                                  facilityController
                                      .syncSingleVehicle(
                                    plateNumber: plate,
                                    state: currentSelectedState,
                                    vehicleImage: croppedImagePath ?? fullImagePath,
                                    croppedImage: croppedImagePath,
                                    latitude: scanLatitude,
                                    longitude: scanLongitude,
                                  );
                                }

                                // Reset editingVehicleGuid to null
                                facilityController.editingVehicleGuid.value =
                                    null;

                                // 1. Immediate Modal Pop: dismiss dialog overlay instantly without any delay
                                Get.back();

                                // 2. Return to the list screen immediately
                                if (mounted) {
                                  if (Navigator.canPop(context)) {
                                    Navigator.pop(context);
                                  } else {
                                    Get.offAllNamed(PlatesListScreen.id);
                                  }
                                }

                                try {
                                  final messenger = Get.context != null
                                      ? ScaffoldMessenger.of(Get.context!)
                                      : (context.mounted
                                          ? ScaffoldMessenger.of(context)
                                          : null);

                                  messenger?.showSnackBar(
                                    SnackBar(
                                      content: Row(
                                        children: [
                                          const Icon(Icons.check_circle,
                                              color: Colors.white,
                                              size: 20),
                                          const SizedBox(width: 8),
                                          Expanded(
                                            child: Text(
                                              _isEditMode
                                                  ? (plate.isNotEmpty
                                                      ? "Vehicle $plate updated successfully"
                                                      : "Vehicle updated successfully")
                                                  : (plate.isNotEmpty
                                                      ? "Vehicle $plate saved successfully"
                                                      : "Vehicle saved successfully"),
                                              style: const TextStyle(
                                                  color: Colors.white,
                                                  fontWeight:
                                                      FontWeight.w500),
                                            ),
                                          ),
                                        ],
                                      ),
                                      backgroundColor: Colors.green,
                                      duration: const Duration(seconds: 3),
                                      behavior: SnackBarBehavior.floating,
                                      shape: RoundedRectangleBorder(
                                        borderRadius:
                                            BorderRadius.circular(8),
                                      ),
                                    ),
                                  );
                                } catch (_) {}
                              },
                              style: ElevatedButton.styleFrom(
                                backgroundColor: blue,
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 22, vertical: 10),
                                shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(8)),
                              ),
                              child: Text(
                                _isEditMode
                                    ? "Update Vehicle"
                                    : "Save Vehicle",
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final facility =
        facilityController.selectedFacility.value?.facility_name ?? "Facility";
    final lot =
        facilityController.selectedLot.value?.lot_name ?? "Selected Lot";

    // Portrait layout
    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: _buildPortraitLayout(facility, lot),
      ),
    );
  }

  Widget _buildTopBar(String facility, String lot) {
    return Container(
      color: Colors.black.withValues(alpha: 0.8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: Row(
        children: [
          IconButton(
            icon: const Icon(Icons.arrow_back, color: Colors.white),
            onPressed: () {
              facilityController.editingVehicleGuid.value = null;
              Get.back();
            },
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Flexible(
                      child: Text(
                        lot,
                        style: const TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.bold),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (_isEditMode) ...[
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 7, vertical: 2),
                        decoration: BoxDecoration(
                          color: Colors.amber.withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(4),
                          border: Border.all(
                              color: Colors.amber.shade700, width: 1),
                        ),
                        child: Text(
                          'EDIT MODE',
                          style: TextStyle(
                            color: Colors.amber.shade300,
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                Text(
                  facility,
                  style: TextStyle(color: Colors.grey.shade400, fontSize: 12),
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          IconButton(
            icon: Icon(_isFlashOn ? Icons.flash_on : Icons.flash_off,
                color: _isFlashOn ? Colors.yellow : Colors.white),
            onPressed: _toggleFlash,
          ),
        ],
      ),
    );
  }

  Widget _buildViewfinder() {
    // Show a clear blocking error panel when a permission gate failed
    if (_permissionErrorMessage != null) {
      return Container(
        color: Colors.black,
        padding: const EdgeInsets.all(24),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.lock_outline, color: Colors.orange, size: 48),
              const SizedBox(height: 16),
              Text(
                _permissionErrorMessage!,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Colors.white70,
                  fontSize: 14,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 20),
              ElevatedButton.icon(
                onPressed: () => openAppSettings(),
                style: ElevatedButton.styleFrom(
                  backgroundColor: blue,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8)),
                ),
                icon: const Icon(Icons.settings, size: 16),
                label: const Text('Open App Settings'),
              ),
            ],
          ),
        ),
      );
    }

    if (!_isCameraReady || _cameraController == null) {
      return const Center(
          child: CircularProgressIndicator(color: Colors.white));
    }

    return Stack(
      alignment: Alignment.center,
      children: [
        KeyedSubtree(
          key: _previewKey,
          child: CameraPreview(_cameraController!),
        ),

        // Bounding Frame Overlay
        Container(
          key: _overlayKey,
          width: 260,
          height: 110,
          decoration: BoxDecoration(
            border: Border.all(color: Colors.redAccent, width: 3),
            borderRadius: BorderRadius.circular(12),
          ),
          child: const Align(
            alignment: Alignment.topCenter,
            child: Padding(
              padding: EdgeInsets.only(top: 6),
              child: Text(
                "ALIGN PLATE HERE",
                style: TextStyle(
                  color: Colors.redAccent,
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                  letterSpacing: 1.5,
                  backgroundColor: Colors.black54,
                ),
              ),
            ),
          ),
        ),

        if (_isProcessing)
          Container(
            color: Colors.black54,
            child: const Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CircularProgressIndicator(color: Colors.white),
                  SizedBox(height: 12),
                  Text(
                    "Recognizing Plate...",
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                      letterSpacing: 1.1,
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildPortraitLayout(String facility, String lot) {
    return Column(
      children: [
        // Top bar: Back, Title, Flash
        _buildTopBar(facility, lot),

        // Camera Viewfinder (fills available space)
        Expanded(
          child: ClipRRect(
            child: _buildViewfinder(),
          ),
        ),

        // Bottom Controls: Scan button
        Container(
          color: const Color(0xFF1E1E1E),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: SizedBox(
            width: double.infinity,
            height: 54,
            child: ElevatedButton.icon(
              onPressed: _onScanPressed,
              style: ElevatedButton.styleFrom(
                backgroundColor: blue,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10)),
                elevation: 3,
              ),
              icon: const Icon(Icons.camera_alt, size: 24),
              label: const Text(
                "SCAN",
                style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 18,
                    letterSpacing: 1.2),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
