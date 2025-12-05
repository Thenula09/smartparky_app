import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'dart:math' as math;

class CategoryPieChart extends StatelessWidget {
  final List<QueryDocumentSnapshot> payments;

  const CategoryPieChart({super.key, required this.payments});

  @override
  Widget build(BuildContext context) {
    // Calculate revenue by vehicle type
    final categoryData = <String, double>{
      'bike': 0.0,
      'car': 0.0,
      'bus': 0.0,
      'threeWheel': 0.0,
      'lorry': 0.0,
    };

    double totalRevenue = 0.0;

    for (var doc in payments) {
      final data = doc.data() as Map<String, dynamic>;
      final amount = (data['amount'] ?? 0).toDouble();
      final vehicleType = (data['vehicleType'] ?? '').toString().toLowerCase();

      totalRevenue += amount;

      if (categoryData.containsKey(vehicleType)) {
        categoryData[vehicleType] = categoryData[vehicleType]! + amount;
      }
    }

    // Calculate percentages
    final categoryPercentages = categoryData.map(
      (key, value) => MapEntry(
        key,
        totalRevenue > 0 ? (value / totalRevenue * 100) : 0.0,
      ),
    );

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 15,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Revenue by Vehicle Type',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: Colors.black87,
            ),
          ),
          const SizedBox(height: 24),
          Center(
            child: SizedBox(
              width: 170,
              height: 170,
              child: CustomPaint(
                painter: PieChartPainter(categoryData: categoryData),
                child: Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        'Rs.${totalRevenue.toInt()}',
                        style: const TextStyle(
                          color: Colors.black87,
                          fontSize: 24,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'Total',
                        style: TextStyle(
                          color: Colors.grey,
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 24),
          _buildLegendItem(
            '🏍️ Bike',
            '${categoryPercentages['bike']!.toStringAsFixed(1)}%',
            const Color(0xFF3d8bff),
            categoryData['bike']!,
          ),
          const SizedBox(height: 12),
          _buildLegendItem(
            '🚗 Car',
            '${categoryPercentages['car']!.toStringAsFixed(1)}%',
            const Color(0xFF10B981),
            categoryData['car']!,
          ),
          const SizedBox(height: 12),
          _buildLegendItem(
            '🚌 Bus',
            '${categoryPercentages['bus']!.toStringAsFixed(1)}%',
            const Color(0xFFFFB340),
            categoryData['bus']!,
          ),
          const SizedBox(height: 12),
          _buildLegendItem(
            '🛺 Three Wheel',
            '${categoryPercentages['threeWheel']!.toStringAsFixed(1)}%',
            const Color(0xFF667EEA),
            categoryData['threeWheel']!,
          ),
          const SizedBox(height: 12),
          _buildLegendItem(
            '🚛 Lorry',
            '${categoryPercentages['lorry']!.toStringAsFixed(1)}%',
            const Color(0xFFff6a3d),
            categoryData['lorry']!,
          ),
        ],
      ),
    );
  }

  Widget _buildLegendItem(
      String label, String percentage, Color color, double amount) {
    return Row(
      children: [
        Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(
                  color: Colors.black87,
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                ),
              ),
              Text(
                'Rs. ${amount.toStringAsFixed(2)}',
                style: TextStyle(
                  color: Colors.grey.shade600,
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ),
        Text(
          percentage,
          style: TextStyle(
            color: color,
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

class PieChartPainter extends CustomPainter {
  final Map<String, double> categoryData;

  PieChartPainter({required this.categoryData});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2;

    // Background circle
    final bgPaint = Paint()
      ..color = Colors.grey.withOpacity(0.2)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 14;

    canvas.drawCircle(center, radius - 7, bgPaint);

    final totalRevenue = categoryData.values.reduce((a, b) => a + b);
    if (totalRevenue == 0) return;

    // Data segments with colors
    final colors = {
      'bike': const Color(0xFF3d8bff),
      'car': const Color(0xFF10B981),
      'bus': const Color(0xFFFFB340),
      'threeWheel': const Color(0xFF667EEA),
      'lorry': const Color(0xFFff6a3d),
    };

    double startAngle = -math.pi / 2;

    categoryData.forEach((type, amount) {
      if (amount > 0) {
        final percent = amount / totalRevenue;
        final sweepAngle = 2 * math.pi * percent;
        final paint = Paint()
          ..color = colors[type] ?? Colors.grey
          ..style = PaintingStyle.stroke
          ..strokeWidth = 14
          ..strokeCap = StrokeCap.round;

        canvas.drawArc(
          Rect.fromCircle(center: center, radius: radius - 7),
          startAngle,
          sweepAngle,
          false,
          paint,
        );

        startAngle += sweepAngle;
      }
    });
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) {
    if (oldDelegate is! PieChartPainter) return true;
    return oldDelegate.categoryData != categoryData;
  }
}
