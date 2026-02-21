import 'package:flutter/material.dart';
import 'package:printing/printing.dart';
import '../../utils/final_report_generator.dart';

/// Shows the detailed final session report (Farming History & Spend Summary).
class FinalReportScreen extends StatefulWidget {
  final Map<String, dynamic> session;

  const FinalReportScreen({super.key, required this.session});

  @override
  State<FinalReportScreen> createState() => _FinalReportScreenState();
}

class _FinalReportScreenState extends State<FinalReportScreen> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Detailed Session Report'),
        backgroundColor: const Color(0xFF2E7D32),
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            tooltip: 'Share Report',
            icon: const Icon(Icons.share),
            onPressed: () async {
              final doc = FinalReportGenerator.build(widget.session);
              final bytes = await doc.save();
              await Printing.sharePdf(
                bytes: bytes,
                filename: 'krishikarya_report_${widget.session['id']}.pdf',
              );
            },
          ),
        ],
      ),
      body: PdfPreview(
        build: (format) => FinalReportGenerator.build(widget.session).save(),
        allowPrinting: true,
        allowSharing: true,
        canChangePageFormat: false,
        canChangeOrientation: false,
        canDebug: false,
        pdfFileName: 'krishikarya_report_${widget.session['id']}.pdf',
        loadingWidget: const Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              CircularProgressIndicator(color: Color(0xFF4CAF50)),
              SizedBox(height: 12),
              Text('Generating detailed report...', style: TextStyle(color: Colors.grey)),
            ],
          ),
        ),
      ),
    );
  }
}
