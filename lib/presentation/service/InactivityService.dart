import 'dart:async';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../controllers/FacilityController.dart';

class InactivityService extends GetxService {
  DateTime? _lastInteractionTime;
  final Duration timeout = const Duration(hours: 1); // Set inactivity timeout (1 hour)
  final RxInt remainingSeconds = 3600.obs; // 1 hour = 3600 seconds
  Timer? _inactivityTimer;  // Timer to track inactivity

  // Load the last interaction time from shared preferences
  Future<void> _loadLastInteractionTime() async {
    final prefs = await SharedPreferences.getInstance();

    // Reset interaction time on each app launch (whether app is killed or resumed)
    _lastInteractionTime = DateTime.now();  // Set current time as interaction time
    _saveLastInteractionTime();  // Save current time as interaction time
    _updateRemainingTime();// Update the remaining time based on the new interaction time
    _startCountdown();
  }

  // Save the current interaction time to shared preferences
  Future<void> _saveLastInteractionTime() async {
    final prefs = await SharedPreferences.getInstance();
    prefs.setString('last_interaction_time', DateTime.now().toIso8601String());
  }

  // Detect user interaction and reset inactivity timer
  void userInteractionDetected() {
    _saveLastInteractionTime();
    remainingSeconds.value = timeout.inSeconds;  // Reset the remaining seconds to 1 hour
    _startCountdown();  // Restart the countdown timer on user interaction
  }

  // Update the remaining time based on the current time and last interaction time
  void _updateRemainingTime() {
    if (_lastInteractionTime != null) {
      final currentTime = DateTime.now();
      final diff = currentTime.difference(_lastInteractionTime!);
      final remaining = timeout - diff;
      remainingSeconds.value = remaining.inSeconds > 0 ? remaining.inSeconds : 0; // Prevent negative values
    }
  }

  // Start the countdown timer and check periodically
  void _startCountdown() {
    _inactivityTimer?.cancel();  // Cancel any existing timer
    _inactivityTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (remainingSeconds.value > 0) {
        remainingSeconds.value--;  // Decrease remaining time
      } else {
        timer.cancel();  // Stop the timer when inactivity timeout is reached
        _handleInactivity();  // Trigger logout after inactivity
      }
    });
  }

  // Handle user logout after inactivity timeout
  void _handleInactivity() {
    // Implement your logout logic here
    startTracking();
    Get.find<FacilityController>().logout();
  }

  // Start tracking inactivity
  Future<void> startTracking() async {
    await _loadLastInteractionTime();  // Load the last interaction time (set to current time every launch)
  }

  // Lifecycle listener to handle app resuming (background to foreground)
  void onAppResume() {
    _updateRemainingTime();  // Update the remaining time when the app is resumed
    _startCountdown();  // Restart the countdown timer when the app is resumed
  }

  @override
  void onClose() {
    super.onClose();
    _inactivityTimer?.cancel();  // Clean up the timer when the service is closed
  }
}
