import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../data/models/scan_object.dart';
import '../../theme/colors.dart';
import '../controllers/FacilityController.dart';

void showManualEntryDialog(BuildContext context, {VehicleData? existingRecord}) {
  final FacilityController facilityController = Get.find<FacilityController>();
  final bool isEditMode = existingRecord != null;
  final TextEditingController plateCtrl = TextEditingController(
    text: isEditMode ? (existingRecord.plateNumber ?? '') : '',
  );

  String currentSelectedState;
  if (isEditMode && existingRecord.state != null && existingRecord.state!.isNotEmpty) {
    currentSelectedState = existingRecord.state!;
  } else {
    currentSelectedState = facilityController.selectedState ??
        (facilityController.states.isNotEmpty
            ? facilityController.states.first
            : 'US-CA');
  }

  // Normalize state if needed (e.g. if passed 'CA' instead of 'US-CA')
  if (!facilityController.states.contains(currentSelectedState)) {
    if (facilityController.states.contains('US-$currentSelectedState')) {
      currentSelectedState = 'US-$currentSelectedState';
    }
  }

  String? errorMessage;

  showDialog(
    context: context,
    barrierDismissible: false,
    builder: (BuildContext ctx) {
      return StatefulBuilder(
        builder: (context, setModalState) {
          final availableStates = List<String>.from(facilityController.states);
          if (!availableStates.contains(currentSelectedState)) {
            availableStates.insert(0, currentSelectedState);
          }

          return Dialog(
            backgroundColor: Colors.white,
            surfaceTintColor: Colors.transparent,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(22),
              side: const BorderSide(color: Color(0xFFE2E8F0), width: 1.1),
            ),
            insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(22, 20, 22, 20),
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Dialog Header
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            width: 42,
                            height: 42,
                            decoration: BoxDecoration(
                              color: blue.withOpacity(0.08),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: blue.withOpacity(0.18),
                                width: 1,
                              ),
                            ),
                            child: Icon(
                              isEditMode ? Icons.edit_note_rounded : Icons.directions_car_rounded,
                              color: blue,
                              size: 22,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  isEditMode ? "Edit Vehicle Record" : "Manual Vehicle Entry",
                                  style: const TextStyle(
                                    color: Color(0xFF0F172A),
                                    fontSize: 17.5,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: -0.2,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  isEditMode
                                      ? "Update plate or jurisdiction for this patrol record"
                                      : "Log license plate and jurisdiction to patrol session",
                                  style: TextStyle(
                                    color: Colors.blueGrey.shade600,
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w400,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 6),
                          Material(
                            color: Colors.transparent,
                            child: InkWell(
                              borderRadius: BorderRadius.circular(10),
                              onTap: () => Navigator.pop(ctx),
                              child: Container(
                                width: 32,
                                height: 32,
                                decoration: BoxDecoration(
                                  color: const Color(0xFFF1F5F9),
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(
                                    color: const Color(0xFFE2E8F0),
                                    width: 1,
                                  ),
                                ),
                                child: const Icon(
                                  Icons.close_rounded,
                                  color: Color(0xFF64748B),
                                  size: 17,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),

                      // Plate Number Section Label
                      const Text(
                        "LICENSE PLATE NUMBER",
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF475569),
                          letterSpacing: 0.8,
                        ),
                      ),
                      const SizedBox(height: 6),

                      // Plate Number TextField
                      TextField(
                        controller: plateCtrl,
                        autofocus: true,
                        textCapitalization: TextCapitalization.characters,
                        style: const TextStyle(
                          color: Color(0xFF0F172A),
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1.8,
                        ),
                        decoration: InputDecoration(
                          hintText: "ENTER PLATE NUMBER",
                          hintStyle: const TextStyle(
                            color: Color(0xFF94A3B8),
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                            letterSpacing: 1.2,
                          ),
                          errorText: errorMessage,
                          errorStyle: const TextStyle(
                            color: Color(0xFFDC2626),
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                          ),
                          isDense: true,
                          filled: true,
                          fillColor: const Color(0xFFF8FAFC),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 13,
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: const BorderSide(
                              color: Color(0xFFCBD5E1),
                              width: 1.1,
                            ),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: const BorderSide(
                              color: Color(0xFFCBD5E1),
                              width: 1.1,
                            ),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide(
                              color: blue,
                              width: 1.8,
                            ),
                          ),
                          errorBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: const BorderSide(
                              color: Color(0xFFDC2626),
                              width: 1.2,
                            ),
                          ),
                          focusedErrorBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: const BorderSide(
                              color: Color(0xFFDC2626),
                              width: 1.8,
                            ),
                          ),
                          prefixIcon: Icon(
                            Icons.badge_outlined,
                            color: blue,
                            size: 20,
                          ),
                          suffixIcon: plateCtrl.text.isNotEmpty
                              ? IconButton(
                                  icon: const Icon(
                                    Icons.cancel_rounded,
                                    color: Color(0xFF94A3B8),
                                    size: 18,
                                  ),
                                  onPressed: () {
                                    plateCtrl.clear();
                                    setModalState(() {});
                                  },
                                )
                              : null,
                        ),
                        onChanged: (_) {
                          if (errorMessage != null) {
                            setModalState(() => errorMessage = null);
                          } else {
                            setModalState(() {});
                          }
                        },
                      ),
                      const SizedBox(height: 16),

                      // State / Jurisdiction Section Label
                      const Text(
                        "STATE / JURISDICTION",
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF475569),
                          letterSpacing: 0.8,
                        ),
                      ),
                      const SizedBox(height: 6),

                      // State / Jurisdiction Dropdown
                      DropdownButtonFormField<String>(
                        value: availableStates.contains(currentSelectedState)
                            ? currentSelectedState
                            : (availableStates.isNotEmpty
                                ? availableStates.first
                                : null),
                        dropdownColor: Colors.white,
                        borderRadius: BorderRadius.circular(14),
                        icon: const Icon(
                          Icons.keyboard_arrow_down_rounded,
                          color: Color(0xFF64748B),
                          size: 20,
                        ),
                        style: const TextStyle(
                          color: Color(0xFF0F172A),
                          fontSize: 14.5,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.4,
                        ),
                        isDense: true,
                        decoration: InputDecoration(
                          filled: true,
                          fillColor: const Color(0xFFF8FAFC),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 12,
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: const BorderSide(
                              color: Color(0xFFCBD5E1),
                              width: 1.1,
                            ),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: const BorderSide(
                              color: Color(0xFFCBD5E1),
                              width: 1.1,
                            ),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide(
                              color: blue,
                              width: 1.8,
                            ),
                          ),
                          prefixIcon: Icon(
                            Icons.public_rounded,
                            color: blue,
                            size: 20,
                          ),
                        ),
                        items: availableStates.map((st) {
                          return DropdownMenuItem<String>(
                            value: st,
                            child: Text(
                              st,
                              style: const TextStyle(
                                color: Color(0xFF0F172A),
                                fontWeight: FontWeight.w600,
                              ),
                            ),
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
                      const SizedBox(height: 22),

                      // Actions: Cancel & Save/Update Vehicle
                      Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          OutlinedButton(
                            onPressed: () => Navigator.pop(ctx),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: const Color(0xFF475569),
                              side: const BorderSide(
                                color: Color(0xFFCBD5E1),
                                width: 1.2,
                              ),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 18,
                                vertical: 12,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ),
                            child: const Text(
                              "Cancel",
                              style: TextStyle(
                                fontWeight: FontWeight.w600,
                                fontSize: 13.5,
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          ElevatedButton(
                            onPressed: () {
                              final plate =
                                  plateCtrl.text.trim().toUpperCase();
                              if (plate.isEmpty) {
                                setModalState(() {
                                  errorMessage =
                                      "Please enter a plate number";
                                });
                                return;
                              }

                              // If in Edit Mode, update record and return
                              if (isEditMode) {
                                facilityController.editPlateLocally(
                                  vehicleGuid: existingRecord.id ?? '',
                                  updatedPlate: plate,
                                  updatedState: currentSelectedState,
                                );

                                // Close dialog immediately
                                Get.back();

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
                                          const Icon(
                                            Icons.check_circle_rounded,
                                            color: Colors.white,
                                            size: 20,
                                          ),
                                          const SizedBox(width: 8),
                                          Expanded(
                                            child: Text(
                                              "Vehicle $plate updated successfully",
                                              style: const TextStyle(
                                                fontWeight: FontWeight.w600,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                      backgroundColor: const Color(0xFF059669),
                                      duration: const Duration(seconds: 3),
                                      behavior: SnackBarBehavior.floating,
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                    ),
                                  );
                                } catch (_) {}
                                return;
                              }

                              // 1. Call GetX Controller method to add vehicle locally
                              final controller = Get.find<FacilityController>();
                              controller.addManualVehicle(
                                plate: plate,
                                state: currentSelectedState,
                              );

                              // 2. Close dialog immediately
                              Get.back();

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
                                        const Icon(
                                          Icons.check_circle_rounded,
                                          color: Colors.white,
                                          size: 20,
                                        ),
                                        const SizedBox(width: 8),
                                        Expanded(
                                          child: Text(
                                            "Vehicle $plate saved successfully",
                                            style: const TextStyle(
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    backgroundColor: const Color(0xFF059669),
                                    duration: const Duration(seconds: 3),
                                    behavior: SnackBarBehavior.floating,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                  ),
                                );
                              } catch (_) {}
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: blue,
                              foregroundColor: Colors.white,
                              elevation: 0,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 22,
                                vertical: 12,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ),
                            child: Text(
                              isEditMode
                                  ? "Update Vehicle"
                                  : "Save Vehicle",
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 13.5,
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
        },
      );
    },
  );
}

