// lib/widgets/notice_card.dart

import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../models/notice.dart';
import '../theme/app_theme.dart';

class NoticeCard extends StatelessWidget {
  final Notice notice;
  const NoticeCard({super.key, required this.notice});

  @override
  Widget build(BuildContext context) {
    final sourceColor =
        notice.source == 'World Bank' ? AppTheme.blue : AppTheme.tedBlue;

    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap:        () => _openLink(notice.link),
        child: Container(
          decoration: BoxDecoration(
            border: Border(left: BorderSide(color: sourceColor, width: 4)),
            borderRadius: BorderRadius.circular(12),
          ),
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                notice.title,
                style: const TextStyle(
                  fontSize:   14,
                  fontWeight: FontWeight.w600,
                  color:      AppTheme.navy,
                  height:     1.4,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing:    6,
                runSpacing: 4,
                children: [
                  _SourceBadge(notice.source, sourceColor),
                  if (notice.type.isNotEmpty)    _TypeBadge(notice.type),
                  if (notice.country.isNotEmpty) _CountryBadge(notice.country),
                  if (notice.deadline.isNotEmpty) _DeadlineBadge(notice),
                ],
              ),
              if (notice.agency.isNotEmpty) ...[
                const SizedBox(height: 8),
                Row(children: [
                  const Icon(Icons.business, size: 13, color: Colors.grey),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      notice.agency,
                      style: const TextStyle(fontSize: 12, color: Colors.grey),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ]),
              ],
              if (notice.amount.isNotEmpty) ...[
                const SizedBox(height: 4),
                Row(children: [
                  const Icon(Icons.attach_money, size: 13, color: AppTheme.navy),
                  const SizedBox(width: 4),
                  Text(
                    notice.amount,
                    style: const TextStyle(
                      fontSize:   12,
                      fontWeight: FontWeight.w600,
                      color:      AppTheme.navy,
                    ),
                  ),
                ]),
              ],
              if (notice.link.isNotEmpty) ...[
                const SizedBox(height: 8),
                Row(children: [
                  const Icon(Icons.open_in_new, size: 12, color: AppTheme.blue),
                  const SizedBox(width: 4),
                  Text(
                    'View notice →',
                    style: TextStyle(
                      fontSize:   12,
                      color:      AppTheme.blue,
                      decoration: TextDecoration.underline,
                    ),
                  ),
                ]),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _openLink(String url) async {
    if (url.isEmpty) return;
    final uri = Uri.tryParse(url);
    if (uri == null) return;
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }
}

class _SourceBadge extends StatelessWidget {
  final String source;
  final Color  color;
  const _SourceBadge(this.source, this.color);

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
    decoration: BoxDecoration(
      color:        color.withOpacity(0.1),
      borderRadius: BorderRadius.circular(20),
      border:       Border.all(color: color.withOpacity(0.3)),
    ),
    child: Text(
      source == 'World Bank' ? '🌍 World Bank' : '🇪🇺 TED Europa',
      style: TextStyle(fontSize: 11, color: color, fontWeight: FontWeight.w500),
    ),
  );
}

class _TypeBadge extends StatelessWidget {
  final String type;
  const _TypeBadge(this.type);

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
    decoration: BoxDecoration(
      color:        const Color(0xFFF0F7EE),
      borderRadius: BorderRadius.circular(20),
    ),
    child: Text(type,
        style: const TextStyle(fontSize: 11, color: AppTheme.wbGreen)),
  );
}

class _CountryBadge extends StatelessWidget {
  final String country;
  const _CountryBadge(this.country);

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
    decoration: BoxDecoration(
      color:        const Color(0xFFFFF8E1),
      borderRadius: BorderRadius.circular(20),
    ),
    child: Text('🌍 $country',
        style: const TextStyle(fontSize: 11, color: Color(0xFF795500))),
  );
}

class _DeadlineBadge extends StatelessWidget {
  final Notice notice;
  const _DeadlineBadge(this.notice);

  @override
  Widget build(BuildContext context) {
    final days = notice.daysUntilDeadline;
    final Color bg;
    final Color fg;
    final String label;

    if (notice.isExpired) {
      bg = const Color(0xFFFEE2E2); fg = AppTheme.urgentRed;
      label = '⚠ Expired';
    } else if (notice.isUrgent) {
      bg = const Color(0xFFFEE2E2); fg = AppTheme.urgentRed;
      label = '🔴 ${notice.deadline} (${days}d)';
    } else if (notice.isWarning) {
      bg = const Color(0xFFFFF3E0); fg = AppTheme.warnAmber;
      label = '🟡 ${notice.deadline} (${days}d)';
    } else {
      bg = const Color(0xFFE8F5E9); fg = AppTheme.okGreen;
      label = '🟢 ${notice.deadline}';
    }

    return Container(
      padding:    const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(20)),
      child:      Text(label,
          style: TextStyle(fontSize: 11, color: fg, fontWeight: FontWeight.w500)),
    );
  }
}