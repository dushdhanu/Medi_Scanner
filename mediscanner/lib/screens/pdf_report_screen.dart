import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:printing/printing.dart';
import '../models/medicine_analysis_result.dart';
import '../services/pdf_export_service.dart';
import '../theme/app_theme.dart';

/// Full-screen in-app Clinical PDF Viewer & Exporter
/// Renders crisp PDF pages directly inside Flutter (bypasses buggy Android Print Spooler)
/// with 1-tap Sinhala / English language toggle, download, and share actions.
class PdfReportScreen extends StatefulWidget {
  final MedicineAnalysisResult result;
  final bool initialIsSinhala;

  const PdfReportScreen({
    super.key,
    required this.result,
    this.initialIsSinhala = true,
  });

  @override
  State<PdfReportScreen> createState() => _PdfReportScreenState();
}

class _PdfReportScreenState extends State<PdfReportScreen> {
  late bool _isSinhala;
  bool _isSharing = false;

  @override
  void initState() {
    super.initState();
    _isSinhala = widget.initialIsSinhala;
  }

  Future<void> _shareDirectly() async {
    setState(() => _isSharing = true);
    try {
      await PdfExportService.saveAndSharePdfReport(
        result: widget.result,
        isSinhala: _isSinhala,
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to share PDF: $e'),
            backgroundColor: Colors.red.shade800,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isSharing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final primaryColor = AppTheme.getPrimary(isDark);
    final bg = AppTheme.getBackground(isDark);

    final cleanName = widget.result.english.brandName
        .replaceAll(RegExp(r'[^\w\s-]'), '')
        .trim()
        .replaceAll(' ', '_');
    final filename =
        'MedScan_${cleanName.isEmpty ? "Report" : cleanName}_${_isSinhala ? "SI" : "EN"}.pdf';

    return Scaffold(
      backgroundColor: bg,
      appBar: AppBar(
        titleSpacing: 0,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Clinical PDF Report',
              style: GoogleFonts.plusJakartaSans(
                fontWeight: FontWeight.bold,
                fontSize: 16,
              ),
            ),
            Text(
              _isSinhala ? 'සායනික ඖෂධ වාර්තාව' : 'AI Pharmaceutical Summary',
              style: GoogleFonts.notoSansSinhala(
                fontSize: 11,
                color: primaryColor,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
        actions: [
          // Language Switcher Pill
          Container(
            margin: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
            padding: const EdgeInsets.all(2),
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF131F22) : const Color(0xFFE2E8F0),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                InkWell(
                  onTap: () => setState(() => _isSinhala = true),
                  borderRadius: BorderRadius.circular(16),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: _isSinhala ? primaryColor : Colors.transparent,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Text(
                      'සිංහල',
                      style: GoogleFonts.notoSansSinhala(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: _isSinhala
                            ? (isDark ? const Color(0xFF003737) : Colors.white)
                            : (isDark ? Colors.white70 : Colors.black87),
                      ),
                    ),
                  ),
                ),
                InkWell(
                  onTap: () => setState(() => _isSinhala = false),
                  borderRadius: BorderRadius.circular(16),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: !_isSinhala ? primaryColor : Colors.transparent,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Text(
                      'English',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: !_isSinhala
                            ? (isDark ? const Color(0xFF003737) : Colors.white)
                            : (isDark ? Colors.white70 : Colors.black87),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),

          // 1-Tap Save & Share Button
          IconButton(
            tooltip: 'Save to Files / Share PDF',
            icon: _isSharing
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.share_rounded, size: 21),
            onPressed: _isSharing ? null : _shareDirectly,
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: PdfPreview(
        build: (format) => PdfExportService.generateMedicineReportBytes(
          result: widget.result,
          isSinhala: _isSinhala,
        ),
        canChangePageFormat: false,
        canChangeOrientation: false,
        canDebug: false,
        allowPrinting: true,
        allowSharing: true,
        maxPageWidth: 700,
        pdfFileName: filename,
        loadingWidget: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: 36,
                height: 36,
                child: CircularProgressIndicator(
                  strokeWidth: 3,
                  valueColor: AlwaysStoppedAnimation<Color>(primaryColor),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                _isSinhala
                    ? 'පැහැදිලි PDF වාර්තාව සකසමින් පවතී...'
                    : 'Rendering crystal-clear clinical report...',
                style: GoogleFonts.notoSansSinhala(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.getTextSecondary(isDark),
                ),
              ),
            ],
          ),
        ),
        onError: (context, error) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.error_outline_rounded, color: Colors.redAccent, size: 48),
                  const SizedBox(height: 12),
                  Text(
                    'Preview Notice',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Direct preview is preparing. You can still save or share the full PDF file directly.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: AppTheme.getTextSecondary(isDark), fontSize: 13),
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton.icon(
                    onPressed: _shareDirectly,
                    icon: const Icon(Icons.download_rounded),
                    label: const Text('Save & Share PDF'),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

