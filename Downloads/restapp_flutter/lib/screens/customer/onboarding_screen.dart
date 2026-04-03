import 'package:flutter/material.dart';

class OnboardingScreen extends StatelessWidget {
  final void Function(BuildContext context) onContinue;

  const OnboardingScreen({super.key, required this.onContinue});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFF5E3C22), Color(0xFF9C6B42), Color(0xFFC18A5B)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Spacer(),
                Container(
                  height: 220,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(32),
                    gradient: const LinearGradient(
                      colors: [Color(0xFFF6EDE4), Color(0xFFE8D4C0)],
                    ),
                  ),
                  child: const Center(
                    child: Icon(Icons.table_restaurant, size: 80, color: Color(0xFF7D5331)),
                  ),
                ),
                const SizedBox(height: 40),
                const Text(
                  'Smart dining starts here',
                  style: TextStyle(color: Colors.white, fontSize: 34, fontWeight: FontWeight.w800, height: 1.1),
                ),
                const SizedBox(height: 12),
                Text(
                  'Book tables, discover top restaurants, and enjoy a modern dining experience in one app.',
                  style: Theme.of(context).textTheme.bodyLarge?.copyWith(color: Colors.white.withValues(alpha: 0.9)),
                ),
                const SizedBox(height: 20),
                Wrap(
                  spacing: 8,
                  children: const [
                    Chip(label: Text('Booking')),
                    Chip(label: Text('Restaurants')),
                    Chip(label: Text('Admin Dashboard')),
                  ],
                ),
                const Spacer(),
                ElevatedButton(
                  onPressed: () => onContinue(context),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: const Color(0xFF7D5331),
                  ),
                  child: const Text('Get Started'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
