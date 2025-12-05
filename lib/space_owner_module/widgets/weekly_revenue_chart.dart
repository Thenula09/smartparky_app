import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class WeeklyRevenueChart extends StatelessWidget {
  final List<QueryDocumentSnapshot> payments;

  const WeeklyRevenueChart({super.key, required this.payments});

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final startOfWeek = today.subtract(Duration(days: now.weekday - 1));

    // Calculate daily revenue for this week
    final weeklyData = <int, double>{};
    for (int i = 0; i < 7; i++) {
      weeklyData[i] = 0.0;
    }

    for (var doc in payments) {
      final data = doc.data() as Map<String, dynamic>;
      final amount = (data['amount'] ?? 0).toDouble();
      final paymentDate = (data['paymentDate'] as Timestamp?)?.toDate();

      if (paymentDate != null) {
        final paymentDay =
            DateTime(paymentDate.year, paymentDate.month, paymentDate.day);
        final daysDiff = paymentDay.difference(startOfWeek).inDays;

        if (daysDiff >= 0 && daysDiff < 7) {
          weeklyData[daysDiff] = weeklyData[daysDiff]! + amount;
        }
      }
    }

    final totalWeeklyRevenue = weeklyData.values.reduce((a, b) => a + b);
    final maxDailyRevenue = weeklyData.values.reduce((a, b) => a > b ? a : b);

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
            'Weekly Revenue',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: Colors.black87,
            ),
          ),
          const SizedBox(height: 24),
          SizedBox(
            height: 200,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                _buildBar('Mon', weeklyData[0]!, maxDailyRevenue,
                    const Color(0xFF3d8bff)),
                _buildBar('Tue', weeklyData[1]!, maxDailyRevenue,
                    const Color(0xFF667EEA)),
                _buildBar('Wed', weeklyData[2]!, maxDailyRevenue,
                    const Color(0xFF1ecb6b)),
                _buildBar('Thu', weeklyData[3]!, maxDailyRevenue,
                    const Color(0xFF3d8bff)),
                _buildBar('Fri', weeklyData[4]!, maxDailyRevenue,
                    const Color(0xFF10B981)),
                _buildBar('Sat', weeklyData[5]!, maxDailyRevenue,
                    const Color(0xFF667EEA)),
                _buildBar('Sun', weeklyData[6]!, maxDailyRevenue,
                    const Color(0xFF1ecb6b)),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Total Weekly Revenue',
                style: TextStyle(
                  color: Colors.grey,
                  fontSize: 13,
                ),
              ),
              Text(
                'Rs. ${totalWeeklyRevenue.toStringAsFixed(2)}',
                style: const TextStyle(
                  color: Color(0xFF1ecb6b),
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildBar(String day, double value, double maxValue, Color color) {
    final heightPercent = maxValue > 0 ? value / maxValue : 0.0;

    return Column(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        if (value > 0)
          Text(
            'Rs.${value.toInt()}',
            style: const TextStyle(
              color: Color(0xFFb0b6c3),
              fontSize: 10,
              fontWeight: FontWeight.w600,
            ),
          ),
        const SizedBox(height: 8),
        Container(
          width: 32,
          height: value > 0 ? 150 * heightPercent : 10,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                color.withOpacity(0.6),
                color,
              ],
            ),
            borderRadius: const BorderRadius.vertical(top: Radius.circular(8)),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          day,
          style: const TextStyle(
            color: Color(0xFFb0b6c3),
            fontSize: 12,
          ),
        ),
      ],
    );
  }
}
