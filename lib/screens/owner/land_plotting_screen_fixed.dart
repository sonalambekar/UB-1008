import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import '../../models/user.dart';

class LandPlottingScreenFixed extends StatefulWidget {
  final User user;
  
  const LandPlottingScreenFixed({
    super.key,
    required this.user,
  });

  @override
  State<LandPlottingScreenFixed> createState() => _LandPlottingScreenFixedState();
}

class _LandPlottingScreenFixedState extends State<LandPlottingScreenFixed> {
  final List<LandPlot> _plots = [
    LandPlot(
      id: 1,
      name: 'Rice Plant',
      icon: Icons.grass,
      color: Colors.green,
      position: const LatLng(28.6139, 77.2090),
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
      position: const LatLng(28.6145, 77.2095),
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
      position: const LatLng(28.6133, 77.2085),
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
      position: const LatLng(28.6140, 77.2100),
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
      position: const LatLng(28.6135, 77.2080),
      size: '0.8 ha',
      health: 95,
      waterLevel: 85,
      soilQuality: 88,
      pestLevel: 2,
    ),
  ];

  LandPlot? _selectedPlot;
  final MapController _mapController = MapController();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('My Garden Field'),
        backgroundColor: const Color(0xFF4CAF50),
        foregroundColor: Colors.white,
      ),
      body: Stack(
        children: [
          // Map with multiple tile providers for reliability
          FlutterMap(
            mapController: _mapController,
            options: const MapOptions(
              initialCenter: LatLng(28.6139, 77.2090),
              initialZoom: 16.0,
              minZoom: 3.0,
              maxZoom: 19.0,
            ),
            children: [
              // Try multiple tile providers in order of preference
              TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'krishikarya.app',
                subdomains: const ['a', 'b', 'c'],
                maxZoom: 19,
                errorTileCallback: (tile, error, stackTrace) {
                  print('OSM tile error: $error');
                },
              ),
              // Fallback to OSM France if main fails
              TileLayer(
                urlTemplate: 'https://a.tile.openstreetmap.fr/osmfr/{z}/{x}/{y}.png',
                userAgentPackageName: 'krishikarya.app',
                maxZoom: 19,
                errorTileCallback: (tile, error, stackTrace) {
                  print('OSM France tile error: $error');
                },
              ),
              // Plot Markers
              MarkerLayer(
                markers: _plots.map((plot) {
                  return Marker(
                    point: plot.position,
                    width: 40,
                    height: 40,
                    child: GestureDetector(
                      onTap: () {
                        setState(() {
                          _selectedPlot = plot;
                        });
                        _showPlotDetails(plot);
                      },
                      child: Container(
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(20),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.3),
                              blurRadius: 4,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: Icon(
                          plot.icon,
                          color: plot.color,
                          size: 20,
                        ),
                      ),
                    ),
                  );
                }).cast<Marker>().toList(),
              ),
              // Plot Polygons
              PolygonLayer(
                polygons: _plots.map((plot) {
                  final points = _createPlotBoundary(plot.position);
                  return Polygon(
                    points: points,
                    color: plot.color.withOpacity(0.3),
                    borderColor: plot.color,
                    borderStrokeWidth: 2.0,
                  );
                }).cast<Polygon>().toList(),
              ),
            ],
          ),
          
          // Field Statistics Overlay
          Positioned(
            top: 20,
            left: 16,
            right: 16,
            child: _buildFieldStatsCard(),
          ),
          
          // Selected Plot Details
          if (_selectedPlot != null)
            Positioned(
              bottom: 20,
              left: 16,
              right: 16,
              child: _buildPlotDetailsCard(_selectedPlot!),
            ),
        ],
      ),
    );
  }

  List<LatLng> _createPlotBoundary(LatLng center) {
    const double radius = 0.002; // Roughly 200m
    return [
      LatLng(center.latitude - radius, center.longitude - radius),
      LatLng(center.latitude - radius, center.longitude + radius),
      LatLng(center.latitude + radius, center.longitude + radius),
      LatLng(center.latitude + radius, center.longitude - radius),
    ];
  }

  Widget _buildFieldStatsCard() {
    try {
      final totalYield = _plots.fold(0.0, (sum, plot) {
        try {
          return sum + (plot.sizeNum * 12);
        } catch (e) {
          print('Error calculating plot yield: $e');
          return sum;
        }
      });
      final avgAge = 44; // Mock age
      final totalArea = _plots.fold(0.0, (sum, plot) {
        try {
          return sum + plot.sizeNum;
        } catch (e) {
          print('Error calculating plot area: $e');
          return sum;
        }
      });

      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.95),
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.1),
              blurRadius: 10,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            _buildStatItem('Yield', '${totalYield.toStringAsFixed(1)} Tons', Icons.inventory),
            _buildStatItem('Area', '${totalArea.toStringAsFixed(1)} ha', Icons.crop_square),
            _buildStatItem('Age', '$avgAge Days', Icons.calendar_today),
          ],
        ),
      );
    } catch (e) {
      print('Error building field stats: $e');
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.95),
          borderRadius: BorderRadius.circular(12),
        ),
        child: const Text('Error loading statistics'),
      );
    }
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

  Widget _buildPlotDetailsCard(LandPlot plot) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.95),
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
          Row(
            children: [
              Icon(plot.icon, color: plot.color, size: 24),
              const SizedBox(width: 8),
              Text(
                plot.name,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const Spacer(),
              Text(
                plot.size,
                style: TextStyle(
                  fontSize: 14,
                  color: Colors.grey[600],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              _buildMetricCard('Water Depth', '${plot.waterLevel}%', Colors.blue),
              const SizedBox(width: 8),
              _buildMetricCard('Plant Health', '${plot.health}%', Colors.green),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              _buildMetricCard('Soil Quality', '${plot.soilQuality}%', Colors.brown),
              const SizedBox(width: 8),
              _buildMetricCard('Pest Level', '${plot.pestLevel}%', Colors.red),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMetricCard(String label, String value, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: color.withOpacity(0.3)),
        ),
        child: Column(
          children: [
            Text(
              value,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
            Text(
              label,
              style: TextStyle(
                fontSize: 10,
                color: color.withOpacity(0.8),
              ),
            ),
          ],
        ),
      ),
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
  final LatLng position;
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
    required this.position,
    required this.size,
    required this.health,
    required this.waterLevel,
    required this.soilQuality,
    required this.pestLevel,
  });

  double get sizeNum {
    try {
      final cleanSize = size.replaceAll(RegExp(r'[^0-9.]'), '');
      return cleanSize.isNotEmpty ? double.parse(cleanSize) : 0.0;
    } catch (e) {
      print('Error parsing size: $e');
      return 0.0;
    }
  }
}
