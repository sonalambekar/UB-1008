import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

/// Builds a complete agricultural service agreement PDF document.
class AgreementGenerator {
  static final _green = PdfColor.fromHex('#2E7D32');
  static final _lightGreen = PdfColor.fromHex('#E8F5E9');
  static final _grey = PdfColor.fromHex('#546E7A');
  static final _darkGrey = PdfColor.fromHex('#263238');
  static final _amber = PdfColor.fromHex('#F9A825');
  static final _border = PdfColor.fromHex('#C8E6C9');

  static pw.Document build(Map<String, dynamic> session) {
    final doc = pw.Document();
    final now = DateTime.now();
    final agreementId = 'KK-${session['id']}-${now.year}${now.month.toString().padLeft(2,'0')}';
    final dateStr = DateFormat('dd MMMM yyyy').format(now);

    final owner = (session['owner'] as Map<String, dynamic>?) ?? {};
    final agent = (session['agent'] as Map<String, dynamic>?) ?? {};
    final land  = (session['land']  as Map<String, dynamic>?) ?? {};
    final milestones = (session['milestones'] as List<dynamic>?) ?? [];
    final inputs = (session['inputs_provided'] as Map<String, dynamic>?) ?? {};

    final cropType      = session['crop_type'] ?? 'N/A';
    final durationDays  = session['duration_days'] ?? 0;
    final budgetMin     = session['budget_min'];
    final budgetMax     = session['budget_max'];
    final budget        = session['budget'] ?? 0;
    final paymentType   = session['payment_type'] ?? 'fixed';
    final startDate     = session['preferred_start_date'] ?? session['started_at'] ?? 'To be confirmed';
    final deadline      = session['harvest_deadline'] ?? 'To be confirmed';
    final specialInstr  = session['special_instructions'];
    final expectedYield = session['expected_yield'] ?? 0;
    final expectedProfit= session['expected_profit'] ?? 0;

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.symmetric(horizontal: 48, vertical: 40),
        build: (context) => [

          // ── Header ────────────────────────────────────────────
          _header(agreementId, dateStr),
          pw.SizedBox(height: 20),

          // ── 1. Parties Information ─────────────────────────────
          _sectionTitle('1. Parties Information'),
          _partiesTable(owner, agent),
          pw.SizedBox(height: 14),

          // ── 2. Land Details ────────────────────────────────────
          _sectionTitle('2. Land Details'),
          _twoColTable([
            ['Land Name',  land['name']  ?? 'N/A'],
            ['Land Size',  '${land['size'] ?? 0} hectares'],
            ['Soil Type',  land['soil_type'] ?? 'N/A'],
            ['Location',   land['address'] ?? 'N/A'],
          ]),
          pw.SizedBox(height: 14),

          // ── 3. Scope of Work ───────────────────────────────────
          _sectionTitle('3. Scope of Work'),
          _paragraph(
            'The Agent agrees to provide full agricultural management services for the above-mentioned land for the cultivation of ${cropType}. '
            'This includes land preparation, sowing, irrigation management, growth monitoring, pest control (if applicable), '
            'and timely harvesting. The Agent shall maintain communication with the Landowner throughout the engagement '
            'and provide progress updates at each milestone.',
          ),
          pw.SizedBox(height: 14),

          // ── 4. Crop Details ────────────────────────────────────
          _sectionTitle('4. Crop Details'),
          _twoColTable([
            ['Crop Type',        cropType],
            ['Expected Yield',   '$expectedYield tons'],
            ['Expected Profit',  '₹$expectedProfit'],
          ]),
          pw.SizedBox(height: 14),

          // ── 5. Duration ────────────────────────────────────────
          _sectionTitle('5. Duration'),
          _twoColTable([
            ['Total Duration',     '$durationDays days'],
            ['Preferred Start',    startDate.toString()],
            ['Harvest Deadline',   deadline.toString()],
          ]),
          pw.SizedBox(height: 14),

          // ── 6. Cost Breakdown ──────────────────────────────────
          _sectionTitle('6. Cost Breakdown'),
          _twoColTable([
            ['Budget Range',        budgetMin != null ? '₹$budgetMin – ₹$budgetMax' : '₹$budget'],
            ['Seeds Provided by Owner',      inputs['seeds'] == true ? 'Yes' : 'No (Agent arranges)'],
            ['Fertilizer Provided by Owner', inputs['fertilizer'] == true ? 'Yes' : 'No (Agent arranges)'],
            ['Pesticides Provided by Owner', inputs['pesticides'] == true ? 'Yes' : 'No (Agent arranges)'],
          ]),
          pw.SizedBox(height: 14),

          // ── 7. Payment Structure ───────────────────────────────
          _sectionTitle('7. Payment Structure'),
          _paragraph(
            paymentType == 'milestone'
                ? 'Payment shall be released on a milestone-by-milestone basis. Each milestone payment will be released '
                  'only after the Landowner approves the submitted proof of completion. Withheld milestone payments '
                  'shall not bear any interest.'
                : 'This agreement follows a fixed labour contract model. The total agreed budget of '
                  '${budgetMin != null ? "₹$budgetMin – ₹$budgetMax" : "₹$budget"} is payable as mutually agreed '
                  'between the parties. Any deviation in actual costs must be approved in writing prior to incurring.',
          ),
          pw.SizedBox(height: 14),

          // ── 8. Milestone Schedule ──────────────────────────────
          _sectionTitle('8. Milestone Schedule'),
          _milestoneTable(milestones),
          pw.SizedBox(height: 14),

          // ── 9. Risk & Liability ────────────────────────────────
          _sectionTitle('9. Risk & Liability'),
          _warningBox(
            'Agricultural activities are subject to inherent risks including but not limited to weather variability, '
            'pest infestations, soil conditions, and market price fluctuations. Neither the Landowner nor the Agent '
            'shall be held liable for losses caused by events beyond reasonable human control. '
            'Natural disasters, floods, drought, or government regulations that affect crop yield or profitability '
            'are expressly excluded from liability under this agreement.',
          ),
          pw.SizedBox(height: 14),

          // ── 10. Breach & Consequences ──────────────────────────
          _sectionTitle('10. Breach & Consequences'),
          _paragraph(
            'In the event of a breach of this agreement by either party:\n'
            '(a) The non-breaching party shall provide written notice via the KrishiKarya platform within 7 days of discovering the breach.\n'
            '(b) The breaching party shall have 7 days to remedy the breach.\n'
            '(c) If unresolved, the non-breaching party may initiate the Dispute Resolution process below.\n'
            '(d) Willful abandonment of work by the Agent without notice forfeits pending milestone payments.',
          ),
          pw.SizedBox(height: 14),

          // ── 11. Dispute Resolution ─────────────────────────────
          _sectionTitle('11. Dispute Resolution'),
          _paragraph(
            'The parties agree to resolve any disputes arising from this agreement in the following order:\n'
            '(a) Direct negotiation in good faith for a period of 14 days.\n'
            '(b) Mediation through the KrishiKarya platform\'s designated support channel.\n'
            '(c) If mediation fails, the matter shall be referred to arbitration under applicable local law.\n'
            'All parties waive the right to class action proceedings.',
          ),
          pw.SizedBox(height: 14),

          // ── 12. Termination Conditions ─────────────────────────
          _sectionTitle('12. Termination Conditions'),
          _paragraph(
            'Either party may terminate this agreement under the following conditions:\n'
            '(a) Mutual written consent via the platform.\n'
            '(b) Material breach not remedied within the stipulated notice period (Clause 10).\n'
            '(c) Force majeure events that make performance impossible for more than 30 consecutive days.\n\n'
            'Upon termination, the Agent shall be compensated for all approved completed milestones. '
            'Unapproved or incomplete milestones shall not be compensated unless mutually agreed.',
          ),
          pw.SizedBox(height: 14),

          // ── Special Instructions (if any) ─────────────────────
          if (specialInstr != null && specialInstr.toString().isNotEmpty) ...[
            _sectionTitle('Special Instructions'),
            _infoBox(specialInstr.toString()),
            pw.SizedBox(height: 14),
          ],

          // ── 13. Declaration & Digital Consent ─────────────────
          _sectionTitle('13. Declaration & Digital Consent'),
          _declarationSection(owner, agent, dateStr, agreementId),
        ],
      ),
    );

    return doc;
  }

  // ── UI Builders ──────────────────────────────────────────────────────────

  static pw.Widget _header(String agreementId, String date) {
    return pw.Container(
      padding: const pw.EdgeInsets.all(16),
      decoration: pw.BoxDecoration(
        color: _lightGreen,
        border: pw.Border.all(color: _border, width: 1.5),
        borderRadius: const pw.BorderRadius.all(pw.Radius.circular(6)),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.center,
        children: [
          pw.Text(
            'KRISHIKARYA',
            style: pw.TextStyle(
              fontSize: 22,
              fontWeight: pw.FontWeight.bold,
              color: _green,
              letterSpacing: 3,
            ),
          ),
          pw.SizedBox(height: 4),
          pw.Text(
            'Agricultural Service Agreement',
            style: pw.TextStyle(fontSize: 13, color: _grey),
          ),
          pw.SizedBox(height: 8),
          pw.Divider(color: _border),
          pw.SizedBox(height: 6),
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Text('Agreement ID: $agreementId',
                  style: pw.TextStyle(fontSize: 10, color: _grey)),
              pw.Text('Date: $date',
                  style: pw.TextStyle(fontSize: 10, color: _grey)),
            ],
          ),
        ],
      ),
    );
  }

  static pw.Widget _sectionTitle(String title) {
    return pw.Padding(
      padding: const pw.EdgeInsets.only(bottom: 6),
      child: pw.Row(
        children: [
          pw.Container(width: 4, height: 16, color: _green),
          pw.SizedBox(width: 8),
          pw.Text(
            title,
            style: pw.TextStyle(
              fontSize: 13,
              fontWeight: pw.FontWeight.bold,
              color: _darkGrey,
            ),
          ),
        ],
      ),
    );
  }

  static pw.Widget _paragraph(String text) {
    return pw.Text(
      text,
      style: pw.TextStyle(fontSize: 10, color: _grey, lineSpacing: 4),
    );
  }

  static pw.Widget _warningBox(String text) {
    return pw.Container(
      padding: const pw.EdgeInsets.all(10),
      decoration: pw.BoxDecoration(
        color: PdfColor.fromHex('#FFF8E1'),
        border: pw.Border.all(color: _amber, width: 1),
        borderRadius: const pw.BorderRadius.all(pw.Radius.circular(4)),
      ),
      child: pw.Text(text, style: pw.TextStyle(fontSize: 10, color: _grey, lineSpacing: 4)),
    );
  }

  static pw.Widget _infoBox(String text) {
    return pw.Container(
      padding: const pw.EdgeInsets.all(10),
      decoration: pw.BoxDecoration(
        color: PdfColor.fromHex('#E3F2FD'),
        border: pw.Border.all(color: PdfColor.fromHex('#90CAF9'), width: 1),
        borderRadius: const pw.BorderRadius.all(pw.Radius.circular(4)),
      ),
      child: pw.Text(text, style: pw.TextStyle(fontSize: 10, color: _grey, lineSpacing: 4)),
    );
  }

  static pw.Widget _partiesTable(Map owner, Map agent) {
    return pw.Table(
      border: pw.TableBorder.all(color: _border),
      columnWidths: {
        0: const pw.FlexColumnWidth(1),
        1: const pw.FlexColumnWidth(1),
      },
      children: [
        pw.TableRow(
          decoration: pw.BoxDecoration(color: _lightGreen),
          children: [
            _cell('LANDOWNER', bold: true),
            _cell('AGRICULTURAL AGENT', bold: true),
          ],
        ),
        pw.TableRow(children: [
          _cell('Name: ${owner['name'] ?? 'N/A'}'),
          _cell('Name: ${agent['name'] ?? 'Not yet assigned'}'),
        ]),
        pw.TableRow(children: [
          _cell('Phone: ${owner['phone'] ?? 'N/A'}'),
          _cell('Phone: ${agent['phone'] ?? 'N/A'}'),
        ]),
        pw.TableRow(children: [
          _cell('Email: ${owner['email'] ?? 'N/A'}'),
          _cell('Rating: ${agent['rating']?.toStringAsFixed(1) ?? 'N/A'} / 5.0'),
        ]),
        pw.TableRow(children: [
          _cell('Role: Landowner (Service Recipient)'),
          _cell('Role: Agricultural Agent (Service Provider)'),
        ]),
      ],
    );
  }

  static pw.Widget _twoColTable(List<List<String>> rows) {
    return pw.Table(
      border: pw.TableBorder.all(color: _border),
      columnWidths: {
        0: const pw.FixedColumnWidth(150),
        1: const pw.FlexColumnWidth(1),
      },
      children: rows.map((row) => pw.TableRow(children: [
        _cell(row[0], bold: true, bg: _lightGreen),
        _cell(row[1]),
      ])).toList(),
    );
  }

  static pw.Widget _milestoneTable(List<dynamic> milestones) {
    if (milestones.isEmpty) {
      return _paragraph('No milestones defined for this session.');
    }
    return pw.Table(
      border: pw.TableBorder.all(color: _border),
      columnWidths: {
        0: const pw.FixedColumnWidth(24),
        1: const pw.FlexColumnWidth(2),
        2: const pw.FlexColumnWidth(3),
        3: const pw.FixedColumnWidth(72),
      },
      children: [
        pw.TableRow(
          decoration: pw.BoxDecoration(color: _lightGreen),
          children: [
            _cell('#', bold: true),
            _cell('Milestone', bold: true),
            _cell('Description', bold: true),
            _cell('Payment (₹)', bold: true),
          ],
        ),
        ...milestones.map((m) => pw.TableRow(children: [
          _cell(m['sequence_order']?.toString() ?? ''),
          _cell(m['title'] ?? ''),
          _cell(m['description'] ?? ''),
          _cell('₹${m['payment_amount'] ?? 0}'),
        ])),
      ],
    );
  }

  static pw.Widget _declarationSection(Map owner, Map agent, String date, String agreementId) {
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        _paragraph(
          'By accepting this session on the KrishiKarya platform, both parties acknowledge and agree that:\n\n'
          '☑  They have read and understood all terms of this agreement.\n'
          '☑  They accept that agricultural yield and market prices are variable.\n'
          '☑  They acknowledge that natural disasters are outside the Agent\'s control.\n'
          '☑  This digital acceptance is legally equivalent to a handwritten signature for the purposes of this platform.\n\n'
          'Agreement ID: $agreementId\n'
          'Generated on: $date\n'
          'Platform: KrishiKarya Agricultural Services',
        ),
        pw.SizedBox(height: 24),
        pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          children: [
            pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Container(width: 180, height: 1, color: _darkGrey),
                pw.SizedBox(height: 4),
                pw.Text('Landowner: ${owner['name'] ?? 'N/A'}',
                    style: pw.TextStyle(fontSize: 10, color: _darkGrey)),
                pw.Text('Digitally Accepted via KrishiKarya',
                    style: pw.TextStyle(fontSize: 9, color: _grey)),
              ],
            ),
            pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Container(width: 180, height: 1, color: _darkGrey),
                pw.SizedBox(height: 4),
                pw.Text('Agent: ${agent['name'] ?? 'N/A'}',
                    style: pw.TextStyle(fontSize: 10, color: _darkGrey)),
                pw.Text('Digitally Accepted via KrishiKarya',
                    style: pw.TextStyle(fontSize: 9, color: _grey)),
              ],
            ),
          ],
        ),
        pw.SizedBox(height: 20),
        pw.Center(
          child: pw.Text(
            'This document is auto-generated by KrishiKarya Platform. '
            'For any queries, contact support via the app.',
            style: pw.TextStyle(fontSize: 8, color: _grey),
            textAlign: pw.TextAlign.center,
          ),
        ),
      ],
    );
  }

  static pw.Widget _cell(String text, {bool bold = false, PdfColor? bg}) {
    return pw.Container(
      color: bg,
      padding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 5),
      child: pw.Text(
        text,
        style: pw.TextStyle(
          fontSize: 10,
          fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
          color: bold ? _darkGrey : _grey,
        ),
      ),
    );
  }
}
