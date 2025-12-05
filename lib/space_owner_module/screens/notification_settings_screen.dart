import 'package:flutter/material.dart';

class NotificationSettingsScreen extends StatefulWidget {
  const NotificationSettingsScreen({super.key});

  @override
  State<NotificationSettingsScreen> createState() =>
      _NotificationSettingsScreenState();
}

class _NotificationSettingsScreenState
    extends State<NotificationSettingsScreen> {
  bool pushNotifications = true;
  bool emailNotifications = false;
  bool smsNotifications = true;
  bool bookingAlerts = true;
  bool paymentAlerts = true;
  bool promotionalAlerts = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text('Notification Settings'),
        backgroundColor: const Color(0xFF11998E),
        foregroundColor: Colors.white,
      ),
      body: Container(
        color: Colors.white,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            const Text(
              'Notification Channels',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Color(0xFF11998E),
              ),
            ),
            const SizedBox(height: 16),
            _buildSwitchTile(
              'Push Notifications',
              'Receive notifications on your device',
              Icons.notifications_active,
              pushNotifications,
              (value) => setState(() => pushNotifications = value),
            ),
            _buildSwitchTile(
              'Email Notifications',
              'Receive updates via email',
              Icons.email,
              emailNotifications,
              (value) => setState(() => emailNotifications = value),
            ),
            _buildSwitchTile(
              'SMS Notifications',
              'Receive SMS alerts',
              Icons.sms,
              smsNotifications,
              (value) => setState(() => smsNotifications = value),
            ),
            const SizedBox(height: 24),
            const Text(
              'Alert Types',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Color(0xFF11998E),
              ),
            ),
            const SizedBox(height: 16),
            _buildSwitchTile(
              'Booking Alerts',
              'Get notified of new bookings',
              Icons.event_available,
              bookingAlerts,
              (value) => setState(() => bookingAlerts = value),
            ),
            _buildSwitchTile(
              'Payment Alerts',
              'Receive payment confirmations',
              Icons.payment,
              paymentAlerts,
              (value) => setState(() => paymentAlerts = value),
            ),
            _buildSwitchTile(
              'Promotional Alerts',
              'Special offers and updates',
              Icons.local_offer,
              promotionalAlerts,
              (value) => setState(() => promotionalAlerts = value),
            ),
            const SizedBox(height: 30),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                onPressed: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Notification settings saved!'),
                      backgroundColor: Color(0xFF11998E),
                    ),
                  );
                  Navigator.pop(context);
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF11998E),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: const Text(
                  'Save Settings',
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
    );
  }

  Widget _buildSwitchTile(
    String title,
    String subtitle,
    IconData icon,
    bool value,
    ValueChanged<bool> onChanged,
  ) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.grey.shade50,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: SwitchListTile(
        value: value,
        onChanged: onChanged,
        activeColor: const Color(0xFF11998E),
        title: Row(
          children: [
            Icon(icon, color: const Color(0xFF11998E), size: 20),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                title,
                style: const TextStyle(
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(left: 32),
          child: Text(
            subtitle,
            style: TextStyle(
              fontSize: 12,
              color: Colors.grey.shade600,
            ),
          ),
        ),
      ),
    );
  }
}
