import 'package:flutter/material.dart';
import '../../models/user.dart';

class LandPlottingScreenSimple extends StatefulWidget {
  final User user;
  
  const LandPlottingScreenSimple({
    super.key,
    required this.user,
  });

  @override
  State<LandPlottingScreenSimple> createState() => _LandPlottingScreenSimpleState();
}

class _LandPlottingScreenSimpleState extends State<LandPlottingScreenSimple> {
  final List<LandPlot> _plots = [
    LandPlot(
      id: 1,
      name: 'Rice Plant',
      icon: Icons.grass,
      color: Colors.green,
      size: '2.5 ha',
      health: 85,
      waterLevel: 70,
      soilQuality: 90,
      pestLevel: 5,
    ),
    LandPlot(
      id: 2,
      name: 'Potato',
      icon: Icons.yard,
      color: Colors.brown,
      size: '1.8 ha',
      health: 78,
      waterLevel: 60,
      soilQuality: 75,
      pestLevel: 12,
    ),
    LandPlot(
      id: 3,
      name: 'Garlic',
      icon: Icons.local_florist,
      color: Colors.purple,
      size: '1.2 ha',
      health: 92,
      waterLevel: 80,
      soilQuality: 85,
      pestLevel: 3,
    ),
    LandPlot(
      id: 4,
      name: 'Tomato',
      icon: Icons.eco,
      color: Colors.red,
      size: '2.0 ha',
      health: 88,
      waterLevel: 75,
      soilQuality: 80,
      pestLevel: 8,
    ),
    LandPlot(
      id: 5,
      name: 'Rose',
      icon: Icons.local_florist,
      color: Colors.pink,
      size: '0.8 ha',
      health: 95,
      waterLevel: 85,
      soilQuality: 88,
      pestLevel: 2,
    ),
  ];

  LandPlot? _selectedPlot;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('My Garden Field'),
        backgroundColor: const Color(0xFF4CAF50),
        foregroundColor: Colors.white,
      ),
      body: Column(
        children: [
          // Field Statistics
          Container(
            width: double.infinity,
            margin: const EdgeInsets.all(16),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.1),
                  blurRadius: 10,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Field Statistics',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF4CAF50),
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    _buildStatItem('Total Plots', '${_plots.length}', Icons.crop_square),
                    _buildStatItem('Total Area', '8.3 ha', Icons.landscape),
                    _buildStatItem('Avg Health', '87%', Icons.favorite),
                  ],
                ),
              ],
            ),
          ),
          
          // Plots List
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: _plots.length,
              itemBuilder: (context, index) {
                final plot = _plots[index];
                return Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.05),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: ListTile(
                    contentPadding: const EdgeInsets.all(16),
                    leading: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: plot.color.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(plot.icon, color: plot.color, size: 24),
                    ),
                    title: Text(
                      plot.name,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                    subtitle: Text(
                      plot.size,
                      style: TextStyle(
                        color: Colors.grey[600],
                        fontSize: 14,
                      ),
                    ),
                    trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                    onTap: () {
                      setState(() {
                        _selectedPlot = plot;
                      });
                      _showPlotDetails(plot);
                    },
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatItem(String label, String value, IconData icon) {
    return Column(
      children: [
        Icon(icon, color: const Color(0xFF4CAF50), size: 24),
        const SizedBox(height: 4),
        Text(
          value,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: Color(0xFF4CAF50),
          ),
        ),
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            color: Colors.grey[600],
          ),
        ),
      ],
    );
  }

  void _showPlotDetails(LandPlot plot) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Row(
          children: [
            Icon(plot.icon, color: plot.color),
            const SizedBox(width: 8),
            Text(plot.name),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildDetailRow('Size', plot.size),
              _buildDetailRow('Health', '${plot.health}%'),
              _buildDetailRow('Water Level', '${plot.waterLevel}%'),
              _buildDetailRow('Soil Quality', '${plot.soilQuality}%'),
              _buildDetailRow('Pest Level', '${plot.pestLevel}%'),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: const TextStyle(fontWeight: FontWeight.w500),
          ),
          Text(
            value,
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              color: Color(0xFF4CAF50),
            ),
          ),
        ],
      ),
    );
  }
}

class LandPlot {
  final int id;
  final String name;
  final IconData icon;
  final Color color;
  final String size;
  final int health;
  final int waterLevel;
  final int soilQuality;
  final int pestLevel;

  LandPlot({
    required this.id,
    required this.name,
    required this.icon,
    required this.color,
    required this.size,
    required this.health,
    required this.waterLevel,
    required this.soilQuality,
    required this.pestLevel,
  });
}
