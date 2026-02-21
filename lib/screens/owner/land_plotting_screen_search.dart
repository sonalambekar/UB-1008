import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import '../../models/user.dart';

class LandPlottingScreenSearch extends StatefulWidget {
  final User user;
  
  const LandPlottingScreenSearch({
    super.key,
    required this.user,
  });

  @override
  State<LandPlottingScreenSearch> createState() => _LandPlottingScreenSearchState();
}

class _LandPlottingScreenSearchState extends State<LandPlottingScreenSearch> {
  final MapController _mapController = MapController();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Map View'),
        backgroundColor: const Color(0xFF4CAF50),
        foregroundColor: Colors.white,
      ),
      body: FlutterMap(
        mapController: _mapController,
        options: MapOptions(
          initialCenter: const LatLng(28.6139, 77.2090),
          initialZoom: 16.0,
          minZoom: 3.0,
          maxZoom: 19.0,
          interactiveFlags: InteractiveFlag.pinchZoom | InteractiveFlag.drag,
        ),
        children: [
          TileLayer(
            urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
            userAgentPackageName: 'krishikarya.app',
            subdomains: const ['a', 'b', 'c'],
            maxZoom: 19,
            errorTileCallback: (tile, error, stackTrace) {
              print('OSM tile error: $error');
            },
          ),
        ],
      ),
    );
  }
}
