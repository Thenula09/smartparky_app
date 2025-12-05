import 'package:flutter/material.dart';

class VehicleTypeSelector extends StatefulWidget {
  final Function(String) onVehicleTypeSelected;
  final String? initialValue;

  const VehicleTypeSelector({
    Key? key,
    required this.onVehicleTypeSelected,
    this.initialValue,
  }) : super(key: key);

  @override
  State<VehicleTypeSelector> createState() => _VehicleTypeSelectorState();
}

class _VehicleTypeSelectorState extends State<VehicleTypeSelector> {
  String? _selectedVehicleType;

  final List<Map<String, dynamic>> vehicleTypes = [
    {
      'type': 'car',
      'icon': Icons.directions_car,
      'label': 'Car',
      'color': Colors.blue,
    },
    {
      'type': 'bike',
      'icon': Icons.motorcycle,
      'label': 'Bike',
      'color': Colors.green,
    },
    {
      'type': 'bus',
      'icon': Icons.directions_bus,
      'label': 'Bus',
      'color': Colors.orange,
    },
    {
      'type': 'truck',
      'icon': Icons.local_shipping,
      'label': 'Truck',
      'color': Colors.red,
    },
    {
      'type': 'van',
      'icon': Icons.airport_shuttle,
      'label': 'Van',
      'color': Colors.purple,
    },
  ];

  @override
  void initState() {
    super.initState();
    _selectedVehicleType = widget.initialValue;
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Select Vehicle Type',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: vehicleTypes.map((vehicle) {
            bool isSelected = _selectedVehicleType == vehicle['type'];
            return GestureDetector(
              onTap: () {
                setState(() {
                  _selectedVehicleType = vehicle['type'];
                });
                widget.onVehicleTypeSelected(vehicle['type']);
              },
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                decoration: BoxDecoration(
                  color: isSelected 
                      ? (vehicle['color'] as Color).withOpacity(0.2)
                      : Colors.grey.shade100,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: isSelected ? vehicle['color'] as Color : Colors.grey.shade300,
                    width: isSelected ? 2 : 1,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      vehicle['icon'],
                      color: vehicle['color'],
                      size: 20,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      vehicle['label'],
                      style: TextStyle(
                        fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                        color: vehicle['color'],
                      ),
                    ),
                  ],
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }
}