import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

/// Builds a detailed final session report PDF document.
class FinalReportGenerator {
  static final _green = PdfColor.fromHex('#2E7D32');
  static final _lightGreen = PdfColor.fromHex('#E8F5E9');
  static final _grey = PdfColor.fromHex('#546E7A');
  static final _darkGrey = PdfColor.fromHex('#263238');
  static final _blue = PdfColor.fromHex('#1565C0');
  static final _lightBlue = PdfColor.fromHex('#E3F2FD');
  static final _border = PdfColor.fromHex('#C8E6C9');

  static pw.Document build(Map<String, dynamic> session) {
    final doc = pw.Document();
    final now = DateTime.now();
    final reportId = 'REP-${session['id']}-${now.millisecondsSinceEpoch.toString().substring(7)}';
    final dateStr = DateFormat('dd MMMM yyyy HH:mm').format(now);

    final owner = (session['owner'] as Map<String, dynamic>?) ?? {};
    final agent = (session['agent'] as Map<String, dynamic>?) ?? {};
    final land  = (session['land']  as Map<String, dynamic>?) ?? {};
    final milestones = (session['milestones'] as List<dynamic>?) ?? [];

    double totalBudget = 0;
    double totalAgentSpend = 0;

    for (var m in milestones) {
      totalBudget += (m['payment_amount'] ?? 0).toDouble();
      totalAgentSpend += (m['agent_planned_cost'] ?? 0).toDouble();
    }

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(32),
        build: (context) => [
          _header(reportId, dateStr),
          pw.SizedBox(height: 20),

          _sectionTitle('1. Land & Project Summary'),
          _twoColTable([
            ['Land Name', land['name'] ?? 'N/A'],
            ['Location', land['address'] ?? 'N/A'],
            ['Crop Type', session['crop_type'] ?? 'N/A'],
            ['Session Status', session['status']?.toUpperCase() ?? 'N/A'],
          ]),
          pw.SizedBox(height: 16),

          _sectionTitle('2. Parties involved'),
          _partiesTable(owner, agent),
          pw.SizedBox(height: 16),

          _sectionTitle('3. Detailed Milestone Breakdown'),
          _milestoneBreakdown(milestones),
          pw.SizedBox(height: 20),

          _sectionTitle('4. Final Cost Comparison'),
          _costComparisonTable(totalBudget, totalAgentSpend),
          pw.SizedBox(height: 24),

          _satisfactionBox(totalBudget, totalAgentSpend),
          
          pw.Spacer(),
          _footer(reportId),
        ],
      ),
    );

    return doc;
  }

  static pw.Widget _header(String id, String date) {
    return pw.Row(
      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Text('KRISHIKARYA', style: pw.TextStyle(fontSize: 24, fontWeight: pw.FontWeight.bold, color: _green)),
            pw.Text('Farming Session Final Report', style: pw.TextStyle(fontSize: 12, color: _grey)),
          ],
        ),
        pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.end,
          children: [
            pw.Text('Report ID: $id', style: pw.TextStyle(fontSize: 10, color: _grey)),
            pw.Text('Generated: $date', style: pw.TextStyle(fontSize: 10, color: _grey)),
          ],
        ),
      ],
    );
  }

  static pw.Widget _sectionTitle(String title) {
    return pw.Container(
      width: double.infinity,
      padding: const pw.EdgeInsets.symmetric(vertical: 4, horizontal: 8),
      decoration: pw.BoxDecoration(color: _lightGreen, border: pw.Border(left: pw.BorderSide(color: _green, width: 4))),
      child: pw.Text(title, style: pw.TextStyle(fontSize: 13, fontWeight: pw.FontWeight.bold, color: _darkGrey)),
    );
  }

  static pw.Widget _twoColTable(List<List<String>> rows) {
    return pw.Table(
      border: pw.TableBorder.all(color: _border),
      columnWidths: {0: const pw.FixedColumnWidth(120), 1: const pw.FlexColumnWidth(1)},
      children: rows.map((row) => pw.TableRow(children: [
        _cell(row[0], bold: true, bg: _lightGreen),
        _cell(row[1]),
      ])).toList(),
    );
  }

  static pw.Widget _partiesTable(Map owner, Map agent) {
    return pw.Table(
      border: pw.TableBorder.all(color: _border),
      children: [
        pw.TableRow(children: [
          _cell('LANDOWNER', bold: true, bg: _lightGreen),
          _cell('AGRICULTURAL AGENT', bold: true, bg: _lightGreen),
        ]),
        pw.TableRow(children: [
          _cell('Name: ${owner['name'] ?? 'N/A'}'),
          _cell('Name: ${agent['name'] ?? 'N/A'}'),
        ]),
        pw.TableRow(children: [
          _cell('Phone: ${owner['phone'] ?? 'N/A'}'),
          _cell('Phone: ${agent['phone'] ?? 'N/A'}'),
        ]),
      ],
    );
  }

  static pw.Widget _milestoneBreakdown(List<dynamic> milestones) {
    return pw.Column(
      children: milestones.map((m) {
        return pw.Container(
          margin: const pw.EdgeInsets.only(bottom: 12),
          padding: const pw.EdgeInsets.all(8),
          decoration: pw.BoxDecoration(border: pw.Border.all(color: _border), borderRadius: const pw.BorderRadius.all(pw.Radius.circular(4))),
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Text('${m['sequence_order']}. ${m['title']}', style: pw.TextStyle(fontWeight: pw.FontWeight.bold, color: _green)),
                  pw.Text('Status: ${m['status']?.toUpperCase()}', style: pw.TextStyle(fontSize: 9, color: _grey)),
                ],
              ),
              pw.SizedBox(height: 6),
              pw.Text('Owner Requirement:', style: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold, color: _grey)),
              pw.Text(m['description'] ?? 'N/A', style: pw.TextStyle(fontSize: 9, color: _darkGrey)),
              pw.SizedBox(height: 6),
              pw.Container(
                padding: const pw.EdgeInsets.all(6),
                decoration: pw.BoxDecoration(color: _lightBlue, borderRadius: const pw.BorderRadius.all(pw.Radius.circular(2))),
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text('Agent Actions:', style: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold, color: _blue)),
                    pw.Text(m['agent_planned_description'] ?? 'No actions logged', style: pw.TextStyle(fontSize: 9, color: _darkGrey)),
                  ],
                ),
              ),
              pw.SizedBox(height: 6),
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Text('Owner Budget: ₹${m['payment_amount'] ?? 0}', style: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold)),
                  pw.Text('Agent Spend: ₹${m['agent_planned_cost'] ?? 0}', style: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold, color: _blue)),
                ],
              ),
            ],
          ),
        );
      }).toList(),
    );
  }

  static pw.Widget _costComparisonTable(double budget, double spend) {
    return pw.Table(
      border: pw.TableBorder.all(color: _darkGrey, width: 1),
      children: [
        pw.TableRow(
          decoration: pw.BoxDecoration(color: _darkGrey),
          children: [
            _cell('Financial Summary', bold: true, color: PdfColors.white),
            _cell('Amount (₹)', bold: true, color: PdfColors.white, align: pw.TextAlign.right),
          ],
        ),
        pw.TableRow(children: [
          _cell('Total Owner Budget Allocated'),
          _cell('₹${budget.toStringAsFixed(2)}', align: pw.TextAlign.right),
        ]),
        pw.TableRow(children: [
          _cell('Total Agent Expenditure'),
          _cell('₹${spend.toStringAsFixed(2)}', align: pw.TextAlign.right),
        ]),
        pw.TableRow(
          decoration: pw.BoxDecoration(color: _lightGreen),
          children: [
            _cell('Net Balance / Saving', bold: true),
            _cell('₹${(budget - spend).toStringAsFixed(2)}', bold: true, align: pw.TextAlign.right),
          ],
        ),
      ],
    );
  }

  static pw.Widget _satisfactionBox(double budget, double spend) {
    String message = '';
    if (spend <= budget) {
      message = 'Transaction successfully concluded within budget. High satisfaction expected.';
    } else {
      message = 'Agent expenditure exceeded initial owner budget. Additional settlement may be required based on mutual agreement.';
    }

    return pw.Container(
      padding: const pw.EdgeInsets.all(12),
      decoration: pw.BoxDecoration(color: _lightGreen, borderRadius: const pw.BorderRadius.all(pw.Radius.circular(6))),
      child: pw.Column(
        children: [
          pw.Text('Closing Declaration', style: pw.TextStyle(fontWeight: pw.FontWeight.bold, color: _green)),
          pw.SizedBox(height: 4),
          pw.Text(message, style: pw.TextStyle(fontSize: 10, color: _darkGrey), textAlign: pw.TextAlign.center),
          pw.SizedBox(height: 8),
          pw.Text('Report verified and digitally signed by KrishiKarya Platform.', style: pw.TextStyle(fontSize: 8, color: _grey)),
        ],
      ),
    );
  }

  static pw.Widget _footer(String id) {
    return pw.Center(
      child: pw.Text('Report ID: $id | Powered by KrishiKarya AI Platform', style: pw.TextStyle(fontSize: 8, color: PdfColors.grey500)),
    );
  }

  static pw.Widget _cell(String text, {bool bold = false, PdfColor? bg, PdfColor? color, pw.TextAlign align = pw.TextAlign.left}) {
    return pw.Container(
      color: bg,
      padding: const pw.EdgeInsets.all(6),
      child: pw.Text(
        text,
        textAlign: align,
        style: pw.TextStyle(
          fontSize: 10,
          fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
          color: color ?? _darkGrey,
        ),
      ),
    );
  }
}
