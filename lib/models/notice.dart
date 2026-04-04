// lib/models/notice.dart

import 'package:flutter/foundation.dart';

class Notice {
  final String id;
  final String title;
  final String source;
  final String type;
  final String country;
  final String agency;
  final String deadline;
  final String amount;
  final String link;
  final String keyword;
  final String description;
  final String publicationDate;
  final String procedureType;
  final String awardCriteria;
  final String contactPoint;
  final String contactEmail;
  final String mainActivity;

  const Notice({
    required this.id,
    required this.title,
    required this.source,
    required this.type,
    required this.country,
    required this.agency,
    required this.deadline,
    required this.amount,
    required this.link,
    required this.keyword,
    this.description = '',
    this.publicationDate = '',
    this.procedureType = '',
    this.awardCriteria = '',
    this.contactPoint = '',
    this.contactEmail = '',
    this.mainActivity = '',
  });

  int? get daysUntilDeadline {
    if (deadline.isEmpty) return null;
    try {
      return DateTime.parse(deadline).difference(DateTime.now()).inDays;
    } catch (_) {
      return null;
    }
  }

  bool get isExpired {
    final d = daysUntilDeadline;
    return d != null && d < 0;
  }

  bool get isUrgent {
    final d = daysUntilDeadline;
    return d != null && d >= 0 && d <= 7;
  }

  bool get isWarning {
    final d = daysUntilDeadline;
    return d != null && d > 7 && d <= 14;
  }

  String get formattedDeadline {
    if (deadline.isEmpty) return '';
    try {
      // Assume deadline is in yyyy-mm-dd format
      final parts = deadline.split('-');
      if (parts.length == 3) {
        return '${parts[2]}-${parts[1]}-${parts[0]}'; // dd-mm-yyyy
      }
      return deadline; // fallback to original format
    } catch (_) {
      return deadline; // fallback to original format
    }
  }

  String get formattedPublicationDate {
    if (publicationDate.isEmpty) return '';
    try {
      // Assume publication date is in yyyy-mm-dd format
      final parts = publicationDate.split('-');
      if (parts.length == 3) {
        return '${parts[2]}-${parts[1]}-${parts[0]}'; // dd-mm-yyyy
      }
      return publicationDate; // fallback to original format
    } catch (_) {
      return publicationDate; // fallback to original format
    }
  }

  factory Notice.fromWorldBank(Map<String, dynamic> n, String keyword) {
    final nid  = (n['id'] as String? ?? '');
    final link = n['url'] as String? ??
        (nid.isNotEmpty
            ? 'http://projects.worldbank.org/en/projects-operations/procurement-detail/$nid'
            : '');

    String amount = '';
    final possibleFields = ['contr_amt', 'totalAmt', 'contract_amount', 'estimated_value', 'value', 'amount'];
    for (final field in possibleFields) {
      final raw = n[field];
      if (raw != null && raw.toString().isNotEmpty) {
        try {
          amount = 'USD ${_fmt(double.parse(raw.toString()))}';
          break;
        } catch (_) {}
      }
    }

    // Debug: Log available fields for amount
    if (amount.isEmpty) {
      debugPrint('WB notice fields: ${n.keys.where((k) => k.toString().toLowerCase().contains('amt') || k.toString().toLowerCase().contains('value') || k.toString().toLowerCase().contains('cost')).toList()}');
      debugPrint('WB amount-related values: ${n.entries.where((e) => e.key.toString().toLowerCase().contains('amt') || e.key.toString().toLowerCase().contains('value') || e.key.toString().toLowerCase().contains('cost')).map((e) => '${e.key}: ${e.value}').toList()}');
    }

    // Extract description from notice_text (HTML content)
    String description = '';
    final noticeText = n['notice_text'] as String? ?? '';
    if (noticeText.isNotEmpty) {
      // Remove HTML tags and decode HTML entities
      description = noticeText
          .replaceAll(RegExp(r'<[^>]*>'), '') // Remove HTML tags
          .replaceAll('&nbsp;', ' ') // Non-breaking space
          .replaceAll('&amp;', '&') // Ampersand
          .replaceAll('&lt;', '<') // Less than
          .replaceAll('&gt;', '>') // Greater than
          .replaceAll('&quot;', '"') // Quote
          .replaceAll('&apos;', "'") // Apostrophe
          .replaceAll('&#39;', "'") // Another apostrophe
          .replaceAll('&ldquo;', '"') // Left double quotation mark
          .replaceAll('&rdquo;', '"') // Right double quotation mark
          .replaceAll('&lsquo;', "'") // Left single quotation mark
          .replaceAll('&rsquo;', "'") // Right single quotation mark
          .replaceAll('&ndash;', '–') // En dash
          .replaceAll('&mdash;', '—') // Em dash
          .replaceAll('&hellip;', '…') // Horizontal ellipsis
          .replaceAll('&bull;', '•') // Bullet
          .replaceAll('&ccedil;', 'ç') // C with cedilla
          .replaceAll('&atilde;', 'ã') // A with tilde
          .replaceAll('&iacute;', 'í') // I with acute
          .replaceAll('&eacute;', 'é') // E with acute
          .replaceAll(RegExp(r'\s+'), ' ') // Normalize whitespace
          .trim();
      // Limit to first 500 characters to avoid overly long descriptions
      if (description.length > 500) {
        description = '${description.substring(0, 500)}...';
      }
    }

    return Notice(
      id:       nid,
      title:    n['project_name'] as String? ?? 'Untitled',
      source:   'World Bank',
      type:     n['notice_type'] as String? ?? '',
      country:  n['project_ctry_name'] as String? ?? '',
      agency:   n['contact_agency'] as String? ?? '',
      deadline: _take(n['submission_deadline_date'] as String? ?? '', 10),
      amount:   amount,
      link:     link,
      keyword:  keyword,
      description: description,
      publicationDate: _take(n['submission_date'] as String? ?? '', 10),
      procedureType: n['procurement_method_name'] as String? ?? '',
      awardCriteria: '', // Not available in World Bank API
      contactPoint: n['contact_name'] as String? ?? '',
      contactEmail: n['contact_email'] as String? ?? '',
      mainActivity: n['procurement_group'] as String? ?? '',
    );
  }

  factory Notice.fromTED(Map<String, dynamic> n, String keyword) {
    String fv(dynamic v) {
      if (v == null) return '';
      if (v is List) return v.isNotEmpty ? v.first.toString() : '';
      if (v is Map) {
        return (v['ENG'] ?? v['FRA'] ?? (v.values.isNotEmpty ? v.values.first : ''))
            .toString();
      }
      return v.toString();
    }

    final pub = fv(n['publication-number']);

    String amount = '';
    final possibleFields = ['estimated-value', 'value', 'amount', 'contract-value', 'total-value'];
    for (final field in possibleFields) {
      final val = fv(n[field]);
      if (val.isNotEmpty) {
        try {
          amount = 'EUR ${_fmt(double.parse(val))}';
          break;
        } catch (_) {}
      }
    }

    // Debug: Log available fields for amount
    if (amount.isEmpty) {
      debugPrint('TED notice fields: ${n.keys.where((k) => k.toString().toLowerCase().contains('value') || k.toString().toLowerCase().contains('amount') || k.toString().toLowerCase().contains('cost')).toList()}');
      debugPrint('TED amount-related values: ${n.entries.where((e) => e.key.toString().toLowerCase().contains('value') || e.key.toString().toLowerCase().contains('amount') || e.key.toString().toLowerCase().contains('cost')).map((e) => '${e.key}: ${e.value}').toList()}');
    }

    return Notice(
      id:       pub,
      title:    fv(n['notice-title']).isEmpty ? 'Untitled' : fv(n['notice-title']),
      source:   'TED Europa',
      type:     fv(n['notice-type']),
      country:  fv(n['buyer-country']),
      agency:   fv(n['buyer-name']),
      deadline: _take(fv(n['deadline-receipt-request']), 10),
      amount:   amount,
      link:     pub.isNotEmpty
          ? 'https://ted.europa.eu/en/notice/-/detail/$pub'
          : '',
      keyword:  keyword,
      description: fv(n['notice-description']),
      publicationDate: _take(fv(n['publication-date']), 10),
      procedureType: fv(n['procedure-type']),
      awardCriteria: fv(n['award-criteria']),
      contactPoint: fv(n['contact-point']),
      contactEmail: fv(n['contact-email']),
      mainActivity: fv(n['main-activity']),
    );
  }

  factory Notice.fromTEDRss({
    required String title,
    required String link,
    required String country,
    required String type,
    required String pubDate,
    required String keyword,
  }) =>
      Notice(
        id:       link,
        title:    title,
        source:   'TED Europa',
        type:     type,
        country:  country,
        agency:   '',
        deadline: _take(pubDate, 10),
        amount:   '',
        link:     link,
        keyword:  keyword,
      );

  static String _fmt(double v) {
    if (v >= 1000000) return '${(v / 1000000).toStringAsFixed(1)}M';
    if (v >= 1000)    return '${(v / 1000).toStringAsFixed(0)}K';
    return v.toStringAsFixed(0);
  }

  static String _take(String s, int n) =>
      s.length > n ? s.substring(0, n) : s;

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'source': source,
    'type': type,
    'country': country,
    'agency': agency,
    'deadline': deadline,
    'amount': amount,
    'link': link,
    'keyword': keyword,
    'description': description,
    'publicationDate': publicationDate,
    'procedureType': procedureType,
    'awardCriteria': awardCriteria,
    'contactPoint': contactPoint,
    'contactEmail': contactEmail,
    'mainActivity': mainActivity,
  };

  factory Notice.fromJson(Map<String, dynamic> json) => Notice(
    id: json['id'] as String? ?? '',
    title: json['title'] as String? ?? '',
    source: json['source'] as String? ?? '',
    type: json['type'] as String? ?? '',
    country: json['country'] as String? ?? '',
    agency: json['agency'] as String? ?? '',
    deadline: json['deadline'] as String? ?? '',
    amount: json['amount'] as String? ?? '',
    link: json['link'] as String? ?? '',
    keyword: json['keyword'] as String? ?? '',
    description: json['description'] as String? ?? '',
    publicationDate: json['publicationDate'] as String? ?? '',
    procedureType: json['procedureType'] as String? ?? '',
    awardCriteria: json['awardCriteria'] as String? ?? '',
    contactPoint: json['contactPoint'] as String? ?? '',
    contactEmail: json['contactEmail'] as String? ?? '',
    mainActivity: json['mainActivity'] as String? ?? '',
  );
}