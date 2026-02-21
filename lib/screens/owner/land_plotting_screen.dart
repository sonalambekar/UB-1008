import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import '../../models/user.dart';
import '../../services/api_service.dart';

class LandPlottingScreen extends StatefulWidget {
  final User user;
  
  const LandPlottingScreen({
    super.key,
    required this.user,
  });

  @override
  State<LandPlottingScreen> createState() => _LandPlottingScreenState();
}

class _LandPlottingScreenState extends State<LandPlottingScreen> {
  List<dynamic> _lands = [];
  List<dynamic> _nearbyAgents = [];
  bool _isLoading = true;
  String? _error;
  LandPlot? _selectedPlot;
  final Set<Marker> _markers = {};
  final Set<Polygon> _polygons = {};

  @override
  void initState() {
    super.initState();
    _loadLands();
  }

  Future<void> _loadLands() async {
    try {
      setState(() {
        _isLoading = true;
        _error = null;
      });

      final response = await ApiService.getLands();
      
      if (response['success'] == true) {
        final lands = response['lands'] as List? ?? [];
        setState(() {
          _lands = lands;
          _isLoading = false;
        });
        _initializeMapElements();
        
        // Load nearby agents for each land
        for (var land in lands) {
          _loadNearbyAgents(land['id']);
        }
      } else {
        setState(() {
          _error = response['message'] ?? 'Failed to load lands';
          _isLoading = false;
        });
      }
    } catch (e) {
      setState(() {
        _error = 'Error loading lands: $e';
        _isLoading = false;
      });
      print('Error loading lands: $e');
    }
  }

  Future<void> _loadNearbyAgents(int landId) async {
    try {
      final response = await ApiService.getNearbyAgents(landId);
      if (response['success'] == true) {
        final agents = response['data']['agents'] as List;
        setState(() {
          _nearbyAgents.addAll(agents);
        });
      }
    } catch (e) {
      print('Error loading nearby agents: $e');
    }
  }

  void _initializeMapElements() {
    // Clear existing markers and polygons
    _markers.clear();
    _polygons.clear();

    // Create markers for each land
    for (var land in _lands) {
      final lat = double.tryParse(land['latitude'].toString()) ?? 0.0;
      final lng = double.tryParse(land['longitude'].toString()) ?? 0.0;
      
      if (lat != 0.0 && lng != 0.0) {
        final position = LatLng(lat, lng);
        
        _markers.add(
          Marker(
            markerId: MarkerId('land_${land['id']}'),
            position: position,
            infoWindow: InfoWindow(
              title: land['land_name'],
              snippet: '${land['land_size']} ha - ${land['soil_type']}',
            ),
            icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueGreen),
            onTap: () {
              setState(() {
                _selectedPlot = LandPlot.fromApiData(land);
              });
            },
          ),
        );

        // Create land boundaries
        final points = _createPlotBoundary(position);
        _polygons.add(
          Polygon(
            polygonId: PolygonId('boundary_${land['id']}'),
            points: points,
            fillColor: Colors.green.withOpacity(0.3),
            strokeColor: Colors.green,
            strokeWidth: 2,
          ),
        );
      }
    }

    // Add markers for nearby agents
    for (var agent in _nearbyAgents) {
      final lat = agent['location']['latitude'] as double?;
      final lng = agent['location']['longitude'] as double?;
      
      if (lat != null && lng != null) {
        _markers.add(
          Marker(
            markerId: MarkerId('agent_${agent['id']}'),
            position: LatLng(lat.toDouble(), lng.toDouble()),
            infoWindow: InfoWindow(
              title: agent['name'],
              snippet: 'Agent - Rating: ${agent['rating']} - ${agent['distance_km']} km',
            ),
            icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueBlue),
          ),
        );
      }
    }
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

  double _getColorHue(Color color) {
    if (color == Colors.green) return BitmapDescriptor.hueGreen;
    if (color == Colors.brown) return BitmapDescriptor.hueOrange;
    if (color == Colors.purple) return BitmapDescriptor.hueViolet;
    if (color == Colors.red) return BitmapDescriptor.hueRed;
    if (color == Colors.pink) return BitmapDescriptor.hueRose;
    return BitmapDescriptor.hueGreen;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_lands.isEmpty ? 'My Garden Field' : 'My Lands (${_lands.length})'),
        backgroundColor: const Color(0xFF4CAF50),
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadLands,
          ),
          if (_lands.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.person_search),
              onPressed: _showNearbyAgents,
            ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? _buildErrorWidget()
              : _lands.isEmpty
                  ? _buildEmptyState()
                  : _buildMap(),
    );
  }

  Widget _buildMap() {
    return Stack(
      children: [
        GoogleMap(
          initialCameraPosition: CameraPosition(
            target: _lands.isNotEmpty 
                ? LatLng(
                    double.tryParse(_lands.first['latitude'].toString()) ?? 28.6139,
                    double.tryParse(_lands.first['longitude'].toString()) ?? 77.2090,
                  )
                : const LatLng(28.6139, 77.2090),
            zoom: 15,
          ),
          markers: _markers,
          polygons: _polygons,
          mapType: MapType.satellite,
          onMapCreated: (GoogleMapController controller) {
            print('Google Map created successfully');
          },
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
    );
  }

  Widget _buildErrorWidget() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.error_outline, size: 64, color: Colors.red),
          const SizedBox(height: 16),
          Text(
            'Error loading lands',
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          Text(
            _error ?? 'Unknown error',
            style: const TextStyle(color: Colors.grey),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 16),
          ElevatedButton(
            onPressed: _loadLands,
            child: const Text('Retry'),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.landscape_outlined, size: 64, color: Colors.grey),
          const SizedBox(height: 16),
          const Text(
            'No lands found',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          const Text(
            'Add your first land to get started',
            style: TextStyle(color: Colors.grey),
          ),
          const SizedBox(height: 16),
          ElevatedButton(
            onPressed: _addNewPlot,
            child: const Text('Add Land'),
          ),
        ],
      ),
    );
  }

  void _showNearbyAgents() {
    showModalBottomSheet(
      context: context,
      builder: (context) => DraggableScrollableSheet(
        initialChildSize: 0.6,
        maxChildSize: 0.9,
        builder: (context, scrollController) => Container(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Nearby Agents',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),
              Expanded(
                child: _nearbyAgents.isEmpty
                    ? const Center(child: Text('No agents found nearby'))
                    : ListView.builder(
                        controller: scrollController,
                        itemCount: _nearbyAgents.length,
                        itemBuilder: (context, index) {
                          final agent = _nearbyAgents[index];
                          return Card(
                            child: ListTile(
                              leading: const CircleAvatar(
                                backgroundColor: Colors.blue,
                                child: Icon(Icons.person, color: Colors.white),
                              ),
                              title: Text(agent['name']),
                              subtitle: Text(
                                'Rating: ${agent['rating']} ⭐ • ${agent['distance_km']} km away',
                              ),
                              trailing: const Icon(Icons.arrow_forward_ios),
                              onTap: () {
                                Navigator.pop(context);
                                _showAgentDetails(agent);
                              },
                            ),
                          );
                        },
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showAgentDetails(Map<String, dynamic> agent) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(agent['name']),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Email: ${agent['email']}'),
            Text('Phone: ${agent['phone']}'),
            Text('Rating: ${agent['rating']} ⭐'),
            Text('Distance: ${agent['distance_km']} km'),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              // TODO: Implement agent assignment
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Agent assignment feature coming soon!')),
              );
            },
            child: const Text('Assign Agent'),
          ),
        ],
      ),
    );
  }

  Widget _buildFieldStatsCard() {
    try {
      final totalArea = _lands.fold(0.0, (sum, land) {
        try {
          return sum + double.tryParse(land['land_size'].toString()) ?? 0.0;
        } catch (e) {
          print('Error calculating land area: $e');
          return sum;
        }
      });
      
      final totalYield = totalArea * 12; // Mock yield calculation
      final avgAge = 44; // Mock age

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
            _buildStatItem('Lands', '${_lands.length}', Icons.landscape),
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
              Expanded(
                child: Text(
                  plot.name,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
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
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: () {
                    // TODO: View land details
                  },
                  icon: const Icon(Icons.info),
                  label: const Text('View Details'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: () {
                    _showNearbyAgents();
                  },
                  icon: const Icon(Icons.person_search),
                  label: const Text('Find Agents'),
                ),
              ),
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

  void _addNewPlot() {
    try {
      if (!mounted) return;
      
      showDialog(
        context: context,
        barrierDismissible: true,
        builder: (BuildContext dialogContext) => AlertDialog(
          title: const Text('Add New Plot'),
          content: const Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('This feature will allow you to:'),
              SizedBox(height: 8),
              Text('• Mark new land boundaries on map'),
              Text('• Add plot details and information'),
              Text('• Set crop types and schedules'),
              SizedBox(height: 12),
              Text('Coming soon!', style: TextStyle(fontWeight: FontWeight.bold)),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext);
              },
              child: const Text('OK'),
            ),
          ],
        ),
      );
    } catch (e) {
      print('Error showing dialog: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Feature coming soon!'),
            duration: Duration(seconds: 2),
          ),
        );
      }
    }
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
  final String? soilType;
  final String? address;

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
    this.soilType,
    this.address,
  });

  // Factory constructor to create LandPlot from API data
  factory LandPlot.fromApiData(Map<String, dynamic> data) {
    return LandPlot(
      id: data['id'] ?? 0,
      name: data['land_name'] ?? 'Unknown Land',
      icon: Icons.landscape,
      color: Colors.green,
      position: LatLng(
        double.tryParse(data['latitude'].toString()) ?? 0.0,
        double.tryParse(data['longitude'].toString()) ?? 0.0,
      ),
      size: '${data['land_size'] ?? 0} ha',
      health: 85, // Mock data - should come from API
      waterLevel: 70, // Mock data - should come from API
      soilQuality: 90, // Mock data - should come from API
      pestLevel: 5, // Mock data - should come from API
      soilType: data['soil_type'],
      address: data['address'],
    );
  }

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
