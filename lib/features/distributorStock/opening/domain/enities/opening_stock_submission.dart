import 'dart:typed_data';

class OpeningStockSubmission {
  const OpeningStockSubmission({
    required this.payload,
    required this.billBytes,
    required this.billFilename,
  });

  final Map<String, dynamic> payload;
  final Uint8List billBytes;
  final String billFilename;
}
