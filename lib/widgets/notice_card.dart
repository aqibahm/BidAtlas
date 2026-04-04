// lib/widgets/notice_card.dart

import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../models/notice.dart';
import '../theme/app_theme.dart';
import '../services/storage_service.dart';

class NoticeCard extends StatefulWidget {
  final Notice notice;
  const NoticeCard({super.key, required this.notice});

  @override
  State<NoticeCard> createState() => _NoticeCardState();
}

class _NoticeCardState extends State<NoticeCard> {
  late StorageService _storageService;
  bool _isFavorite = false;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _initStorage();
  }

  Future<void> _initStorage() async {
    _storageService = await StorageService.getInstance();
    setState(() {
      _isFavorite = _storageService.isFavorite(widget.notice.id);
      _isLoading = false;
    });
  }

  Future<void> _toggleFavorite() async {
    if (_isFavorite) {
      await _storageService.removeFromFavorites(widget.notice.id);
    } else {
      await _storageService.addToFavorites(widget.notice);
    }
    setState(() {
      _isFavorite = !_isFavorite;
    });
  }

  @override
  Widget build(BuildContext context) {
    final sourceColor =
        widget.notice.source == 'World Bank' ? AppTheme.blue : AppTheme.tedBlue;

    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap:        () => _showNoticeDetails(context, widget.notice),
        child: Stack(
          children: [
            Container(
              decoration: BoxDecoration(
                border: Border(left: BorderSide(color: sourceColor, width: 4)),
                borderRadius: BorderRadius.circular(16),
              ),
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(right: 48), // Leave space for favorites icon
                    child: Text(
                      widget.notice.title,
                      style: const TextStyle(
                        fontSize:   16,
                        fontWeight: FontWeight.w600,
                        color:      AppTheme.navy,
                        height:     1.3,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing:    6,
                    runSpacing: 4,
                    children: [
                      _SourceBadge(widget.notice.source, sourceColor),
                      if (widget.notice.type.isNotEmpty)    _TypeBadge(widget.notice.type),
                      if (widget.notice.country.isNotEmpty) _CountryBadge(widget.notice.country),
                      if (widget.notice.deadline.isNotEmpty) _DeadlineBadge(widget.notice),
                    ],
                  ),
                  if (widget.notice.agency.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Row(children: [
                      const Icon(Icons.business, size: 13, color: Colors.grey),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          widget.notice.agency,
                          style: const TextStyle(fontSize: 12, color: Colors.grey),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ]),
                  ],
                  if (widget.notice.description.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Row(children: [
                      const Icon(Icons.description, size: 13, color: Colors.grey),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          widget.notice.description.length > 100
                              ? '${widget.notice.description.substring(0, 100)}...'
                              : widget.notice.description,
                          style: TextStyle(fontSize: 12, color: Colors.grey[700]),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ]),
                  ],
                  if (widget.notice.publicationDate.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Row(children: [
                      const Icon(Icons.event, size: 13, color: Colors.grey),
                      const SizedBox(width: 4),
                      Text(
                        'Published: ${widget.notice.formattedPublicationDate}',
                        style: const TextStyle(fontSize: 12, color: Colors.grey),
                      ),
                    ]),
                  ],
                  if (widget.notice.procedureType.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Row(children: [
                      const Icon(Icons.assignment, size: 13, color: Colors.grey),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          'Procedure: ${widget.notice.procedureType}',
                          style: const TextStyle(fontSize: 12, color: Colors.grey),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ]),
                  ],
                  if (widget.notice.amount.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Row(children: [
                      const Icon(Icons.attach_money, size: 13, color: AppTheme.navy),
                      const SizedBox(width: 4),
                      Text(
                        widget.notice.amount,
                        style: const TextStyle(
                          fontSize:   12,
                          fontWeight: FontWeight.w600,
                          color:      AppTheme.navy,
                        ),
                      ),
                    ]),
                  ],
                  if (widget.notice.contactPoint.isNotEmpty || widget.notice.contactEmail.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Row(children: [
                      const Icon(Icons.contact_mail, size: 13, color: Colors.grey),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          widget.notice.contactPoint.isNotEmpty
                              ? 'Contact: ${widget.notice.contactPoint}'
                              : 'Email: ${widget.notice.contactEmail}',
                          style: const TextStyle(fontSize: 12, color: Colors.grey),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ]),
                  ],
                  if (widget.notice.link.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    GestureDetector(
                      onTap: () => _openLink(widget.notice.link),
                      child: Row(children: [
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
                    ),
                  ],
                ],
              ),
            ),
            // Favorites button
            Positioned(
              top: 8,
              right: 8,
              child: _isLoading
                  ? const SizedBox(
                      width: 32,
                      height: 32,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : IconButton(
                      onPressed: _toggleFavorite,
                      icon: Icon(
                        _isFavorite ? Icons.favorite : Icons.favorite_border,
                        color: _isFavorite ? Colors.red : Colors.grey,
                        size: 20,
                      ),
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(),
                      tooltip: _isFavorite ? 'Remove from favorites' : 'Add to favorites',
                    ),
            ),
          ],
        ),
      ),
    );
  }

  bool _hasIncompleteData(Notice notice) {
    // Check if key fields that should be populated are empty
    return notice.description.isEmpty &&
           notice.agency.isEmpty &&
           notice.procedureType.isEmpty &&
           notice.awardCriteria.isEmpty &&
           notice.contactPoint.isEmpty &&
           notice.contactEmail.isEmpty &&
           notice.amount.isEmpty;
  }

  void _showNoticeDetails(BuildContext context, Notice notice) {
    debugPrint('Modal data for notice: ${notice.title}');
    debugPrint('  description: ${notice.description.length} chars');
    debugPrint('  agency: ${notice.agency}');
    debugPrint('  amount: ${notice.amount}');
    debugPrint('  deadline: ${notice.deadline}');
    debugPrint('  publicationDate: ${notice.publicationDate}');
    debugPrint('  procedureType: ${notice.procedureType}');
    debugPrint('  awardCriteria: ${notice.awardCriteria}');
    debugPrint('  mainActivity: ${notice.mainActivity}');
    debugPrint('  contactPoint: ${notice.contactPoint}');
    debugPrint('  contactEmail: ${notice.contactEmail}');
    debugPrint('  formattedDeadline: ${notice.formattedDeadline}');
    debugPrint('  formattedPublicationDate: ${notice.formattedPublicationDate}');

    final sourceColor = notice.source == 'World Bank' ? AppTheme.blue : AppTheme.tedBlue;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.7,
        maxChildSize: 0.9,
        minChildSize: 0.5,
        builder: (context, scrollController) => Container(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header with source indicator
            Row(
              children: [
                Container(
                  width: 4,
                  height: 40,
                  decoration: BoxDecoration(
                    color: sourceColor,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    notice.title,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.navy,
                      height: 1.3,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Badges
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                _SourceBadge(notice.source, sourceColor),
                if (notice.type.isNotEmpty) _TypeBadge(notice.type),
                if (notice.country.isNotEmpty) _CountryBadge(notice.country),
                if (notice.deadline.isNotEmpty) _DeadlineBadge(notice),
              ],
            ),
            const SizedBox(height: 20),

            // Scrollable content
            Expanded(
              child: SingleChildScrollView(
                controller: scrollController,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Show data completeness warning if needed
                    if (_hasIncompleteData(notice)) ...[
                      Container(
                        padding: const EdgeInsets.all(12),
                        margin: const EdgeInsets.only(bottom: 16),
                        decoration: BoxDecoration(
                          color: Colors.orange[50],
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: Colors.orange[200]!),
                        ),
                        child: Row(
                          children: [
                            Icon(Icons.info_outline, color: Colors.orange[700], size: 20),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'Some details may be limited. This notice was saved before complete information was available.',
                                style: TextStyle(
                                  color: Colors.orange[800],
                                  fontSize: 12,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                    if (notice.agency.isNotEmpty) ...[
                      _DetailRow(
                        icon: Icons.business,
                        label: 'Agency',
                        value: notice.agency,
                      ),
                      const SizedBox(height: 12),
                    ],
                      if (notice.description.isNotEmpty) ...[
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: Colors.grey[50],
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: Colors.grey[200]!),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Icon(Icons.description, size: 20, color: Colors.grey[600]),
                                  const SizedBox(width: 8),
                                  Text(
                                    'Description',
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w600,
                                      color: Colors.grey[700],
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              notice.description.length > 150
                                  ? GestureDetector(
                                      onTap: () => _showFullDescriptionDialog(context, notice),
                                      child: Text(
                                        '${notice.description.substring(0, 150)}...',
                                        style: const TextStyle(
                                          fontSize: 14,
                                          color: AppTheme.navy,
                                          height: 1.5,
                                        ),
                                      ),
                                    )
                                  : Text(
                                      notice.description,
                                      style: const TextStyle(
                                        fontSize: 14,
                                        color: AppTheme.navy,
                                        height: 1.5,
                                      ),
                                    ),
                              if (notice.description.length > 150) ...[
                                const SizedBox(height: 8),
                                Align(
                                  alignment: Alignment.centerRight,
                                  child: TextButton(
                                    onPressed: () => _showFullDescriptionDialog(context, notice),
                                    style: TextButton.styleFrom(
                                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                      minimumSize: Size.zero,
                                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                    ),
                                    child: Text(
                                      'Read More',
                                      style: TextStyle(
                                        fontSize: 14,
                                        color: AppTheme.blue,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),
                      ],
                      if (notice.publicationDate.isNotEmpty) ...[
                        _DetailRow(
                          icon: Icons.event,
                          label: 'Publication Date',
                          value: notice.formattedPublicationDate,
                        ),
                        const SizedBox(height: 12),
                      ],
                      if (notice.procedureType.isNotEmpty) ...[
                        _DetailRow(
                          icon: Icons.assignment,
                          label: 'Procedure Type',
                          value: notice.procedureType,
                        ),
                        const SizedBox(height: 12),
                      ],
                      if (notice.awardCriteria.isNotEmpty) ...[
                        _DetailRow(
                          icon: Icons.star,
                          label: 'Award Criteria',
                          value: notice.awardCriteria,
                        ),
                        const SizedBox(height: 12),
                      ],
                      if (notice.mainActivity.isNotEmpty) ...[
                        _DetailRow(
                          icon: Icons.business_center,
                          label: 'Main Activity',
                          value: notice.mainActivity,
                        ),
                        const SizedBox(height: 12),
                      ],
                      if (notice.contactPoint.isNotEmpty) ...[
                        _DetailRow(
                          icon: Icons.contact_phone,
                          label: 'Contact Point',
                          value: notice.contactPoint,
                        ),
                        const SizedBox(height: 12),
                      ],
                      if (notice.contactEmail.isNotEmpty) ...[
                        _DetailRow(
                          icon: Icons.email,
                          label: 'Contact Email',
                          value: notice.contactEmail,
                          isLink: true,
                        ),
                        const SizedBox(height: 12),
                      ],
                      if (notice.amount.isNotEmpty) ...[
                        _DetailRow(
                          icon: Icons.attach_money,
                          label: 'Amount',
                          value: notice.amount,
                        ),
                        const SizedBox(height: 12),
                      ],
                      if (notice.deadline.isNotEmpty) ...[
                        _DetailRow(
                          icon: Icons.calendar_today,
                          label: 'Deadline',
                          value: notice.formattedDeadline,
                        ),
                        const SizedBox(height: 12),
                      ],
                      if (notice.link.isNotEmpty) ...[
                        _DetailRow(
                          icon: Icons.link,
                          label: 'Source Link',
                          value: notice.link,
                          isLink: true,
                        ),
                      ],
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 20),

              // Action buttons
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.close),
                      label: const Text('Close'),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () {
                        Navigator.pop(context);
                        _openLink(notice.link);
                      },
                      icon: const Icon(Icons.open_in_new),
                      label: const Text('View Notice'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: sourceColor,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showFullDescriptionDialog(BuildContext context, Notice notice) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return Dialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          child: Container(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.of(context).size.height * 0.8,
              maxWidth: MediaQuery.of(context).size.width * 0.9,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Header
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: AppTheme.blue,
                    borderRadius: const BorderRadius.only(
                      topLeft: Radius.circular(20),
                      topRight: Radius.circular(20),
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.description, color: Colors.white, size: 24),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'Full Description',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      IconButton(
                        onPressed: () => Navigator.of(context).pop(),
                        icon: const Icon(Icons.close, color: Colors.white),
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(),
                      ),
                    ],
                  ),
                ),
                // Content
                Flexible(
                  child: Container(
                    padding: const EdgeInsets.all(20),
                    child: SingleChildScrollView(
                      child: Text(
                        notice.description,
                        style: const TextStyle(
                          fontSize: 16,
                          color: AppTheme.navy,
                          height: 1.6,
                        ),
                      ),
                    ),
                  ),
                ),
                // Footer
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.grey[50],
                    borderRadius: const BorderRadius.only(
                      bottomLeft: Radius.circular(20),
                      bottomRight: Radius.circular(20),
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      TextButton(
                        onPressed: () => Navigator.of(context).pop(),
                        child: Text(
                          'Close',
                          style: TextStyle(
                            color: AppTheme.blue,
                            fontSize: 16,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _DetailRow({
    required IconData icon,
    required String label,
    required String value,
    bool isLink = false,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 20, color: Colors.grey[600]),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: Colors.grey[600],
                ),
              ),
              const SizedBox(height: 2),
              Text(
                value,
                style: TextStyle(
                  fontSize: 14,
                  color: isLink ? AppTheme.blue : AppTheme.navy,
                  decoration: isLink ? TextDecoration.underline : null,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Future<void> _openLink(String url) async {
    if (url.isEmpty) return;

    // Ensure URL has proper scheme
    String processedUrl = url;
    if (!url.startsWith('http://') && !url.startsWith('https://')) {
      processedUrl = 'https://$url';
    }

    final uri = Uri.tryParse(processedUrl);
    if (uri == null) return;

    try {
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.platformDefault);
      } else {
        // Fallback: try with external application mode
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      }
    } catch (e) {
      // If both modes fail, try in-app web view as last resort
      try {
        await launchUrl(uri, mode: LaunchMode.inAppWebView);
      } catch (e2) {
        // Silently fail if all methods fail
        debugPrint('Failed to open URL: $processedUrl');
      }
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
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          source == 'World Bank' ? Icons.account_balance : Icons.flag,
          size: 12,
          color: color,
        ),
        const SizedBox(width: 4),
        Text(
          source == 'World Bank' ? 'World Bank' : 'TED Europa',
          style: TextStyle(fontSize: 11, color: color, fontWeight: FontWeight.w500),
        ),
      ],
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
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Icon(Icons.location_on, size: 12, color: Color(0xFF795500)),
        const SizedBox(width: 4),
        Text(country,
            style: const TextStyle(fontSize: 11, color: Color(0xFF795500))),
      ],
    ),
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
    final IconData icon;

    if (notice.isExpired) {
      bg = const Color(0xFFFEE2E2); fg = AppTheme.urgentRed;
      label = notice.formattedDeadline;
      icon = Icons.warning;
    } else if (notice.isUrgent) {
      bg = const Color(0xFFFEE2E2); fg = AppTheme.urgentRed;
      label = '${notice.formattedDeadline} (${days}d)';
      icon = Icons.schedule;
    } else if (notice.isWarning) {
      bg = const Color(0xFFFFF3E0); fg = AppTheme.warnAmber;
      label = '${notice.formattedDeadline} (${days}d)';
      icon = Icons.access_time;
    } else {
      bg = const Color(0xFFE8F5E9); fg = AppTheme.okGreen;
      label = notice.formattedDeadline;
      icon = Icons.check_circle;
    }

    return Container(
      padding:    const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(20)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: fg),
          const SizedBox(width: 4),
          Text(label,
              style: TextStyle(fontSize: 11, color: fg, fontWeight: FontWeight.w500)),
        ],
      ),
    );
  }
}