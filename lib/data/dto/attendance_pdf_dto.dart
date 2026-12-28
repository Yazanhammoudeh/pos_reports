import 'dart:convert';
import 'dart:typed_data';

/// Response of `/api/getAttendanceHistoryPdf?id=<attendance record id>`.
///
/// The server returns the PDF as base64 inside the standard envelope:
/// {"success":true,"message":"OK","data":{"id":35,
///  "fileName":"attendance-35.pdf","contentType":"application/pdf",
///  "pdfBase64":"JVBERi0..."}}
class AttendancePdf {
  const AttendancePdf({
    required this.id,
    required this.fileName,
    required this.contentType,
    required this.pdfBase64,
  });

  final int id;
  final String fileName;
  final String contentType;
  final String pdfBase64;

  /// Decoded PDF bytes ready to be saved or shown in a PDF viewer.
  Uint8List get bytes => base64Decode(pdfBase64);

  factory AttendancePdf.fromJson(Map<String, Object?> j) => AttendancePdf(
        id: _int(j['id']) ?? 0,
        fileName: (j['fileName'] ?? '').toString(),
        contentType: (j['contentType'] ?? 'application/pdf').toString(),
        pdfBase64: (j['pdfBase64'] ?? '').toString(),
      );

  static int? _int(Object? v) =>
      v is int ? v : int.tryParse(v?.toString() ?? '');
}
