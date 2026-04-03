// lib/models/notice.dart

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

  factory Notice.fromWorldBank(Map<String, dynamic> n, String keyword) {
    final nid  = (n['id'] as String? ?? '');
    final link = n['url'] as String? ??
        (nid.isNotEmpty
            ? 'http://projects.worldbank.org/en/projects-operations/procurement-detail/$nid'
            : '');

    String amount = '';
    final raw = n['contr_amt'] ?? n['totalAmt'] ?? '';
    if (raw != null && raw.toString().isNotEmpty) {
      try {
        amount = 'USD ${_fmt(double.parse(raw.toString()))}';
      } catch (_) {}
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
    final val = fv(n['estimated-value']);
    if (val.isNotEmpty) {
      try {
        amount = 'EUR ${_fmt(double.parse(val))}';
      } catch (_) {}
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
}