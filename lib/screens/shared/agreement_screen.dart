import 'package:flutter/material.dart';
import 'package:printing/printing.dart';
import '../../utils/agreement_generator.dart';

/// Shows the generated PDF agreement with in-app preview and share/download button.
class AgreementScreen extends StatefulWidget {
  final Map<String, dynamic> session;

  const AgreementScreen({super.key, required this.session});

  @override
  State<AgreementScreen> createState() => _AgreementScreenState();
}

class _AgreementScreenState extends State<AgreementScreen> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Service Agreement'),
        backgroundColor: const Color(0xFF2E7D32),
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            tooltip: 'Download / Share PDF',
            icon: const Icon(Icons.download_rounded),
            onPressed: () async {
              final doc = AgreementGenerator.build(widget.session);
              final bytes = await doc.save();
              await Printing.sharePdf(
                bytes: bytes,
                filename: 'krishikarya_agreement_${widget.session['id']}.pdf',
              );
            },
          ),
        ],
      ),
      body: PdfPreview(
        build: (format) => AgreementGenerator.build(widget.session).save(),
        allowPrinting: true,
        allowSharing: true,
        canChangePageFormat: false,
        canChangeOrientation: false,
        canDebug: false,
        pdfFileName: 'krishikarya_agreement_${widget.session['id']}.pdf',
        actions: const [],
        previewPageMargin: const EdgeInsets.all(8),
        loadingWidget: const Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              CircularProgressIndicator(color: Color(0xFF4CAF50)),
              SizedBox(height: 12),
              Text('Generating agreement...', style: TextStyle(color: Colors.grey)),
            ],
          ),
        ),
      ),
    );
  }
}
