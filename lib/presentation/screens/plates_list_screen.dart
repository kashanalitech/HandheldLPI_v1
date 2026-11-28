import 'dart:convert';
import 'dart:io';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import '../../data/models/scan_object.dart';
import '../../theme/colors.dart';
import '../controllers/FacilityController.dart';
import '../dialogs/manual_entry_dialog.dart';
import '../widgets/OnlineButton.dart';
import 'facility_screen.dart';
import 'single_scan_screen.dart';

class PlatesListScreen extends StatefulWidget {
  static const String id = 'PlatesListScreen';

  final String? lotId;
  final String? facilityId;

  const PlatesListScreen({
    super.key,
    this.lotId,
    this.facilityId,
  });

  @override
  State<PlatesListScreen> createState() => _PlatesListScreenState();
}

class _PlatesListScreenState extends State<PlatesListScreen> {
  final FacilityController facilityController = Get.find<FacilityController>();

  @override
  void initState() {
    super.initState();
    SystemChrome.setPreferredOrientations([
      DeviceOrientation.portraitUp,
      DeviceOrientation.portraitDown,
    ]);

    _initAsyncDataFetch();
  }

  void _initAsyncDataFetch() {
    // Resolve lotId and facilityId from widget params, Get.arguments, or controller
    final activeLotId = widget.lotId ??
        (Get.arguments is Map ? Get.arguments['lotId']?.toString() : null) ??
        facilityController.selectedLot.value?.lot_id ??
        facilityController.selectedFacility.value?.facility_id ??
        '';

    final activeFacilityId = widget.facilityId ??
        (Get.arguments is Map ? Get.arguments['facilityId']?.toString() : null) ??
        facilityController.selectedFacilityId.value;

    if (activeFacilityId.isNotEmpty &&
        facilityController.selectedFacilityId.value != activeFacilityId) {
      facilityController.selectedFacilityId.value = activeFacilityId;
    }

    if (activeLotId.isNotEmpty &&
        facilityController.selectedLot.value?.lot_id != activeLotId) {
      facilityController.selectLotByIdSync(activeLotId, activeFacilityId);
    }

    // Trigger asynchronous data fetching without blocking UI transition
    final targetId = activeLotId.isNotEmpty ? activeLotId : activeFacilityId;
    if (targetId.isNotEmpty) {
      final lotName = facilityController.selectedLot.value?.lot_name;
      facilityController.fetchScansForLot(targetId, lotName: lotName);
    }
  }

  Map<String, String> _formatDateTime(String? isoString) {
    if (isoString == null || isoString.isEmpty) {
      return {'time': '--:--', 'date': ''};
    }
    try {
      final dt = DateTime.parse(isoString).toLocal();
      final hour = dt.hour % 12 == 0 ? 12 : dt.hour % 12;
      final minute = dt.minute.toString().padLeft(2, '0');
      final period = dt.hour >= 12 ? 'PM' : 'AM';
      final months = [
        'Jan',
        'Feb',
        'Mar',
        'Apr',
        'May',
        'Jun',
        'Jul',
        'Aug',
        'Sep',
        'Oct',
        'Nov',
        'Dec'
      ];
      final month = months[dt.month - 1];
      return {
        'time': '$hour:$minute $period',
        'date': '$month ${dt.day}',
      };
    } catch (_) {
      return {'time': isoString, 'date': ''};
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: true,
      onPopInvoked: (didPop) {
        facilityController.vehiclesData.clear();
        facilityController.isLoading.value = false;
      },
      child: Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      body: SafeArea(
        child: Column(
          children: [
            // Top Bar
            _buildTopBar(),

            // Scanned Plates List / Shimmer Loading / Empty State
            Expanded(
              child: Obx(() {
                if (facilityController.isLoading.value &&
                    facilityController.vehiclesData.isEmpty) {
                  return _buildShimmerLoading();
                }

                final vehicles = facilityController.vehiclesData;
                final activeId = facilityController.selectedLot.value?.lot_id ??
                    facilityController.selectedFacility.value?.facility_id ??
                    '';

                if (vehicles.isEmpty) {
                  return LayoutBuilder(
                    builder: (context, constraints) => SingleChildScrollView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      child: ConstrainedBox(
                        constraints:
                            BoxConstraints(minHeight: constraints.maxHeight),
                        child: _buildEmptyState(),
                      ),
                    ),
                  );
                }

                return ListView.separated(
                  physics: const AlwaysScrollableScrollPhysics(
                    parent: BouncingScrollPhysics(),
                  ),
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                  itemCount: vehicles.length,
                  separatorBuilder: (context, index) =>
                      const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    final vehicle = vehicles[index];
                    return _buildPlateCard(vehicle, index);
                  },
                );
              }),
            ),

            // Sticky Bottom Scan Bar
            _buildBottomScanBar(),
          ],
        ),
      ),
    ));
  }

  Widget _buildTopBar() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
      decoration: BoxDecoration(
        color: Colors.white,
        border: const Border(
          bottom: BorderSide(
            color: Color(0xFFE2E8F0),
            width: 1.1,
          ),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.025),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          Material(
            color: Colors.transparent,
            child: InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: () {
                facilityController.vehiclesData.clear();
                facilityController.isLoading.value = false;
                if (Navigator.canPop(context)) {
                  Navigator.pop(context);
                } else {
                  Get.offAllNamed(FacilityScreen.id);
                }
              },
              child: Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: const Color(0xFFF1F5F9),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: const Color(0xFFE2E8F0),
                    width: 1,
                  ),
                ),
                child: const Icon(
                  Icons.arrow_back_rounded,
                  color: Color(0xFF0F172A),
                  size: 19,
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Obx(() {
              final lotName = facilityController.selectedLot.value?.lot_name ??
                  "Parking Lot";
              final facilityName =
                  facilityController.selectedFacility.value?.facility_name ??
                      "Facility";
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    lotName,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF0F172A),
                      letterSpacing: -0.3,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 1),
                  Row(
                    children: [
                      Icon(
                        Icons.domain_rounded,
                        size: 12,
                        color: Colors.blueGrey.shade400,
                      ),
                      const SizedBox(width: 4),
                      Flexible(
                        child: Text(
                          facilityName,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                            color: Colors.blueGrey.shade600,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ],
              );
            }),
          ),
          Obx(() {
            final count = facilityController.vehiclesData.length;
            final isSyncing = facilityController.isSyncingLot.value;
            return Container(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
              margin: const EdgeInsets.only(right: 6),
              decoration: BoxDecoration(
                color: blue.withOpacity(0.08),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: blue.withOpacity(0.18),
                  width: 1,
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (isSyncing) ...[
                    SizedBox(
                      width: 7,
                      height: 7,
                      child: CircularProgressIndicator(
                        strokeWidth: 1.5,
                        valueColor: AlwaysStoppedAnimation<Color>(blue),
                      ),
                    ),
                    const SizedBox(width: 5),
                  ] else ...[
                    Container(
                      width: 6,
                      height: 6,
                      decoration: BoxDecoration(
                        color: blue,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 5),
                  ],
                  Text(
                    '$count ${count == 1 ? "plate" : "plates"}',
                    style: TextStyle(
                      color: blue,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.1,
                    ),
                  ),
                ],
              ),
            );
          }),
          const OnlineButton(),
        ],
      ),
    );
  }

  /// Shimmer loading skeleton that mirrors plate cards
  Widget _buildShimmerLoading() {
    return _ShimmerEffect(
      child: ListView.separated(
        physics: const NeverScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
        itemCount: 6,
        separatorBuilder: (context, index) => const SizedBox(height: 10),
        itemBuilder: (context, index) {
          return Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: const Color(0xFFE2E8F0),
                width: 1.1,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.02),
                  blurRadius: 6,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                // Shimmer Plate/Crop Placeholder
                Container(
                  width: 82,
                  height: 52,
                  decoration: BoxDecoration(
                    color: const Color(0xFFE2E8F0),
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                const SizedBox(width: 12),

                // Shimmer Info Block
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Plate and state placeholders
                      Row(
                        children: [
                          Container(
                            width: 88,
                            height: 16,
                            decoration: BoxDecoration(
                              color: const Color(0xFFE2E8F0),
                              borderRadius: BorderRadius.circular(4),
                            ),
                          ),
                          const SizedBox(width: 6),
                          Container(
                            width: 32,
                            height: 14,
                            decoration: BoxDecoration(
                              color: const Color(0xFFE2E8F0),
                              borderRadius: BorderRadius.circular(4),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 7),
                      // Time and date placeholder
                      Container(
                        width: 120,
                        height: 11,
                        decoration: BoxDecoration(
                          color: const Color(0xFFE2E8F0),
                          borderRadius: BorderRadius.circular(3),
                        ),
                      ),
                      const SizedBox(height: 7),
                      // GPS placeholder
                      Container(
                        width: 95,
                        height: 15,
                        decoration: BoxDecoration(
                          color: const Color(0xFFE2E8F0),
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),

                // Shimmer Action buttons
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        color: const Color(0xFFE2E8F0),
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Container(
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        color: const Color(0xFFE2E8F0),
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 92,
              height: 92,
              decoration: BoxDecoration(
                color: blue.withOpacity(0.06),
                shape: BoxShape.circle,
                border: Border.all(
                  color: blue.withOpacity(0.14),
                  width: 1.5,
                ),
              ),
              child: Center(
                child: Container(
                  width: 66,
                  height: 66,
                  decoration: BoxDecoration(
                    color: blue.withOpacity(0.1),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.directions_car_rounded,
                    size: 34,
                    color: blue,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 22),
            const Text(
              "NO PLATES FOUND",
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.5,
                color: Color(0xFF0F172A),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              "No license plates have been scanned for this lot yet.\nTap the Scan button below to start patrolling.",
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13,
                color: Colors.blueGrey.shade600,
                height: 1.45,
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Authentic embossed metallic license plate badge
  Widget _buildPlateBadge(String plate, String state) {
    final stateDisplay = state.replaceFirst('US-', '').trim();
    return Container(
      width: 84,
      height: 52,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFFFFF7ED), // Specular light highlight
            Color(0xFFFED7AA), // Light amber
            Color(0xFFFB923C), // Classic automotive amber
            Color(0xFFEA580C), // Deep rich orange bevel
          ],
          stops: [0.0, 0.22, 0.65, 1.0],
        ),
        borderRadius: BorderRadius.circular(9),
        border: Border.all(
          color: const Color(0xFF9A3412),
          width: 1.3,
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFFEA580C).withOpacity(0.24),
            blurRadius: 5,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Stack(
        children: [
          // Stamped debossed inner perimeter rim
          Positioned.fill(
            child: Container(
              margin: const EdgeInsets.all(2.5),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(6.5),
                border: Border.all(
                  color: const Color(0xFF7C2D12).withOpacity(0.35),
                  width: 0.9,
                ),
              ),
            ),
          ),

          // 4 Authentic 3D Chrome Screw Rivets
          Positioned(top: 4, left: 4.5, child: _buildRivetDot()),
          Positioned(top: 4, right: 4.5, child: _buildRivetDot()),
          Positioned(bottom: 4, left: 4.5, child: _buildRivetDot()),
          Positioned(bottom: 4, right: 4.5, child: _buildRivetDot()),

          // Plate content
          Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (stateDisplay.isNotEmpty)
                    Text(
                      stateDisplay.toUpperCase(),
                      style: TextStyle(
                        fontSize: 8,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1.5,
                        color: const Color(0xFF1C1917),
                        height: 1.0,
                        shadows: [
                          Shadow(
                            color: const Color(0xFFFEF3C7).withOpacity(0.9),
                            offset: const Offset(0, 0.6),
                            blurRadius: 0.3,
                          ),
                        ],
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  const SizedBox(height: 1.5),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      plate.toUpperCase(),
                      style: TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1.4,
                        color: const Color(0xFF0C0A09),
                        height: 1.1,
                        shadows: [
                          Shadow(
                            color: const Color(0xFFFEF3C7).withOpacity(0.9),
                            offset: const Offset(0, 0.8),
                            blurRadius: 0.4,
                          ),
                          Shadow(
                            color: Colors.black.withOpacity(0.35),
                            offset: const Offset(0, -0.4),
                            blurRadius: 0.4,
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// 3D Chrome Screw Fastener with radial specular highlight
  Widget _buildRivetDot() {
    return Container(
      width: 5,
      height: 5,
      decoration: BoxDecoration(
        gradient: const RadialGradient(
          center: Alignment(-0.25, -0.25),
          colors: [
            Color(0xFFFFFFFF), // Chrome glint
            Color(0xFFCBD5E1), // Silver metal
            Color(0xFF475569), // Beveled edge shadow
          ],
          stops: [0.0, 0.5, 1.0],
        ),
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.3),
            blurRadius: 1,
            offset: const Offset(0, 0.7),
          ),
        ],
      ),
    );
  }

  Widget _buildCropImage(String path, {String plate = '', String state = ''}) {
    final bool isNetwork =
        path.startsWith('http://') || path.startsWith('https://');
    final bool isBase64 = path.startsWith('data:image') ||
        (!isNetwork &&
            !path.contains('/') &&
            !path.contains('\\') &&
            path.length > 100);

    Widget imageWidget;
    if (isNetwork) {
      imageWidget = CachedNetworkImage(
        imageUrl: path,
        width: 84,
        height: 52,
        memCacheWidth: 200,
        memCacheHeight: 120,
        maxWidthDiskCache: 400,
        maxHeightDiskCache: 240,
        fit: BoxFit.cover,
        placeholder: (context, url) => Container(
          color: const Color(0xFFF1F5F9),
          child: const Center(
            child: SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
          ),
        ),
        errorWidget: (context, url, error) =>
            _buildPlateBadge(plate, state),
      );
    } else if (isBase64) {
      try {
        final cleanBase64 = path.contains(',') ? path.split(',').last : path;
        final bytes =
            base64Decode(cleanBase64.replaceAll(RegExp(r'\s+'), ''));
        imageWidget = Image.memory(
          bytes,
          width: 84,
          height: 52,
          cacheWidth: 200,
          cacheHeight: 120,
          fit: BoxFit.cover,
          errorBuilder: (context, error, stackTrace) =>
              _buildPlateBadge(plate, state),
        );
      } catch (_) {
        return _buildPlateBadge(plate, state);
      }
    } else {
      imageWidget = Image.file(
        File(path),
        width: 84,
        height: 52,
        cacheWidth: 200,
        cacheHeight: 120,
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) =>
            _buildPlateBadge(plate, state),
      );
    }

    return Container(
      width: 84,
      height: 52,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: const Color(0xFFCBD5E1),
          width: 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.06),
            blurRadius: 5,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Stack(
        children: [
          Positioned.fill(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(8.8),
              child: imageWidget,
            ),
          ),
          // Camera inspection micro-badge
          Positioned(
            bottom: 3,
            right: 3,
            child: Container(
              padding: const EdgeInsets.all(2.5),
              decoration: BoxDecoration(
                color: Colors.black.withOpacity(0.55),
                borderRadius: BorderRadius.circular(4),
              ),
              child: const Icon(
                Icons.camera_alt_rounded,
                size: 9,
                color: Colors.white,
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _onEditVehicle(VehicleData vehicle, int index) async {
    final isManual = vehicle.isManualEntry ||
        vehicle.imagePath == null ||
        vehicle.imagePath!.isEmpty;

    if (isManual) {
      if (!(await facilityController.enforceLocationGuard())) return;
      showManualEntryDialog(context, existingRecord: vehicle);
    } else {
      facilityController.editingVehicleGuid.value = vehicle.id;
      Get.toNamed(
        SingleScanScreen.id,
        arguments: {
          'editingVehicleGuid': vehicle.id,
          'vehicleToEdit': vehicle,
        },
      );
    }
  }

  Widget _buildPlateCard(VehicleData vehicle, int index) {
    final plate = vehicle.plateNumber?.isNotEmpty == true
        ? vehicle.plateNumber!
        : 'UNKNOWN';
    final state = vehicle.state ?? '';
    final dateTimeMap = _formatDateTime(vehicle.timeStamp);

    // Check if cropped image or captured plate image exists
    final String? cropImagePath =
        (vehicle.croppedImage != null && vehicle.croppedImage!.isNotEmpty)
            ? vehicle.croppedImage
            : (vehicle.vehicleImage != null && vehicle.vehicleImage!.isNotEmpty
                ? vehicle.vehicleImage
                : null);

    final bool hasCropImage =
        cropImagePath != null && cropImagePath.trim().isNotEmpty;

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: const Color(0xFFE2E8F0),
          width: 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0F172A).withOpacity(0.04),
            blurRadius: 12,
            offset: const Offset(0, 3),
          ),
          BoxShadow(
            color: blue.withOpacity(0.03),
            blurRadius: 20,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: () {
            _onEditVehicle(vehicle, index);
          },
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                // Left slot: Cropped Image or Custom Styled Plate Badge
                hasCropImage && cropImagePath != null
                    ? _buildCropImage(cropImagePath, plate: plate, state: state)
                    : _buildPlateBadge(plate, state),
                const SizedBox(width: 12),

                // Plate details: Plate & State, Time & Date, GPS Status Indicator
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Plate number & state chip (Protected against ellipsis truncation)
                      Row(
                        children: [
                          Flexible(
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerLeft,
                              child: Text(
                                plate,
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: 0.8,
                                  color: Color(0xFF0F172A),
                                ),
                              ),
                            ),
                          ),
                          if (state.isNotEmpty) ...[
                            const SizedBox(width: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: blue.withOpacity(0.08),
                                borderRadius: BorderRadius.circular(6),
                                border: Border.all(
                                  color: blue.withOpacity(0.18),
                                  width: 0.8,
                                ),
                              ),
                              child: Text(
                                state,
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
                                  color: blue,
                                  letterSpacing: 0.4,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 5),

                      // Timestamp (HH:mm AM/PM) and Date
                      Row(
                        children: [
                          Icon(
                            Icons.schedule_rounded,
                            size: 12.5,
                            color: Colors.blueGrey.shade400,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            dateTimeMap['time']!,
                            style: const TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFF334155),
                            ),
                          ),
                          if (dateTimeMap['date']!.isNotEmpty) ...[
                            const SizedBox(width: 5),
                            const Text(
                              "•",
                              style: TextStyle(
                                color: Color(0xFF94A3B8),
                                fontSize: 10,
                              ),
                            ),
                            const SizedBox(width: 5),
                            Flexible(
                              child: Text(
                                dateTimeMap['date']!,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w500,
                                  color: Colors.blueGrey.shade600,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 5),

                      // GPS Status Indicator
                      Row(
                        children: [
                          if (vehicle.latitude != null &&
                              vehicle.longitude != null)
                            Flexible(
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: Alignment.centerLeft,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6.5,
                                    vertical: 2.5,
                                  ),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFECFDF5),
                                    borderRadius: BorderRadius.circular(5),
                                    border: Border.all(
                                      color: const Color(0xFFA7F3D0),
                                      width: 0.8,
                                    ),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const Icon(
                                        Icons.location_on_rounded,
                                        size: 11,
                                        color: Color(0xFF059669),
                                      ),
                                      const SizedBox(width: 3.5),
                                      Text(
                                        'GPS (${vehicle.latitude!.toStringAsFixed(4)}, ${vehicle.longitude!.toStringAsFixed(4)})',
                                        style: const TextStyle(
                                          fontSize: 9.5,
                                          fontWeight: FontWeight.w700,
                                          color: Color(0xFF065F46),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            )
                          else
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6.5,
                                vertical: 2.5,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFFF1F5F9),
                                borderRadius: BorderRadius.circular(5),
                                border: Border.all(
                                  color: const Color(0xFFE2E8F0),
                                  width: 0.8,
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.location_off_rounded,
                                    size: 11,
                                    color: Colors.blueGrey.shade400,
                                  ),
                                  const SizedBox(width: 3.5),
                                  Text(
                                    'No GPS',
                                    style: TextStyle(
                                      fontSize: 9.5,
                                      fontWeight: FontWeight.w600,
                                      color: Colors.blueGrey.shade600,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),

                // Action Buttons: Edit and Delete with modern squircle styling
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Material(
                      color: Colors.transparent,
                      child: InkWell(
                        borderRadius: BorderRadius.circular(10),
                        onTap: () {
                          _onEditVehicle(vehicle, index);
                        },
                        child: Container(
                          width: 34,
                          height: 34,
                          decoration: BoxDecoration(
                            color: const Color(0xFFF0F9FF),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: const Color(0xFFBAE6FD),
                              width: 1.1,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: blue.withOpacity(0.04),
                                blurRadius: 4,
                                offset: const Offset(0, 1),
                              ),
                            ],
                          ),
                          child: Icon(
                            Icons.edit_rounded,
                            size: 16,
                            color: blue,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 7),
                    Material(
                      color: Colors.transparent,
                      child: InkWell(
                        borderRadius: BorderRadius.circular(10),
                        onTap: () {
                          _showDeleteConfirmationDialog(context, vehicle);
                        },
                        child: Container(
                          width: 34,
                          height: 34,
                          decoration: BoxDecoration(
                            color: const Color(0xFFFEF2F2),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: const Color(0xFFFECACA),
                              width: 1.1,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color:
                                    const Color(0xFFDC2626).withOpacity(0.04),
                                blurRadius: 4,
                                offset: const Offset(0, 1),
                              ),
                            ],
                          ),
                          child: const Icon(
                            Icons.delete_outline_rounded,
                            size: 16,
                            color: Color(0xFFDC2626),
                          ),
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
    );
  }

  void _showDeleteConfirmationDialog(
      BuildContext context, VehicleData vehicle) {
    final plateStr = vehicle.plateNumber?.isNotEmpty == true
        ? vehicle.plateNumber!
        : 'this vehicle';

    showDialog(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          backgroundColor: Colors.white,
          surfaceTintColor: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: const BorderSide(color: Color(0xFFE2E8F0), width: 1.1),
          ),
          contentPadding: const EdgeInsets.fromLTRB(22, 22, 22, 10),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: const Color(0xFFFEF2F2),
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: const Color(0xFFFEE2E2),
                    width: 1.5,
                  ),
                ),
                child: const Icon(
                  Icons.delete_forever_rounded,
                  color: Color(0xFFDC2626),
                  size: 26,
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                "Delete Plate Record",
                style: TextStyle(
                  color: Color(0xFF0F172A),
                  fontWeight: FontWeight.w800,
                  fontSize: 18,
                  letterSpacing: -0.2,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                "Are you sure you want to delete plate \"$plateStr\"? This record will be removed from this patrol session.",
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.blueGrey.shade600,
                  fontSize: 13,
                  height: 1.45,
                ),
              ),
            ],
          ),
          actionsPadding: const EdgeInsets.fromLTRB(18, 12, 18, 18),
          actions: [
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: const Color(0xFF475569),
                      side: const BorderSide(
                          color: Color(0xFFCBD5E1), width: 1.2),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                    onPressed: () => Navigator.pop(dialogContext),
                    child: const Text(
                      "Cancel",
                      style:
                          TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFDC2626),
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                    onPressed: () async {
                      Navigator.pop(dialogContext);
                      await facilityController.deletePlateLocally(vehicle.id ?? '');
                    },
                    child: const Text(
                      "Delete",
                      style:
                          TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                    ),
                  ),
                ),
              ],
            ),
          ],
        );
      },
    );
  }

  Widget _buildBottomScanBar() {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
      decoration: BoxDecoration(
        color: Colors.white,
        border: const Border(
          top: BorderSide(
            color: Color(0xFFE2E8F0),
            width: 1.1,
          ),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 10,
            offset: const Offset(0, -3),
          ),
        ],
      ),
      child: SizedBox(
        height: 50,
        child: Row(
          children: [
            Expanded(
              child: ElevatedButton.icon(
                onPressed: () {
                  facilityController.clearVehicleData();
                  facilityController.editingVehicleGuid.value = null;
                  Get.toNamed(SingleScanScreen.id);
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: blue,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shadowColor: blue.withOpacity(0.3),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                icon: const Icon(Icons.qr_code_scanner_rounded, size: 21),
                label: const Text(
                  "SCAN",
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.1,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () async {
                  if (!(await facilityController.enforceLocationGuard())) return;

                  // ADD THIS LINE TO FIX THE ISSUE:
                  await facilityController.fetchCurrentLocation();

                  showManualEntryDialog(context);
                },
                style: OutlinedButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: blue,
                  elevation: 0,
                  side: BorderSide(color: blue, width: 1.4),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                icon: const Icon(Icons.edit_note_rounded, size: 22),
                label: Text(
                  "MANUAL",
                  style: TextStyle(
                    color: blue,
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.1,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Custom zero-dependency animated shimmer shader effect
class _ShimmerEffect extends StatefulWidget {
  final Widget child;
  const _ShimmerEffect({required this.child});

  @override
  State<_ShimmerEffect> createState() => _ShimmerEffectState();
}

class _ShimmerEffectState extends State<_ShimmerEffect>
    with SingleTickerProviderStateMixin {
  late AnimationController _shimmerController;

  @override
  void initState() {
    super.initState();
    _shimmerController = AnimationController.unbounded(vsync: this)
      ..repeat(min: -0.5, max: 1.5, period: const Duration(milliseconds: 1400));
  }

  @override
  void dispose() {
    _shimmerController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _shimmerController,
      builder: (context, child) {
        return ShaderMask(
          blendMode: BlendMode.srcATop,
          shaderCallback: (bounds) {
            return LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: const [
                Color(0xFFE2E8F0),
                Color(0xFFF8FAFC),
                Color(0xFFE2E8F0),
              ],
              stops: const [0.0, 0.5, 1.0],
              transform: _SlidingGradientTransform(
                slidePercent: _shimmerController.value,
              ),
            ).createShader(bounds);
          },
          child: child,
        );
      },
      child: widget.child,
    );
  }
}

class _SlidingGradientTransform extends GradientTransform {
  const _SlidingGradientTransform({required this.slidePercent});

  final double slidePercent;

  @override
  Matrix4? transform(Rect bounds, {TextDirection? textDirection}) {
    return Matrix4.translationValues(bounds.width * slidePercent, 0.0, 0.0);
  }
}
