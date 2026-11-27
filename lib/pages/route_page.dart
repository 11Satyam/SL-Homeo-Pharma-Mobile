import 'package:flutter/material.dart';
import '../core/responsive.dart';
import '../core/theme.dart';

class RoutePage extends StatelessWidget {
  const RoutePage({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('My Route')),
    body: ListView(
      padding: centeredPadding(
        MediaQuery.sizeOf(context).width,
        maxWidth: Breakpoints.content,
        top: 16,
        bottom: 16,
      ),
      children: [
        Container(
          height: 210,
          decoration: BoxDecoration(
            color: const Color(0xFFE1F0E5),
            borderRadius: BorderRadius.circular(16),
          ),
          child: const Center(
            child: Icon(Icons.map_outlined, size: 85, color: AppColors.primary),
          ),
        ),
        const SizedBox(height: 12),
        const Text(
          'Today\'s Visits',
          style: TextStyle(fontWeight: FontWeight.w800, fontSize: 20),
        ),
        const Card(
          elevation: 0,
          child: ListTile(
            leading: Icon(Icons.location_on, color: AppColors.primary),
            title: Text('Maa Medical Store'),
            subtitle: Text('10:00 AM • Visited'),
            trailing: Icon(Icons.check_circle, color: AppColors.primary),
          ),
        ),
        const Card(
          elevation: 0,
          child: ListTile(
            leading: Icon(Icons.location_on, color: AppColors.textSecondary),
            title: Text('Sharma Medical'),
            subtitle: Text('11:30 AM • Pending'),
            trailing: Icon(Icons.chevron_right),
          ),
        ),
        const Card(
          elevation: 0,
          child: ListTile(
            leading: Icon(Icons.location_on, color: AppColors.textSecondary),
            title: Text('City Pharma'),
            subtitle: Text('01:00 PM • Pending'),
            trailing: Icon(Icons.chevron_right),
          ),
        ),
        const SizedBox(height: 10),
        const Text(
          'Map and navigation integration required for live route tracking.',
          style: TextStyle(color: AppColors.textSecondary),
        ),
      ],
    ),
  );
}
