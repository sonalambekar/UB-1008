import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../auth/login_screen.dart';

class PendingApprovalScreen extends StatelessWidget {
  final String userName;
  final String? adminRemarks; // shown when status = rejected

  const PendingApprovalScreen({
    super.key,
    required this.userName,
    this.adminRemarks,
  });

  Future<void> _logout(BuildContext context) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('user_token');
    await prefs.remove('user_data');
    if (context.mounted) {
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const LoginScreen()),
        (route) => false,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool isRejected = adminRemarks != null;

    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        backgroundColor: const Color(0xFF4CAF50),
        foregroundColor: Colors.white,
        title: const Text('Account Status'),
        automaticallyImplyLeading: false,
        actions: [
          TextButton.icon(
            onPressed: () => _logout(context),
            icon: const Icon(Icons.logout, color: Colors.white, size: 18),
            label: const Text('Logout', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // Status Icon
              Container(
                width: 120,
                height: 120,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: isRejected
                      ? Colors.red.withOpacity(0.1)
                      : const Color(0xFF4CAF50).withOpacity(0.1),
                ),
                child: Icon(
                  isRejected ? Icons.cancel_outlined : Icons.hourglass_empty_rounded,
                  size: 64,
                  color: isRejected ? Colors.red : const Color(0xFF4CAF50),
                ),
              ),
              const SizedBox(height: 32),

              // Title
              Text(
                isRejected ? 'Verification Rejected' : 'Verification Under Review',
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: isRejected ? Colors.red[700] : const Color(0xFF388E3C),
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),

              // Greeting
              Text(
                'Hello, $userName!',
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w500),
              ),
              const SizedBox(height: 16),

              // Message
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: isRejected ? Colors.red.withOpacity(0.05) : Colors.green.withOpacity(0.05),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: isRejected ? Colors.red.withOpacity(0.2) : Colors.green.withOpacity(0.2),
                  ),
                ),
                child: Text(
                  isRejected
                      ? 'Your verification request was not approved. Please contact support or re-submit after addressing the admin\'s remarks.'
                      : 'Your account verification has been submitted and is currently under review by our admin team. You will be notified once your account is approved.',
                  style: TextStyle(
                    fontSize: 15,
                    color: Colors.grey[700],
                    height: 1.5,
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
              const SizedBox(height: 16),

              // Admin Remarks (if rejected)
              if (isRejected && adminRemarks!.isNotEmpty) ...[
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.orange.withOpacity(0.07),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.orange.withOpacity(0.3)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Row(
                        children: [
                          Icon(Icons.comment_outlined, size: 16, color: Colors.orange),
                          SizedBox(width: 6),
                          Text(
                            'Admin Remarks:',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: Colors.orange,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        adminRemarks!,
                        style: TextStyle(color: Colors.grey[800]),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
              ],

              // Info cards
              if (!isRejected) ...[
                _buildInfoChip(Icons.access_time, 'Estimated review time: 24-48 hours'),
                const SizedBox(height: 8),
                _buildInfoChip(Icons.email_outlined, 'You will receive an email upon approval'),
                const SizedBox(height: 8),
                _buildInfoChip(Icons.lock_outline, 'Dashboard access will be unlocked upon approval'),
              ],

              const SizedBox(height: 32),

              // Logout button
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () => _logout(context),
                  icon: const Icon(Icons.logout),
                  label: const Text('Logout & Return to Login'),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    side: const BorderSide(color: Color(0xFF4CAF50)),
                    foregroundColor: const Color(0xFF4CAF50),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildInfoChip(IconData icon, String label) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.grey.withOpacity(0.2)),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 4),
        ],
      ),
      child: Row(
        children: [
          Icon(icon, size: 18, color: const Color(0xFF4CAF50)),
          const SizedBox(width: 12),
          Expanded(
            child: Text(label, style: const TextStyle(fontSize: 13, color: Colors.black87)),
          ),
        ],
      ),
    );
  }
}
