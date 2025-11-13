import 'package:flutter/material.dart';

import 'package:tr_cate_ecd_academy/features/auth/view/login_screen.dart';
import 'package:tr_cate_ecd_academy/theme/colors.dart';
import 'package:tr_cate_ecd_academy/features/plans/view/plan_selection_screen.dart';

class OnboardingScreen extends StatelessWidget {
  const OnboardingScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Cate ECD Academy, where learning is fun for our kids! 👋',
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: AppColors.midnightBlue,
                        ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Jump straight into lessons or explore plans tailored for your child.',
                    style: Theme.of(context).textTheme.bodyLarge,
                  ),
                ],
              ),
              Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    ElevatedButton(
                      onPressed: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const LoginScreen(),
                          ),
                        );
                      },
                      child: const Text('Sign In & View Lessons'),
                    ),
                    const SizedBox(height: 12),
                    TextButton(
                  onPressed: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => const PlanSelectionScreen(),
                      ),
                    );
                  },
                      child: const Text('Browse Plans'),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
