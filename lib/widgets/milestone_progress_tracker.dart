import 'package:flutter/material.dart';

class MilestoneProgressTracker extends StatelessWidget {
  final List<dynamic> milestones;
  final Function(int)? onMilestoneTap;

  const MilestoneProgressTracker({
    super.key,
    required this.milestones,
    this.onMilestoneTap,
  });

  @override
  Widget build(BuildContext context) {
    if (milestones.isEmpty) return const SizedBox.shrink();

    return Container(
      height: 100,
      padding: const EdgeInsets.symmetric(vertical: 16),
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        itemCount: milestones.length,
        itemBuilder: (context, index) {
          final milestone = milestones[index];
          final status = milestone['status'] as String? ?? 'pending';
          final isLast = index == milestones.length - 1;

          return Row(
            children: [
              _buildMilestoneNode(context, milestone, index),
              if (!isLast) _buildConnector(status, milestones[index + 1]['status']),
            ],
          );
        },
      ),
    );
  }

  Widget _buildMilestoneNode(BuildContext context, Map<String, dynamic> milestone, int index) {
    final status = milestone['status'] as String? ?? 'pending';
    final title = milestone['title'] ?? 'MS ${index + 1}';
    
    Color color;
    IconData icon;
    bool isActive = false;

    switch (status) {
      case 'approved':
        color = Colors.green;
        icon = Icons.check_circle;
        break;
      case 'completed':
        color = Colors.blue;
        icon = Icons.hourglass_top;
        isActive = true;
        break;
      case 'in_progress':
        color = const Color(0xFF4CAF50);
        icon = Icons.play_arrow;
        isActive = true;
        break;
      default:
        color = Colors.grey[400]!;
        icon = Icons.radio_button_unchecked;
    }

    return GestureDetector(
      onTap: () => onMilestoneTap?.call(index),
      child: Column(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: isActive ? color.withOpacity(0.1) : Colors.transparent,
              shape: BoxShape.circle,
              border: Border.all(
                color: color,
                width: isActive ? 3 : 2,
              ),
            ),
            child: Icon(icon, color: color, size: 20),
          ),
          const SizedBox(height: 8),
          SizedBox(
            width: 80,
            child: Text(
              title,
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 10,
                fontWeight: isActive ? FontWeight.bold : FontWeight.normal,
                color: isActive ? Colors.black87 : Colors.grey[600],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildConnector(String currentStatus, String nextStatus) {
    bool isCompleted = currentStatus == 'approved';
    return Container(
      width: 40,
      height: 2,
      margin: const EdgeInsets.only(bottom: 28), // Align with circles
      color: isCompleted ? Colors.green : Colors.grey[300],
    );
  }
}
