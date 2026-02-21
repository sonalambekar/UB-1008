import 'package:flutter/material.dart';
import '../../models/user.dart';
import '../../services/api_service.dart';

class AddLandScreen extends StatefulWidget {
  final User user;
  
  const AddLandScreen({
    super.key,
    required this.user,
  });

  @override
  State<AddLandScreen> createState() => _AddLandScreenState();
}

class _AddLandScreenState extends State<AddLandScreen> {
  final _formKey = GlobalKey<FormState>();
  final _landNameController = TextEditingController();
  final _landSizeController = TextEditingController();
  final _surveyNumberController = TextEditingController();
  final _addressController = TextEditingController();
  
  final List<String> _soilTypes = [
    'Clay Loam',
    'Sandy Loam',
    'Clay',
    'Sandy',
    'Loam',
    'Silt Loam',
    'Peat',
    'Chalk',
    'Silicon',
  ];
  
  String _selectedSoilType = 'Clay Loam';
  bool _isLoading = false;

  @override
  void dispose() {
    _landNameController.dispose();
    _landSizeController.dispose();
    _surveyNumberController.dispose();
    _addressController.dispose();
    super.dispose();
  }

  Future<void> _saveLand() async {
    print('🌱 [ADD LAND] Save land method called');
    print('🌱 [ADD LAND] Form validation: ${_formKey.currentState?.validate()}');
    
    if (!_formKey.currentState!.validate()) {
      print('🌱 [ADD LAND] Form validation failed');
      return;
    }

    print('🌱 [ADD LAND] Form validation passed');
    print('🌱 [ADD LAND] Land name: ${_landNameController.text}');
    print('🌱 [ADD LAND] Survey number: ${_surveyNumberController.text}');
    print('🌱 [ADD LAND] Land size: ${_landSizeController.text}');
    print('🌱 [ADD LAND] Soil type: $_selectedSoilType');
    print('🌱 [ADD LAND] Address: ${_addressController.text}');
    print('🌱 [ADD LAND] User ID: ${widget.user.id}');
    print('🌱 [ADD LAND] User email: ${widget.user.email}');

    setState(() {
      _isLoading = true;
    });

    try {
      final landData = {
        'land_name': _landNameController.text.trim(),
        'survey_number': _surveyNumberController.text.trim(),
        'land_size': double.parse(_landSizeController.text),
        'soil_type': _selectedSoilType,
        'address': _addressController.text.trim(),
        'owner_id': widget.user.id,
      };

      print('🌱 [ADD LAND] Prepared land data: $landData');
      print('🌱 [ADD LAND] Calling ApiService.addLand...');

      final response = await ApiService.addLand(landData);

      print('🌱 [ADD LAND] API response received: $response');
      print('🌱 [ADD LAND] Response success: ${response['success']}');
      print('🌱 [ADD LAND] Response message: ${response['message']}');

      if (response['success']) {
        if (mounted) {
          print('🌱 [ADD LAND] Success - showing success snackbar');
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(response['message']),
              backgroundColor: Colors.green,
            ),
          );
          print('🌱 [ADD LAND] Navigating back...');
          Navigator.pop(context);
        }
      } else {
        if (mounted) {
          print('🌱 [ADD LAND] API returned error - showing error snackbar');
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(response['message']),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    } catch (e) {
      print('🌱 [ADD LAND] Exception caught: $e');
      print('🌱 [ADD LAND] Exception type: ${e.runtimeType}');
      print('🌱 [ADD LAND] Exception stack trace: ${StackTrace.current}');
      
      if (mounted) {
        print('🌱 [ADD LAND] Showing error snackbar to user');
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to save land: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        print('🌱 [ADD LAND] Finally block - setting loading to false');
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Add Land'),
        backgroundColor: const Color(0xFF4CAF50),
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Land Details',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 16),
                      
                      TextFormField(
                        controller: _landNameController,
                        decoration: const InputDecoration(
                          labelText: 'Land Name',
                          prefixIcon: Icon(Icons.landscape),
                          border: OutlineInputBorder(),
                        ),
                        validator: (value) {
                          print('🌱 [ADD LAND] Validating land name: "$value"');
                          if (value == null || value.isEmpty) {
                            print('🌱 [ADD LAND] Land name validation failed: empty');
                            return 'Please enter land name';
                          }
                          print('🌱 [ADD LAND] Land name validation passed');
                          return null;
                        },
                      ),
                      const SizedBox(height: 16),
                      
                      TextFormField(
                        controller: _surveyNumberController,
                        decoration: const InputDecoration(
                          labelText: 'Survey Number',
                          prefixIcon: Icon(Icons.pin),
                          border: OutlineInputBorder(),
                          helperText: 'Enter the official survey number of your land',
                        ),
                        validator: (value) {
                          print('🌱 [ADD LAND] Validating survey number: "$value"');
                          if (value == null || value.isEmpty) {
                            print('🌱 [ADD LAND] Survey number validation failed: empty');
                            return 'Please enter survey number';
                          }
                          print('🌱 [ADD LAND] Survey number validation passed');
                          return null;
                        },
                      ),
                      const SizedBox(height: 16),
                      
                      TextFormField(
                        controller: _landSizeController,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Land Size (hectares)',
                          prefixIcon: Icon(Icons.straighten),
                          border: OutlineInputBorder(),
                          suffixText: 'ha',
                        ),
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return 'Please enter land size';
                          }
                          if (double.tryParse(value) == null || double.parse(value) <= 0) {
                            return 'Please enter a valid land size';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 16),
                      
                      DropdownButtonFormField<String>(
                        value: _selectedSoilType,
                        decoration: const InputDecoration(
                          labelText: 'Soil Type',
                          prefixIcon: Icon(Icons.grass),
                          border: OutlineInputBorder(),
                        ),
                        items: _soilTypes.map((soil) {
                          return DropdownMenuItem(
                            value: soil,
                            child: Text(soil),
                          );
                        }).toList(),
                        onChanged: (value) {
                          setState(() {
                            _selectedSoilType = value!;
                          });
                        },
                      ),
                      const SizedBox(height: 16),
                      
                      TextFormField(
                        controller: _addressController,
                        maxLines: 3,
                        decoration: const InputDecoration(
                          labelText: 'Address',
                          prefixIcon: Icon(Icons.location_on),
                          border: OutlineInputBorder(),
                        ),
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return 'Please enter land address';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 24),
                      
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: _isLoading ? null : () {
                            print('🌱 [ADD LAND] Save button pressed');
                            print('🌱 [ADD LAND] Loading state: $_isLoading');
                            _saveLand();
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.green,
                            padding: const EdgeInsets.symmetric(vertical: 16),
                          ),
                          child: _isLoading
                              ? const CircularProgressIndicator(
                                  color: Colors.white,
                                  strokeWidth: 2,
                                )
                              : const Text(
                                  'Save Land',
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
