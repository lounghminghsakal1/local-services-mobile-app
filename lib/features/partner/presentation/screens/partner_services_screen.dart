import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/common.dart';
import '../widgets/services_manager.dart';

class PartnerServicesScreen extends StatelessWidget {
  const PartnerServicesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      appBar: TopBar(title: 'My services', showBack: false),
      body: ServicesManager(
        padding: EdgeInsets.fromLTRB(20, 0, 20, 28),
        header: Padding(
          padding: EdgeInsets.only(bottom: 14),
          child: Text(
            'You get offers only for services that are on.',
            style: TextStyle(fontSize: 14, color: AppColors.muted),
          ),
        ),
      ),
    );
  }
}
