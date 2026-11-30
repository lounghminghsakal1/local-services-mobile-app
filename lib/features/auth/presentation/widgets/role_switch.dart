import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../domain/entities/app_user.dart';

/// Customer / Partner toggle at the top of login and signup.
class RoleSwitch extends StatelessWidget {
  const RoleSwitch({
    super.key,
    required this.value,
    required this.onChanged,
    this.enabled = true,
    this.compact = false,
  });

  final UserRole value;
  final ValueChanged<UserRole> onChanged;
  final bool enabled;

  /// Single-line labels ("I need help" / "I'm a partner"), used on signup.
  final bool compact;

  @override
  Widget build(BuildContext context) {
    Widget option(UserRole role, IconData icon, String title, String subtitle) {
      final selected = role == value;
      return Expanded(
        child: Semantics(
          button: true,
          selected: selected,
          label: compact ? title : '$title, $subtitle',
          excludeSemantics: true,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: enabled ? () => onChanged(role) : null,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              constraints: BoxConstraints(minHeight: compact ? 46 : 64),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: selected ? Colors.white : Colors.transparent,
                borderRadius: BorderRadius.circular(compact ? 12 : 14),
                boxShadow: selected
                    ? [
                        BoxShadow(
                          color: AppColors.ink.withValues(alpha: 0.08),
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        ),
                      ]
                    : null,
              ),
              child: compact
                  ? Center(
                      child: Text(
                        title,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: selected ? AppColors.ink : AppColors.muted,
                        ),
                      ),
                    )
                  : Row(
                      children: [
                        Icon(icon, size: 22, color: selected ? AppColors.iris : AppColors.muted),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                title,
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                  color: selected ? AppColors.ink : AppColors.muted,
                                ),
                              ),
                              Text(subtitle, style: const TextStyle(fontSize: 12, color: AppColors.muted)),
                            ],
                          ),
                        ),
                      ],
                    ),
            ),
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(5),
      decoration: BoxDecoration(color: AppColors.fog, borderRadius: BorderRadius.circular(compact ? 16 : 18)),
      child: Row(
        children: [
          option(UserRole.customer, Icons.home_outlined, compact ? 'I need help' : 'Customer', 'Book services'),
          const SizedBox(width: 5),
          option(
            UserRole.partner,
            Icons.handyman_outlined,
            compact ? "I'm a partner" : 'Partner',
            'Get jobs',
          ),
        ],
      ),
    );
  }
}
