import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:file_picker/file_picker.dart';
import 'package:intl/intl.dart';
import '../../services/api_service.dart';
import 'pending_approval_screen.dart';

class OwnerVerificationDialog extends StatefulWidget {
  final int userId;
  final String userName;

  const OwnerVerificationDialog({
    super.key,
    required this.userId,
    required this.userName,
  });

  @override
  State<OwnerVerificationDialog> createState() => _OwnerVerificationDialogState();
}

class _OwnerVerificationDialogState extends State<OwnerVerificationDialog> {
  int _currentStep = 0;
  bool _isSubmitting = false;

  // Step 1 – Aadhaar
  final _aadhaarController = TextEditingController();
  final _step1Key = GlobalKey<FormState>();

  // Step 2 – Personal Details
  final _step2Key = GlobalKey<FormState>();
  final _addressController  = TextEditingController();
  final _cityController     = TextEditingController();
  final _stateController    = TextEditingController();
  final _pincodeController  = TextEditingController();
  final _ageController      = TextEditingController();
  DateTime? _selectedDob;

  // Step 3 – Proof Upload
  String? _proofFilePath;
  String? _proofFileName;

  @override
  void dispose() {
    _aadhaarController.dispose();
    _addressController.dispose();
    _cityController.dispose();
    _stateController.dispose();
    _pincodeController.dispose();
    _ageController.dispose();
    super.dispose();
  }

  // ── Helpers ──────────────────────────────────────────────────────────────

  void _pickDob() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime(now.year - 25),
      firstDate: DateTime(1900),
      lastDate: DateTime(now.year - 18),
      helpText: 'Select Date of Birth',
    );
    if (picked != null) {
      setState(() {
        _selectedDob = picked;
        final age = now.year - picked.year -
            ((now.month < picked.month ||
                (now.month == picked.month && now.day < picked.day))
                ? 1
                : 0);
        _ageController.text = age.toString();
      });
    }
  }

  Future<void> _pickFile() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['pdf', 'jpg', 'jpeg', 'png'],
    );
    if (result != null && result.files.single.path != null) {
      setState(() {
        _proofFilePath = result.files.single.path;
        _proofFileName = result.files.single.name;
      });
    }
  }

  // ── Step Validation ───────────────────────────────────────────────────────

  bool _validateStep1() => _step1Key.currentState?.validate() ?? false;
  bool _validateStep2() {
    if (_selectedDob == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select your Date of Birth'), backgroundColor: Colors.red),
      );
      return false;
    }
    return _step2Key.currentState?.validate() ?? false;
  }

  // ── Submit ────────────────────────────────────────────────────────────────

  Future<void> _submit() async {
    print('✅ [VERIFY] _submit() called');
    print('✅ [VERIFY] userId: ${widget.userId}');
    print('✅ [VERIFY] userName: ${widget.userName}');

    setState(() => _isSubmitting = true);
    try {
      final formData = {
        'user_id'       : widget.userId.toString(),
        'aadhaar_number': _aadhaarController.text.trim(),
        'dob'           : DateFormat('yyyy-MM-dd').format(_selectedDob!),
        'age'           : _ageController.text.trim(),
        'address'       : _addressController.text.trim(),
        'city'          : _cityController.text.trim(),
        'state'         : _stateController.text.trim(),
        'pincode'       : _pincodeController.text.trim(),
      };

      print('✅ [VERIFY] formData: $formData');
      print('✅ [VERIFY] proofFilePath: $_proofFilePath');

      if (_proofFilePath != null) {
        final file = File(_proofFilePath!);
        final exists = file.existsSync();
        final size = exists ? file.lengthSync() : -1;
        print('✅ [VERIFY] proof file exists: $exists, size: ${size}B');
      } else {
        print('✅ [VERIFY] No proof file selected (optional)');
      }

      print('✅ [VERIFY] Calling ApiService.submitOwnerVerification...');
      final response = await ApiService.submitOwnerVerification(
        formData,
        filePath: _proofFilePath,
      );

      print('✅ [VERIFY] Response received: $response');
      print('✅ [VERIFY] success: ${response['success']}');
      print('✅ [VERIFY] message: ${response['message']}');
      print('✅ [VERIFY] data: ${response['data']}');

      if (!mounted) return;

      if (response['success'] == true) {
        print('✅ [VERIFY] ✓ Submission success — navigating to PendingApprovalScreen');
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(
            builder: (_) => PendingApprovalScreen(userName: widget.userName),
          ),
          (route) => false,
        );
      } else {
        print('✅ [VERIFY] ✗ Server returned success=false: ${response['message']}');
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(response['message'] ?? 'Submission failed'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } catch (e, stackTrace) {
      print('✅ [VERIFY] ❌ Exception: $e');
      print('✅ [VERIFY] Exception type: ${e.runtimeType}');
      print('✅ [VERIFY] StackTrace: $stackTrace');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
      print('✅ [VERIFY] Done — _isSubmitting reset to false');
    }
  }

  // ── Step Widgets ──────────────────────────────────────────────────────────

  Widget _buildStep1() {
    return Form(
      key: _step1Key,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Enter your 12-digit Aadhaar number as issued by UIDAI.',
            style: TextStyle(color: Colors.grey, fontSize: 13),
          ),
          const SizedBox(height: 20),
          TextFormField(
            controller: _aadhaarController,
            keyboardType: TextInputType.number,
            maxLength: 12,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            decoration: const InputDecoration(
              labelText: 'Aadhaar Number *',
              prefixIcon: Icon(Icons.credit_card),
              border: OutlineInputBorder(),
              counterText: '',
              hintText: 'XXXX XXXX XXXX',
            ),
            validator: (v) {
              if (v == null || v.isEmpty) return 'Aadhaar number is required';
              if (v.length != 12) return 'Aadhaar must be exactly 12 digits';
              return null;
            },
          ),
        ],
      ),
    );
  }

  Widget _buildStep2() {
    return Form(
      key: _step2Key,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // DOB
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.calendar_today, color: Color(0xFF4CAF50)),
            title: Text(
              _selectedDob == null
                  ? 'Select Date of Birth *'
                  : 'DOB: ${DateFormat('dd MMM yyyy').format(_selectedDob!)}',
              style: TextStyle(
                color: _selectedDob == null ? Colors.grey[600] : Colors.black87,
              ),
            ),
            trailing: const Icon(Icons.chevron_right),
            shape: RoundedRectangleBorder(
              side: const BorderSide(color: Colors.grey),
              borderRadius: BorderRadius.circular(4),
            ),
            onTap: _pickDob,
          ),
          const SizedBox(height: 12),
          // Age (read-only, auto-filled)
          TextFormField(
            controller: _ageController,
            readOnly: true,
            decoration: const InputDecoration(
              labelText: 'Age (auto-calculated)',
              prefixIcon: Icon(Icons.person_outline),
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          // Address
          TextFormField(
            controller: _addressController,
            maxLines: 2,
            decoration: const InputDecoration(
              labelText: 'Address *',
              prefixIcon: Icon(Icons.home),
              border: OutlineInputBorder(),
            ),
            validator: (v) => (v == null || v.trim().isEmpty) ? 'Address is required' : null,
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: TextFormField(
                  controller: _cityController,
                  decoration: const InputDecoration(
                    labelText: 'City *',
                    border: OutlineInputBorder(),
                  ),
                  validator: (v) => (v == null || v.trim().isEmpty) ? 'Required' : null,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextFormField(
                  controller: _stateController,
                  decoration: const InputDecoration(
                    labelText: 'State *',
                    border: OutlineInputBorder(),
                  ),
                  validator: (v) => (v == null || v.trim().isEmpty) ? 'Required' : null,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _pincodeController,
            keyboardType: TextInputType.number,
            maxLength: 6,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            decoration: const InputDecoration(
              labelText: 'Pincode *',
              prefixIcon: Icon(Icons.location_on),
              border: OutlineInputBorder(),
              counterText: '',
            ),
            validator: (v) {
              if (v == null || v.isEmpty) return 'Pincode is required';
              if (v.length != 6) return 'Pincode must be 6 digits';
              return null;
            },
          ),
        ],
      ),
    );
  }

  Widget _buildStep3() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Upload a land ownership proof document (PDF, JPG, or PNG). Max 5 MB.',
          style: TextStyle(color: Colors.grey, fontSize: 13),
        ),
        const SizedBox(height: 24),
        GestureDetector(
          onTap: _pickFile,
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              border: Border.all(
                color: _proofFilePath != null ? const Color(0xFF4CAF50) : Colors.grey,
                width: 2,
                style: BorderStyle.solid,
              ),
              borderRadius: BorderRadius.circular(12),
              color: _proofFilePath != null
                  ? const Color(0xFF4CAF50).withOpacity(0.05)
                  : Colors.grey[50],
            ),
            child: Column(
              children: [
                Icon(
                  _proofFilePath != null ? Icons.check_circle : Icons.upload_file,
                  size: 48,
                  color: _proofFilePath != null ? const Color(0xFF4CAF50) : Colors.grey,
                ),
                const SizedBox(height: 12),
                Text(
                  _proofFilePath != null
                      ? _proofFileName ?? 'File selected'
                      : 'Tap to select a file',
                  style: TextStyle(
                    color: _proofFilePath != null ? const Color(0xFF4CAF50) : Colors.grey[600],
                    fontWeight: FontWeight.w500,
                  ),
                  textAlign: TextAlign.center,
                ),
                if (_proofFilePath == null) ...[
                  const SizedBox(height: 4),
                  Text(
                    'PDF • JPG • PNG  |  Max 5 MB',
                    style: TextStyle(fontSize: 12, color: Colors.grey[400]),
                  ),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        if (_proofFilePath != null)
          TextButton.icon(
            onPressed: () => setState(() { _proofFilePath = null; _proofFileName = null; }),
            icon: const Icon(Icons.close, size: 16),
            label: const Text('Remove file'),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
          ),
        const SizedBox(height: 8),
        const Text(
          'Note: Submitting without a proof file is allowed, but Admin may reject your request.',
          style: TextStyle(fontSize: 12, color: Colors.orange, fontStyle: FontStyle.italic),
        ),
      ],
    );
  }

  // ── Build ─────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final steps = [
      Step(
        title: const Text('Aadhaar'),
        subtitle: const Text('Identity verification'),
        isActive: _currentStep >= 0,
        state: _currentStep > 0 ? StepState.complete : StepState.indexed,
        content: _buildStep1(),
      ),
      Step(
        title: const Text('Personal Details'),
        subtitle: const Text('DOB, address & more'),
        isActive: _currentStep >= 1,
        state: _currentStep > 1 ? StepState.complete : StepState.indexed,
        content: _buildStep2(),
      ),
      Step(
        title: const Text('Proof Upload'),
        subtitle: const Text('Land ownership document'),
        isActive: _currentStep >= 2,
        state: StepState.indexed,
        content: _buildStep3(),
      ),
    ];

    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        backgroundColor: const Color(0xFF4CAF50),
        foregroundColor: Colors.white,
        title: const Text('Owner Verification'),
        automaticallyImplyLeading: false, // mandatory – can't go back
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(4),
          child: LinearProgressIndicator(
            value: (_currentStep + 1) / 3,
            backgroundColor: Colors.white24,
            valueColor: const AlwaysStoppedAnimation<Color>(Colors.white),
          ),
        ),
      ),
      body: Column(
        children: [
          // Header banner
          Container(
            width: double.infinity,
            color: const Color(0xFF4CAF50).withOpacity(0.08),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(
              children: [
                const Icon(Icons.info_outline, color: Color(0xFF4CAF50), size: 20),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Complete all 3 steps to submit your verification. Admin will review within 24-48 hours.',
                    style: TextStyle(fontSize: 12, color: Colors.green[800]),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: Stepper(
              currentStep: _currentStep,
              type: StepperType.vertical,
              physics: const ClampingScrollPhysics(),
              steps: steps,
              controlsBuilder: (context, details) {
                final isLast = _currentStep == 2;
                return Padding(
                  padding: const EdgeInsets.only(top: 16),
                  child: Row(
                    children: [
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF4CAF50),
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                        ),
                        onPressed: _isSubmitting
                            ? null
                            : () {
                                if (_currentStep == 0) {
                                  if (_validateStep1()) {
                                    setState(() => _currentStep = 1);
                                  }
                                } else if (_currentStep == 1) {
                                  if (_validateStep2()) {
                                    setState(() => _currentStep = 2);
                                  }
                                } else {
                                  _submit();
                                }
                              },
                        child: _isSubmitting
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : Text(isLast ? 'Submit for Verification' : 'Next'),
                      ),
                      if (_currentStep > 0) ...[
                        const SizedBox(width: 12),
                        TextButton(
                          onPressed: () => setState(() => _currentStep--),
                          child: const Text('Back'),
                        ),
                      ],
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
