import 'package:flutter/material.dart';
import '../../services/api_service.dart';
import '../../models/user.dart';

class CreateSessionScreen extends StatefulWidget {
  final User user;
  final Map<String, dynamic> land;
  final VoidCallback onSessionCreated;

  const CreateSessionScreen({
    super.key,
    required this.user,
    required this.land,
    required this.onSessionCreated,
  });

  @override
  State<CreateSessionScreen> createState() => _CreateSessionScreenState();
}

class _CreateSessionScreenState extends State<CreateSessionScreen> {
  int _currentStep = 0;
  bool _isSubmitting = false;

  // Step 1 — Basic Info
  final _cropTypeController = TextEditingController();
  final _durationController = TextEditingController();
  final _expectedYieldController = TextEditingController();
  final _expectedProfitController = TextEditingController();

  // Step 2 — Budget
  final _budgetMinController = TextEditingController();
  final _budgetMaxController = TextEditingController();
  String _paymentType = 'fixed'; // 'fixed' | 'milestone'
  bool _seedsProvided = false;
  bool _fertilizerProvided = false;
  bool _pesticidesProvided = false;

  // Step 3 — Timeline
  DateTime? _preferredStartDate;
  DateTime? _harvestDeadline;
  bool _isUrgent = false;

  // Step 4 — Instructions & Risk
  final _specialInstructionsController = TextEditingController();
  bool _riskYield = false;
  bool _riskDisaster = false;

  @override
  void dispose() {
    _cropTypeController.dispose();
    _durationController.dispose();
    _expectedYieldController.dispose();
    _expectedProfitController.dispose();
    _budgetMinController.dispose();
    _budgetMaxController.dispose();
    _specialInstructionsController.dispose();
    super.dispose();
  }

  bool get _riskAcknowledged => _riskYield && _riskDisaster;

  Future<void> _pickDate(bool isStart) async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: now.add(const Duration(days: 7)),
      firstDate: now,
      lastDate: now.add(const Duration(days: 730)),
      builder: (ctx, child) => Theme(
        data: Theme.of(ctx).copyWith(
          colorScheme: const ColorScheme.light(primary: Color(0xFF4CAF50)),
        ),
        child: child!,
      ),
    );
    if (picked != null) {
      setState(() {
        if (isStart) {
          _preferredStartDate = picked;
        } else {
          _harvestDeadline = picked;
        }
      });
    }
  }

  String _formatDate(DateTime? dt) =>
      dt == null ? 'Select date' : '${dt.day}/${dt.month}/${dt.year}';

  bool _validateStep(int step) {
    switch (step) {
      case 0:
        if (_cropTypeController.text.trim().isEmpty) {
          _showError('Please enter a crop type');
          return false;
        }
        if (_durationController.text.trim().isEmpty || int.tryParse(_durationController.text) == null) {
          _showError('Please enter a valid duration in days');
          return false;
        }
        if (_expectedYieldController.text.trim().isEmpty) {
          _showError('Please enter expected yield');
          return false;
        }
        if (_expectedProfitController.text.trim().isEmpty) {
          _showError('Please enter expected profit');
          return false;
        }
        return true;
      case 1:
        if (_budgetMinController.text.trim().isEmpty || _budgetMaxController.text.trim().isEmpty) {
          _showError('Please enter both minimum and maximum budget');
          return false;
        }
        final min = double.tryParse(_budgetMinController.text) ?? 0;
        final max = double.tryParse(_budgetMaxController.text) ?? 0;
        if (min <= 0 || max <= 0) {
          _showError('Budget must be greater than 0');
          return false;
        }
        if (min > max) {
          _showError('Minimum budget cannot exceed maximum budget');
          return false;
        }
        return true;
      case 2:
        return true; // Timeline is optional
      case 3:
        if (!_riskAcknowledged) {
          _showError('Please tick both risk acknowledgment checkboxes to proceed');
          return false;
        }
        return true;
      default:
        return true;
    }
  }

  void _showError(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), backgroundColor: Colors.red),
    );
  }

  Future<void> _submit() async {
    if (!_validateStep(3)) return;
    setState(() => _isSubmitting = true);

    final budgetMax = double.parse(_budgetMaxController.text);
    final data = {
      'land_id': widget.land['id'],
      'crop_type': _cropTypeController.text.trim(),
      'duration_days': int.parse(_durationController.text),
      'budget': budgetMax, // use max as the primary budget
      'budget_min': double.parse(_budgetMinController.text),
      'budget_max': budgetMax,
      'payment_type': _paymentType,
      'seeds_provided': _seedsProvided,
      'fertilizer_provided': _fertilizerProvided,
      'pesticides_provided': _pesticidesProvided,
      'preferred_start_date': _preferredStartDate != null
          ? '${_preferredStartDate!.year}-${_preferredStartDate!.month.toString().padLeft(2, '0')}-${_preferredStartDate!.day.toString().padLeft(2, '0')}'
          : null,
      'harvest_deadline': _harvestDeadline != null
          ? '${_harvestDeadline!.year}-${_harvestDeadline!.month.toString().padLeft(2, '0')}-${_harvestDeadline!.day.toString().padLeft(2, '0')}'
          : null,
      'is_urgent': _isUrgent,
      'special_instructions': _specialInstructionsController.text.trim().isEmpty
          ? null
          : _specialInstructionsController.text.trim(),
      'risk_acknowledged': _riskAcknowledged,
      'expected_yield': double.parse(_expectedYieldController.text),
      'expected_profit': double.parse(_expectedProfitController.text),
    };

    try {
      final response = await ApiService.createSession(data);
      if (response['success'] == true) {
        widget.onSessionCreated();
        if (mounted) {
          Navigator.of(context).pop({
            'session_id': response['session_id'],
            'data': data,
          });
        }
      } else {
        if (mounted) _showError(response['message'] ?? 'Failed to create session');
      }
    } catch (e) {
      if (mounted) _showError('Error: $e');
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('New Session — ${widget.land['land_name'] ?? 'Land'}'),
        backgroundColor: const Color(0xFF4CAF50),
        foregroundColor: Colors.white,
      ),
      body: Theme(
        data: Theme.of(context).copyWith(
          colorScheme: Theme.of(context).colorScheme.copyWith(primary: const Color(0xFF4CAF50)),
        ),
        child: Stepper(
          currentStep: _currentStep,
          onStepTapped: (step) {
            // only allow going back, not forward (must validate)
            if (step < _currentStep) setState(() => _currentStep = step);
          },
          onStepContinue: () {
            if (!_validateStep(_currentStep)) return;
            if (_currentStep < 3) {
              setState(() => _currentStep++);
            } else {
              _submit();
            }
          },
          onStepCancel: () {
            if (_currentStep > 0) {
              setState(() => _currentStep--);
            } else {
              Navigator.of(context).pop();
            }
          },
          controlsBuilder: (context, details) {
            final isLast = _currentStep == 3;
            return Padding(
              padding: const EdgeInsets.only(top: 16),
              child: Row(
                children: [
                  ElevatedButton(
                    onPressed: _isSubmitting ? null : details.onStepContinue,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF4CAF50),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                    ),
                    child: _isSubmitting
                        ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                        : Text(isLast ? 'Create Session' : 'Continue'),
                  ),
                  const SizedBox(width: 12),
                  TextButton(
                    onPressed: details.onStepCancel,
                    child: Text(_currentStep == 0 ? 'Cancel' : 'Back'),
                  ),
                ],
              ),
            );
          },
          steps: [
            _buildStep1(),
            _buildStep2(),
            _buildStep3(),
            _buildStep4(),
          ],
        ),
      ),
    );
  }

  // ── Step 1: Basic Info ────────────────────────────────
  Step _buildStep1() {
    return Step(
      title: const Text('Basic Info'),
      subtitle: const Text('Crop type and duration'),
      isActive: _currentStep >= 0,
      state: _currentStep > 0 ? StepState.complete : StepState.indexed,
      content: Column(
        children: [
          _infoCard('Land: ${widget.land['land_name'] ?? ''}   •   ${widget.land['land_size'] ?? 0} ha   •   ${widget.land['soil_type'] ?? ''}'),
          const SizedBox(height: 16),
          _tf('Crop Type', 'e.g. Wheat, Rice, Corn', _cropTypeController),
          _tf('Duration (days)', 'e.g. 90', _durationController, isNumber: true),
          _tf('Expected Yield (tons)', 'e.g. 5.5', _expectedYieldController, isDecimal: true),
          _tf('Expected Profit (₹)', 'e.g. 75000', _expectedProfitController, isDecimal: true),
        ],
      ),
    );
  }

  // ── Step 2: Budget Details ───────────────────────────
  Step _buildStep2() {
    return Step(
      title: const Text('Budget Details'),
      subtitle: const Text('Range, payment type & inputs'),
      isActive: _currentStep >= 1,
      state: _currentStep > 1 ? StepState.complete : StepState.indexed,
      content: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: _tf('Min Budget (₹)', 'e.g. 40000', _budgetMinController, isDecimal: true)),
              const SizedBox(width: 12),
              Expanded(child: _tf('Max Budget (₹)', 'e.g. 60000', _budgetMaxController, isDecimal: true)),
            ],
          ),
          const SizedBox(height: 4),
          const Text('Payment Preference', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(child: _paymentTypeChip('Fixed Contract', 'fixed', Icons.handshake)),
              const SizedBox(width: 10),
              Expanded(child: _paymentTypeChip('Milestone-based', 'milestone', Icons.task_alt)),
            ],
          ),
          const SizedBox(height: 16),
          const Text('Will you provide inputs?', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
          const SizedBox(height: 4),
          _checkTile('Seeds', _seedsProvided, (v) => setState(() => _seedsProvided = v!)),
          _checkTile('Fertilizer', _fertilizerProvided, (v) => setState(() => _fertilizerProvided = v!)),
          _checkTile('Pesticides', _pesticidesProvided, (v) => setState(() => _pesticidesProvided = v!)),
        ],
      ),
    );
  }

  // ── Step 3: Timeline ─────────────────────────────────
  Step _buildStep3() {
    return Step(
      title: const Text('Timeline'),
      subtitle: const Text('Dates & urgency (optional)'),
      isActive: _currentStep >= 2,
      state: _currentStep > 2 ? StepState.complete : StepState.indexed,
      content: Column(
        children: [
          _dateTile('Preferred Start Date', _preferredStartDate, () => _pickDate(true)),
          const SizedBox(height: 10),
          _dateTile('Harvest Deadline', _harvestDeadline, () => _pickDate(false)),
          const SizedBox(height: 12),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Mark as Urgent'),
            subtitle: const Text('Agent can judge feasibility and prioritize'),
            value: _isUrgent,
            activeColor: Colors.red,
            onChanged: (v) => setState(() => _isUrgent = v),
          ),
        ],
      ),
    );
  }

  // ── Step 4: Instructions & Risk ──────────────────────
  Step _buildStep4() {
    return Step(
      title: const Text('Instructions & Risk'),
      subtitle: const Text('Special notes and acknowledgment'),
      isActive: _currentStep >= 3,
      state: StepState.indexed,
      content: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            controller: _specialInstructionsController,
            maxLines: 4,
            decoration: InputDecoration(
              labelText: 'Special Instructions (optional)',
              hintText: 'e.g. Water supply available alternate days\nPrefer local labour only',
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
              alignLabelWithHint: true,
            ),
          ),
          const SizedBox(height: 20),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.orange.withOpacity(0.07),
              border: Border.all(color: Colors.orange.withOpacity(0.4)),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(Icons.warning_amber_rounded, color: Colors.orange, size: 20),
                    SizedBox(width: 8),
                    Text('Risk Acknowledgment', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                  ],
                ),
                const SizedBox(height: 10),
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  controlAffinity: ListTileControlAffinity.leading,
                  checkColor: Colors.white,
                  activeColor: const Color(0xFF4CAF50),
                  value: _riskYield,
                  onChanged: (v) => setState(() => _riskYield = v!),
                  title: const Text(
                    'Agricultural yield and market prices are variable and beyond the agent\'s control.',
                    style: TextStyle(fontSize: 13),
                  ),
                ),
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  controlAffinity: ListTileControlAffinity.leading,
                  checkColor: Colors.white,
                  activeColor: const Color(0xFF4CAF50),
                  value: _riskDisaster,
                  onChanged: (v) => setState(() => _riskDisaster = v!),
                  title: const Text(
                    'Natural disasters and unforeseen events are outside the agent\'s control.',
                    style: TextStyle(fontSize: 13),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ── Helpers ──────────────────────────────────────────
  Widget _tf(String label, String hint, TextEditingController ctrl,
      {bool isNumber = false, bool isDecimal = false}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextField(
        controller: ctrl,
        keyboardType: isDecimal
            ? const TextInputType.numberWithOptions(decimal: true)
            : isNumber
                ? TextInputType.number
                : TextInputType.text,
        decoration: InputDecoration(
          labelText: label,
          hintText: hint,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
          contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
        ),
      ),
    );
  }

  Widget _infoCard(String text) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: const Color(0xFF4CAF50).withOpacity(0.08),
        border: Border.all(color: const Color(0xFF4CAF50).withOpacity(0.3)),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(text, style: const TextStyle(fontSize: 13, color: Color(0xFF2E7D32))),
    );
  }

  Widget _paymentTypeChip(String label, String value, IconData icon) {
    final selected = _paymentType == value;
    return GestureDetector(
      onTap: () => setState(() => _paymentType = value),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
        decoration: BoxDecoration(
          color: selected ? const Color(0xFF4CAF50) : Colors.grey[100],
          border: Border.all(color: selected ? const Color(0xFF4CAF50) : Colors.grey[300]!),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 16, color: selected ? Colors.white : Colors.grey[600]),
            const SizedBox(width: 6),
            Text(label,
                style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: selected ? Colors.white : Colors.grey[700])),
          ],
        ),
      ),
    );
  }

  Widget _checkTile(String label, bool value, void Function(bool?) onChanged) {
    return CheckboxListTile(
      contentPadding: EdgeInsets.zero,
      controlAffinity: ListTileControlAffinity.leading,
      checkColor: Colors.white,
      activeColor: const Color(0xFF4CAF50),
      value: value,
      onChanged: onChanged,
      title: Text(label, style: const TextStyle(fontSize: 14)),
    );
  }

  Widget _dateTile(String label, DateTime? date, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
        decoration: BoxDecoration(
          border: Border.all(color: Colors.grey[400]!),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          children: [
            const Icon(Icons.calendar_today, size: 18, color: Color(0xFF4CAF50)),
            const SizedBox(width: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: TextStyle(fontSize: 11, color: Colors.grey[600])),
                Text(_formatDate(date),
                    style: TextStyle(
                        fontSize: 14,
                        color: date == null ? Colors.grey[400] : Colors.black87,
                        fontWeight: FontWeight.w500)),
              ],
            ),
            const Spacer(),
            Icon(Icons.chevron_right, color: Colors.grey[400]),
          ],
        ),
      ),
    );
  }
}
