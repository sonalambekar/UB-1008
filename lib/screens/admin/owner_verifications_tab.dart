import 'package:flutter/material.dart';
import '../../services/api_service.dart';

class OwnerVerificationsTab extends StatefulWidget {
  const OwnerVerificationsTab({super.key});

  @override
  State<OwnerVerificationsTab> createState() => _OwnerVerificationsTabState();
}

class _OwnerVerificationsTabState extends State<OwnerVerificationsTab>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  List<dynamic> _verifications = [];
  bool _isLoading = true;
  String _currentFilter = 'pending';

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _tabController.addListener(() {
      if (!_tabController.indexIsChanging) {
        final filters = ['pending', 'approved', 'rejected'];
        setState(() => _currentFilter = filters[_tabController.index]);
        _loadVerifications();
      }
    });
    _loadVerifications();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadVerifications() async {
    setState(() => _isLoading = true);
    try {
      final response = await ApiService.getPendingVerifications(status: _currentFilter);
      if (response['success'] == true) {
        setState(() {
          _verifications = response['data']['verifications'] ?? [];
          _isLoading = false;
        });
      } else {
        setState(() => _isLoading = false);
      }
    } catch (e) {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _reviewVerification(
    int verificationId,
    String ownerName,
    String action,
  ) async {
    String? remarks;

    // Ask for remarks on rejection
    if (action == 'reject') {
      final remarksController = TextEditingController();
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (_) => AlertDialog(
          title: const Text('Reject Verification'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Rejecting verification for $ownerName.'),
              const SizedBox(height: 12),
              TextField(
                controller: remarksController,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Reason / Remarks (optional)',
                  border: OutlineInputBorder(),
                  hintText: 'e.g. Aadhaar details unclear, document quality poor...',
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
              onPressed: () {
                remarks = remarksController.text.trim();
                Navigator.pop(context, true);
              },
              child: const Text('Reject', style: TextStyle(color: Colors.white)),
            ),
          ],
        ),
      );
      if (confirmed != true) return;
    } else {
      // Confirm approval
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (_) => AlertDialog(
          title: const Text('Approve Verification'),
          content: Text('Approve verification and grant dashboard access to $ownerName?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: Colors.green),
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Approve', style: TextStyle(color: Colors.white)),
            ),
          ],
        ),
      );
      if (confirmed != true) return;
    }

    try {
      final response = await ApiService.reviewVerification(
        verificationId,
        action,
        adminRemarks: remarks,
      );
      if (!mounted) return;

      if (response['success'] == true) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Verification ${action}d successfully!'),
            backgroundColor: action == 'approve' ? Colors.green : Colors.red,
          ),
        );
        _loadVerifications();
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(response['message'] ?? 'Action failed'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }

  Widget _buildVerificationCard(Map<String, dynamic> v) {
    final status = v['status'] as String;
    final statusColor = status == 'approved'
        ? Colors.green
        : status == 'rejected'
            ? Colors.red
            : Colors.orange;

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header row
            Row(
              children: [
                CircleAvatar(
                  backgroundColor: const Color(0xFF4CAF50).withOpacity(0.15),
                  child: Text(
                    (v['name'] as String? ?? 'U')[0].toUpperCase(),
                    style: const TextStyle(
                      color: Color(0xFF4CAF50),
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        v['name'] ?? '',
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                      ),
                      Text(
                        v['email'] ?? '',
                        style: TextStyle(color: Colors.grey[600], fontSize: 13),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: statusColor.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: statusColor.withOpacity(0.3)),
                  ),
                  child: Text(
                    status.toUpperCase(),
                    style: TextStyle(
                      fontSize: 11,
                      color: statusColor,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            const Divider(height: 20),

            // Details grid
            _detailRow(Icons.phone, 'Phone', v['phone'] ?? '-'),
            _detailRow(Icons.credit_card, 'Aadhaar', v['aadhaar_number'] ?? '-'),
            _detailRow(Icons.cake, 'DOB / Age', '${v['dob'] ?? '-'}  |  Age: ${v['age'] ?? '-'}'),
            _detailRow(Icons.location_on, 'Address',
                '${v['address'] ?? ''}, ${v['city'] ?? ''}, ${v['state'] ?? ''} - ${v['pincode'] ?? ''}'),
            if (v['proof_file_path'] != null)
              _detailRow(Icons.attach_file, 'Proof File', v['proof_file_path']!),
            if (v['admin_remarks'] != null && (v['admin_remarks'] as String).isNotEmpty)
              _detailRow(Icons.comment, 'Remarks', v['admin_remarks']!),
            _detailRow(Icons.access_time, 'Submitted', v['submitted_at'] ?? '-'),

            // Action buttons (only for pending)
            if (status == 'pending') ...[
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  OutlinedButton.icon(
                    onPressed: () => _reviewVerification(v['id'] as int, v['name'] ?? '', 'reject'),
                    icon: const Icon(Icons.close, size: 16),
                    label: const Text('Reject'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.red,
                      side: const BorderSide(color: Colors.red),
                    ),
                  ),
                  const SizedBox(width: 12),
                  ElevatedButton.icon(
                    onPressed: () => _reviewVerification(v['id'] as int, v['name'] ?? '', 'approve'),
                    icon: const Icon(Icons.check, size: 16),
                    label: const Text('Approve'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.green,
                      foregroundColor: Colors.white,
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _detailRow(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 16, color: Colors.grey[500]),
          const SizedBox(width: 8),
          Text('$label:  ', style: const TextStyle(fontWeight: FontWeight.w500, fontSize: 13)),
          Expanded(
            child: Text(value, style: TextStyle(color: Colors.grey[700], fontSize: 13)),
          ),
        ],
      ),
    );
  }

  Widget _buildList() {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_verifications.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.verified_user_outlined, size: 80, color: Colors.grey[300]),
            const SizedBox(height: 16),
            Text(
              'No ${_currentFilter} verifications',
              style: TextStyle(fontSize: 18, color: Colors.grey[500]),
            ),
          ],
        ),
      );
    }
    return RefreshIndicator(
      onRefresh: _loadVerifications,
      child: ListView.builder(
        itemCount: _verifications.length,
        itemBuilder: (_, i) => _buildVerificationCard(_verifications[i] as Map<String, dynamic>),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Material(
          color: const Color(0xFF4CAF50),
          child: TabBar(
            controller: _tabController,
            indicatorColor: Colors.white,
            labelColor: Colors.white,
            unselectedLabelColor: Colors.white60,
            tabs: const [
              Tab(text: 'Pending'),
              Tab(text: 'Approved'),
              Tab(text: 'Rejected'),
            ],
          ),
        ),
        Expanded(child: _buildList()),
      ],
    );
  }
}
