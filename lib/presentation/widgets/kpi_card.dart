import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';

/// One KPI tile from the POS report dashboard design.
class KpiCard extends StatelessWidget {
  const KpiCard({
    super.key,
    required this.title,
    required this.value,
    required this.icon,
    this.percent,
    this.compareLabel = 'مقارنة بالأمس',
    this.tone = GctColors.blue,
  });

  final String title;
  final String value;
  final IconData icon;
  final String? percent;
  final String compareLabel;
  final Color tone;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF101827) : GctColors.cardBg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isDark ? const Color(0xFF1E293B) : GctColors.line,
        ),
      ),
      child: Row(
        textDirection: TextDirection.rtl,
        children: [
          Expanded(
            child: Column(
              // In RTL, "start" is the RIGHT edge — keep all card text on the right.
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: isDark ? Colors.white70 : GctColors.ink,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  value,
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: isDark ? Colors.white : GctColors.ink,
                  ),
                ),
                if (percent != null) ...[
                  const SizedBox(height: 4),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        percent!,
                        style: const TextStyle(
                          fontSize: 11,
                          color: GctColors.green,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(width: 4),
                      Text(
                        compareLabel,
                        style: const TextStyle(fontSize: 10, color: GctColors.muted),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 12),
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              color: isDark ? GctColors.navySoft : GctColors.blueLight,
            ),
            child: Icon(icon, color: isDark ? Colors.white : tone),
          ),
        ],
      ),
    );
  }
}
