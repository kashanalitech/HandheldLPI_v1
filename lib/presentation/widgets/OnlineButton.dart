import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';

import '../../theme/colors.dart';

class OnlineButton extends StatefulWidget {
  final EdgeInsets? padding;

  const OnlineButton({
    Key? key,
    this.padding,
  }) : super(key: key);

  @override
  State<OnlineButton> createState() => _OnlineButtonState();
}

class _OnlineButtonState extends State<OnlineButton> {
  bool isOnline = true; // Connectivity status
  late StreamSubscription<ConnectivityResult> connectivitySubscription;

  @override
  void initState() {
    super.initState();
    // Initialize connectivity subscription
    connectivitySubscription = Connectivity()
        .onConnectivityChanged
        .listen((ConnectivityResult result) {
      checkConnectivity(result);
    });

    // Initial check of connectivity
    checkInitialConnectivity();
  }

  @override
  void dispose() {
    // Cancel the subscription when disposing the widget
    connectivitySubscription.cancel();
    super.dispose();
  }

  // Function to check initial connectivity status
  // Function to check initial connectivity status
  // Function to check initial connectivity status
  Future<void> checkInitialConnectivity() async {
    var connectivityResult = await (Connectivity().checkConnectivity());
    checkConnectivity(connectivityResult);
  }

  // Function to handle connectivity status change
  void checkConnectivity(ConnectivityResult result) {
    setState(() {
      isOnline = result != ConnectivityResult.none;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: widget.padding ??
          const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            height: 8,
            width: 8,
            decoration: BoxDecoration(
                color: isOnline ? Colors.green : Colors.red,
                shape: BoxShape.circle),
          ),
          const SizedBox(
            width: 4,
          ),
          Text(
            isOnline ? 'Online' : 'Offline',
            style: const TextStyle(
                color: Colors.black, fontWeight: FontWeight.bold, fontSize: 13),
          ),
        ],
      ),
    );
  }
}
