import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class MonthlyRevenueChart extends StatelessWidget {
  final List<QueryDocumentSnapshot> payments;

  const MonthlyRevenueChart({super.key, required this.payments});

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();

    // Calculate monthly revenue for last 6 months
    final monthlyData = <int, double>{};
    for (int i = 5; i >= 0; i--) {
      final month = DateTime(now.year, now.month - i, 1);
      monthlyData[month.month] = 0.0;
    }

    for (var doc in payments) {
      final data = doc.data() as Map<String, dynamic>;
      final amount = (data['amount'] ?? 0).toDouble();
      final paymentDate = (data['paymentDate'] as Timestamp?)?.toDate();

      if (paymentDate != null) {
        final month = paymentDate.month;
        if (monthlyData.containsKey(month)) {
          monthlyData[month] = monthlyData[month]! + amount;
        }
      }
    }

    final currentMonthRevenue = monthlyData[now.month] ?? 0.0;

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
            'Monthly Revenue',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: Colors.black87,
            ),
          ),
          const SizedBox(height: 24),
          SizedBox(
            height: 120,
            child: CustomPaint(
              size: const Size(double.infinity, 120),
              painter: LineChartPainter(monthlyData: monthlyData),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Last 6 months revenue',
                style: TextStyle(
                  color: Colors.grey,
                  fontSize: 13,
                ),
              ),
              Text(
                'Rs. ${currentMonthRevenue.toStringAsFixed(2)}',
                style: const TextStyle(
                  color: Color(0xFF3d8bff),
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class LineChartPainter extends CustomPainter {
  final Map<int, double> monthlyData;

  LineChartPainter({required this.monthlyData});

  @override
  void paint(Canvas canvas, Size size) {
    if (monthlyData.isEmpty) return;

    final maxRevenue = monthlyData.values.reduce((a, b) => a > b ? a : b);
    if (maxRevenue == 0) return;

    final dataPoints = monthlyData.entries.toList();
    final spacing = size.width / (dataPoints.length - 1);

    final points = <Offset>[];
    for (int i = 0; i < dataPoints.length; i++) {
      final x = i * spacing;
      final y =
          size.height - (dataPoints[i].value / maxRevenue * size.height * 0.8);
      points.add(Offset(x, y));
    }

    // Draw gradient area
    final gradientPath = Path();
    gradientPath.moveTo(points.first.dx, points.first.dy);
    for (var point in points) {
      gradientPath.lineTo(point.dx, point.dy);
    }
    gradientPath.lineTo(345, 120);
    gradientPath.lineTo(15, 120);
    gradientPath.close();

    final gradientPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          Color(0x4D3d8bff),
          Color(0x001ecb6b),
        ],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));

    canvas.drawPath(gradientPath, gradientPaint);

    // Draw line
    final linePaint = Paint()
      ..shader = const LinearGradient(
        colors: [Color(0xFF3d8bff), Color(0xFF1ecb6b)],
      ).createShader(Rect.fromLTWH(0, 0, size.width, 120))
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    final linePath = Path();
    linePath.moveTo(points.first.dx, points.first.dy);
    for (var point in points) {
      linePath.lineTo(point.dx, point.dy);
    }

    canvas.drawPath(linePath, linePaint);

    // Draw dots
    final dotPaint = Paint()..color = const Color(0xFF3d8bff);
    for (int i = 0; i < points.length; i++) {
      if (i > 4) {
        dotPaint.color = const Color(0xFF1ecb6b);
      }
      canvas.drawCircle(points[i], 6, dotPaint);
    }

    // Draw month labels
    final textPainter = TextPainter(
      textDirection: TextDirection.ltr,
    );

    final months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec'
    ];

    // Only draw labels for the months we have data for (last 6 months)
    for (int i = 0; i < dataPoints.length; i++) {
      final monthIndex = dataPoints[i].key -
          1; // Convert month number (1-12) to array index (0-11)
      textPainter.text = TextSpan(
        text: months[monthIndex],
        style: const TextStyle(
          color: Color(0xFFb0b6c3),
          fontSize: 12,
        ),
      );
      textPainter.layout();
      textPainter.paint(canvas, Offset(points[i].dx - 12, 105));
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) {
    if (oldDelegate is! LineChartPainter) return true;
    return oldDelegate.monthlyData != monthlyData;
  }
}
