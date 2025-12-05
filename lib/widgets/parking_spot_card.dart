import 'package:flutter/material.dart';
import '../models/parking_spot.dart';

class ParkingSpotCard extends StatelessWidget {
  final ParkingSpot spot;
  
  const ParkingSpotCard({super.key, required this.spot});

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 2,
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        leading: Container(
          width: 50,
          height: 50,
          decoration: BoxDecoration(
            color: spot.isOccupied ? Colors.red.shade100 : Colors.green.shade100,
            shape: BoxShape.circle,
            border: Border.all(
              color: spot.isOccupied ? Colors.red : Colors.green,
              width: 2,
            ),
          ),
          child: Icon(
            spot.isOccupied ? Icons.local_parking : Icons.local_parking_outlined,
            color: spot.isOccupied ? Colors.red : Colors.green,
            size: 24,
          ),
        ),
        title: Text(
          spot.name,
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 16,
          ),
        ),
        subtitle: Text(spot.location),
        trailing: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: spot.isOccupied ? Colors.red.shade50 : Colors.green.shade50,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: spot.isOccupied ? Colors.red : Colors.green,
            ),
          ),
          child: Text(
            spot.isOccupied ? "Occupied" : "Available",
            style: TextStyle(
              color: spot.isOccupied ? Colors.red : Colors.green,
              fontWeight: FontWeight.bold,
              fontSize: 12,
            ),
          ),
        ),
      ),
    );
  }
}