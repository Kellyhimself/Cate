import 'package:flutter/material.dart';

import 'package:tr_cate_ecd_academy/features/auth/view/login_screen.dart';
import 'package:tr_cate_ecd_academy/theme/colors.dart';

class PlanOption {
  PlanOption({
    required this.title,
    required this.description,
    required this.ageRange,
    required this.planId,
    required this.priceLabel,
  });

  final String title;
  final String description;
  final String ageRange;
  final String planId;
  final String priceLabel;
}

final List<PlanOption> planOptions = [
  PlanOption(
    title: 'Playgroup',
    description:
        'Saturday physical sessions with hands-on play and parent involvement.',
    ageRange: '2-3 years',
    planId: 'playgroup_physical',
    priceLabel: 'KES 2,500 per session',
  ),
  PlanOption(
    title: 'PP1 Digital',
    description:
        '70% digital classes with optional holiday physical meetups.',
    ageRange: '4 years',
    planId: 'pp1_digital',
    priceLabel: 'KES 500 per month',
  ),
  PlanOption(
    title: 'PP2 Digital',
    description:
        'Live digital classes Monday-Friday and weekend revision.',
    ageRange: '5-6 years',
    planId: 'pp2_digital',
    priceLabel: 'KES 600 per month',
  ),
  PlanOption(
    title: 'Bundle',
    description: 'Digital classes plus one physical session per month.',
    ageRange: '4-6 years',
    planId: 'bundle',
    priceLabel: 'KES 3,000 per month',
  ),
];

class PlanSelectionScreen extends StatelessWidget {
  const PlanSelectionScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Choose a Plan'),
      ),
      body: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: planOptions.length,
        itemBuilder: (_, index) {
          final plan = planOptions[index];
          return Card(
            color: AppColors.sunshineYellow.withOpacity(0.2),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            margin: const EdgeInsets.only(bottom: 16),
            child: ListTile(
              title: Text(plan.title, style: const TextStyle(fontWeight: FontWeight.bold)),
              subtitle: Padding(
                padding: const EdgeInsets.only(top: 8.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(plan.description),
                    const SizedBox(height: 8),
                    Text('Age: ${plan.ageRange}'),
                    Text(plan.priceLabel),
                  ],
                ),
              ),
              trailing: const Icon(Icons.arrow_forward_ios),
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => LoginScreen(selectedPlanId: plan.planId),
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }
}
