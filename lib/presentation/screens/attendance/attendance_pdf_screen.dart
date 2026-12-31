import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:printing/printing.dart';

import '../../../core/theme/app_theme.dart';
import '../../providers/app_providers.dart';

/// Full-screen PDF viewer for one attendance record.
///
/// Watches [attendancePdfProvider] for the record id and renders the decoded
/// PDF bytes with [PdfPreview] (works on Android and Windows). Shows loading
/// and error/retry states, with the standard back arrow in the AppBar.
class AttendancePdfScreen extends ConsumerWidget {
  const AttendancePdfScreen({super.key, required this.recordId});

  final int recordId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pdfAsync = ref.watch(attendancePdfProvider(recordId));
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: const Text('تفاصيل الحضور'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'تحديث',
            onPressed: () => ref.invalidate(attendancePdfProvider(recordId)),
          ),
        ],
      ),
      body: pdfAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => _PdfErrorView(
          message: describeFailure(error),
          onRetry: () => ref.invalidate(attendancePdfProvider(recordId)),
        ),
        data: (pdf) => PdfPreview(
          build: (_) async => pdf.bytes,
          useActions: false,
          allowPrinting: false,
          allowSharing: false,
          canChangePageFormat: false,
          canChangeOrientation: false,
          canDebug: false,
          pdfFileName: pdf.fileName,
          padding: const EdgeInsets.all(12),
          scrollViewDecoration: BoxDecoration(
            color: isDark ? const Color(0xFF0B1220) : GctColors.pageBg,
          ),
          loadingWidget: const Center(child: CircularProgressIndicator()),
          onError: (context, error) => _PdfErrorView(
            message: describeFailure(error),
            onRetry: () => ref.invalidate(attendancePdfProvider(recordId)),
          ),
        ),
      ),
    );
  }
}

class _PdfErrorView extends StatelessWidget {
  const _PdfErrorView({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline, color: GctColors.red, size: 40),
            const SizedBox(height: 10),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(color: GctColors.red),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh),
              label: const Text('إعادة المحاولة'),
            ),
          ],
        ),
      ),
    );
  }
}
