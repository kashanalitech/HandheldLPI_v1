import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';

class PlateOcrResult {
  final String plateNumber;
  final String? detectedState;
  final double confidence;

  PlateOcrResult({
    required this.plateNumber,
    this.detectedState,
    this.confidence = 1.0,
  });
}

class PlateOcrService {
  final TextRecognizer _textRecognizer =
      TextRecognizer(script: TextRecognitionScript.latin);

  static final Map<String, String> stateKeywords = {
    'ALABAMA': 'US-AL',
    'ALASKA': 'US-AK',
    'ARIZONA': 'US-AZ',
    'ARKANSAS': 'US-AR',
    'CALIFORNIA': 'US-CA',
    'COLORADO': 'US-CO',
    'CONNECTICUT': 'US-CT',
    'DELAWARE': 'US-DE',
    'FLORIDA': 'US-FL',
    'GEORGIA': 'US-GA',
    'HAWAII': 'US-HI',
    'IDAHO': 'US-ID',
    'ILLINOIS': 'US-IL',
    'INDIANA': 'US-IN',
    'IOWA': 'US-IA',
    'KANSAS': 'US-KS',
    'KENTUCKY': 'US-KY',
    'LOUISIANA': 'US-LA',
    'MAINE': 'US-ME',
    'MARYLAND': 'US-MD',
    'MASSACHUSETTS': 'US-MA',
    'MICHIGAN': 'US-MI',
    'MINNESOTA': 'US-MN',
    'MISSISSIPPI': 'US-MS',
    'MISSOURI': 'US-MO',
    'MONTANA': 'US-MT',
    'NEBRASKA': 'US-NE',
    'NEVADA': 'US-NV',
    'NEW HAMPSHIRE': 'US-NH',
    'NEW JERSEY': 'US-NJ',
    'NEW MEXICO': 'US-NM',
    'NEW YORK': 'US-NY',
    'NORTH CAROLINA': 'US-NC',
    'NORTH DAKOTA': 'US-ND',
    'OHIO': 'US-OH',
    'OKLAHOMA': 'US-OK',
    'OREGON': 'US-OR',
    'PENNSYLVANIA': 'US-PA',
    'RHODE ISLAND': 'US-RI',
    'SOUTH CAROLINA': 'US-SC',
    'SOUTH DAKOTA': 'US-SD',
    'TENNESSEE': 'US-TN',
    'TEXAS': 'US-TX',
    'UTAH': 'US-UT',
    'VERMONT': 'US-VT',
    'VIRGINIA': 'US-VA',
    'WASHINGTON': 'US-WA',
    'WEST VIRGINIA': 'US-WV',
    'WISCONSIN': 'US-WI',
    'WYOMING': 'US-WY',
    'DISTRICT OF COLUMBIA': 'US-DC',
  };

  static final Set<String> noiseWords = {
    'EXPIRES', 'REGISTRATION', 'COMMERCIAL', 'PASSENGER', 'COUNTY',
    'DEALER', 'TRAILER', 'MOTORCYCLE', 'DISABLED', 'VETERAN',
    'SUNSHINE', 'STATE', 'THE', 'GARDEN', 'CENTENNIAL', 'OCEAN',
    'FIRST', 'FLIGHT', 'PEACH', 'EMPIRE', 'LAND', 'LINCOLN',
    'LONE', 'STAR', 'EVERGREEN', 'GRAND', 'CANYON', 'GREAT', 'LAKES',
    'KEYSTONE', 'NATURAL', 'CONSTITUTION', 'BEAUTIFUL', 'WILD',
    'WONDERFUL', 'DEC', 'JAN', 'FEB', 'MAR', 'APR', 'MAY', 'JUN',
    'JUL', 'AUG', 'SEP', 'OCT', 'NOV', '2024', '2025', '2026', '2027',
  };

  Future<PlateOcrResult?> recognizePlate(String imagePath) async {
    try {
      final inputImage = InputImage.fromFilePath(imagePath);
      final RecognizedText recognizedText =
          await _textRecognizer.processImage(inputImage);

      String? bestPlate;
      String? detectedState;
      double highestScore = 0.0;

      // Pass 1: Check for state names in any line or block
      for (final block in recognizedText.blocks) {
        for (final line in block.lines) {
          final upperLine = line.text.toUpperCase();
          for (final entry in stateKeywords.entries) {
            if (upperLine.contains(entry.key)) {
              detectedState = entry.value;
              break;
            }
          }
        }
      }

      // Pass 2: Score candidates for plate text
      for (final block in recognizedText.blocks) {
        for (final line in block.lines) {
          final rawText = line.text.toUpperCase().trim();

          // Token check
          final tokens = rawText.split(RegExp(r'\s+'));
          for (final token in tokens) {
            final cleaned = token.replaceAll(RegExp(r'[^A-Z0-9\-]'), '');
            final withoutDashes = cleaned.replaceAll('-', '');

            // Skip known noise words or state names
            if (noiseWords.contains(withoutDashes) ||
                stateKeywords.containsKey(withoutDashes)) {
              continue;
            }

            if (withoutDashes.length >= 4 && withoutDashes.length <= 8) {
              double score = 10.0;
              final hasLetter = RegExp(r'[A-Z]').hasMatch(withoutDashes);
              final hasDigit = RegExp(r'[0-9]').hasMatch(withoutDashes);

              // License plates almost always combine letters and digits (e.g. 12F0-326, ABC1234)
              if (hasLetter && hasDigit) {
                score += 25.0;
              }

              // Typical length 5-7 is optimal
              if (withoutDashes.length >= 5 && withoutDashes.length <= 7) {
                score += 15.0;
              }

              // Bonus if it contains hyphen or dash
              if (cleaned.contains('-')) {
                score += 5.0;
              }

              if (score > highestScore) {
                highestScore = score;
                bestPlate = cleaned;
              }
            }
          }

          // Full line check if single token didn't score high enough
          final lineCleaned = rawText.replaceAll(RegExp(r'[^A-Z0-9\-]'), '');
          final lineNoDash = lineCleaned.replaceAll('-', '');
          if (lineNoDash.length >= 4 && lineNoDash.length <= 8) {
            if (!noiseWords.contains(lineNoDash) && !stateKeywords.containsKey(lineNoDash)) {
              double score = 12.0;
              if (RegExp(r'[A-Z]').hasMatch(lineNoDash) && RegExp(r'[0-9]').hasMatch(lineNoDash)) {
                score += 25.0;
              }
              if (score > highestScore) {
                highestScore = score;
                bestPlate = lineCleaned;
              }
            }
          }
        }
      }

      // If no candidate scored high but recognizedText has lines, pick the longest alphanumeric line
      if (bestPlate == null) {
        for (final block in recognizedText.blocks) {
          for (final line in block.lines) {
            final cleaned = line.text.toUpperCase().replaceAll(RegExp(r'[^A-Z0-9\-]'), '').trim();
            final noDash = cleaned.replaceAll('-', '');
            if (noDash.length >= 3 && noDash.length <= 12 && !noiseWords.contains(noDash)) {
              bestPlate = cleaned;
              break;
            }
          }
          if (bestPlate != null) break;
        }
      }

      // Absolute fallback: if we still have nothing but OCR found text, return the longest token
      if (bestPlate == null && recognizedText.text.isNotEmpty) {
        String longestToken = '';
        final tokens = recognizedText.text.toUpperCase().split(RegExp(r'\s+'));
        for (final token in tokens) {
          final cleaned = token.replaceAll(RegExp(r'[^A-Z0-9]'), '');
          if (cleaned.length > longestToken.length && !noiseWords.contains(cleaned) && !stateKeywords.containsKey(cleaned)) {
            longestToken = cleaned;
          }
        }
        if (longestToken.isNotEmpty) {
          bestPlate = longestToken;
        }
      }

      if (bestPlate != null && bestPlate.isNotEmpty) {
        return PlateOcrResult(
          plateNumber: bestPlate,
          detectedState: detectedState,
          confidence: highestScore,
        );
      }

      return detectedState != null
          ? PlateOcrResult(plateNumber: '', detectedState: detectedState)
          : null;
    } catch (e) {
      debugPrint("PlateOcrService error: $e");
      return null;
    }
  }

  void dispose() {
    _textRecognizer.close();
  }
}
