import 'package:flutter/material.dart';

import '../core/network/api_client.dart';
import '../core/network/api_endpoints.dart';
import 'models.dart';
import 'repository.dart';

/// Client-side icons per category id (the backend has no icon field).
const _categoryIcons = <String, IconData>{
  'ac-repair': Icons.ac_unit,
  'appliances': Icons.kitchen,
  'babysitter': Icons.sentiment_satisfied_alt,
  'carpenter': Icons.handyman,
  'cleaner': Icons.cleaning_services,
  'driver': Icons.directions_car,
  'electrician': Icons.electrical_services,
  'gardener': Icons.yard,
  'mechanic': Icons.build,
  'painter': Icons.format_paint,
  'pest-control': Icons.pest_control,
  'plumber': Icons.plumbing,
  'security': Icons.security,
  'tailor': Icons.checkroom,
  'tutor': Icons.school,
};

/// [SahayakRepository] backed by the catalogue-service REST API.
class ApiSahayakRepository implements SahayakRepository {
  ApiSahayakRepository(this._api);

  final ApiClient _api;

  @override
  Future<List<ServiceCategory>> getCategories() async {
    final res = await _api.get(ApiEndpoints.categories);
    return [
      for (final c in _list(res))
        ServiceCategory(
          c['id'] as String,
          c['name'] as String,
          _categoryIcons[c['id']] ?? Icons.handyman,
        ),
    ];
  }

  @override
  Future<List<Sahayak>> getSahayaks({String? categoryId, double? lat, double? lng}) async {
    final res = await _api.get(
      ApiEndpoints.sahayaks,
      queryParams: {
        if (categoryId != null) 'categoryId': categoryId,
        if (lat != null && lng != null) ...{'lat': '$lat', 'lng': '$lng'},
      },
    );
    final list = [for (final s in _list(res)) _summary(s)]
      ..sort((a, b) {
        // Sahayaks without a known distance go last.
        if (a.hasDistance != b.hasDistance) return a.hasDistance ? -1 : 1;
        return a.distanceKm.compareTo(b.distanceKm);
      });
    return list;
  }

  @override
  Future<Sahayak> getSahayak(String id, {double? lat, double? lng}) async {
    final res = await _api.get(
      ApiEndpoints.sahayakDetails(id),
      queryParams: {
        if (lat != null && lng != null) ...{'lat': '$lat', 'lng': '$lng'},
      },
    );
    final data = res['data'] as Map<String, dynamic>;
    final sahayak = _summary(data['summary'] as Map<String, dynamic>, detail: data);
    return sahayak.withMedia(await fetchMedia(id));
  }

  Future<List<WorkMedia>> fetchMedia(String sahayakId) async {
    try {
      final res = await _api.get('/sahayaks/${Uri.encodeComponent(sahayakId)}/media');
      return [
        for (final m in (res['data'] as List? ?? const []).cast<Map<String, dynamic>>())
          WorkMedia(
            id: m['id'] as String,
            isVideo: m['kind'] == 'VIDEO',
            url: '${_api.baseUrl}${m['url']}',
          ),
      ];
    } catch (_) {
      return const [];
    }
  }

  List<Map<String, dynamic>> _list(Map<String, dynamic> res) =>
      (res['data'] as List).cast<Map<String, dynamic>>();

  Sahayak _summary(Map<String, dynamic> s, {Map<String, dynamic>? detail}) {
    return Sahayak(
      id: s['id'] as String,
      name: s['name'] as String,
      title: s['title'] as String,
      shortTitle: s['shortTitle'] as String,
      categoryId: s['categoryId'] as String,
      experienceYears: _int(s['experienceYears']),
      rating: _double(s['rating']),
      reviewCount: _int(s['reviewCount']),
      distanceKm: _double(s['distanceKm']),
      visitFee: _int(s['visitFee']),
      availability: Availability.values.byName(s['availability'] as String),
      busyUntil: s['busyUntil'] as String?,
      verified: s['verified'] as bool? ?? false,
      jobsDone: _int(s['jobsDone']),
      etaMinutes: _int(s['etaMinutes']),
      about: detail?['about'] as String? ?? '',
      skills: [
        for (final k in (detail?['skills'] as List? ?? const [])) k as String,
      ],
      rates: [
        for (final r in (detail?['rates'] as List? ?? const []))
          RateItem(
            (r as Map)['title'] as String,
            r['subtitle'] as String? ?? '',
            _int(r['price']),
          ),
      ],
      reviews: [
        for (final r in (detail?['reviews'] as List? ?? const []))
          Review(
            (r as Map)['reviewerName'] as String,
            _relativeTime(r['createdAt'] as String),
            _double(r['rating']),
            r['comment'] as String? ?? '',
          ),
      ],
      photoPath: '${_api.baseUrl}/auth/partners/${Uri.encodeComponent(s['id'] as String)}/photo',
      lat: (detail?['lat'] as num?)?.toDouble(),
      lng: (detail?['lng'] as num?)?.toDouble(),
      online: s['online'] == true,
      lastSeenAt: s['lastSeenAt'] == null
          ? null
          : DateTime.tryParse(s['lastSeenAt'] as String)?.toLocal(),
    );
  }

  static int _int(Object? v) => (v as num?)?.toInt() ?? 0;

  static double _double(Object? v) => (v as num?)?.toDouble() ?? 0;

  static String _relativeTime(String iso) {
    final days = DateTime.now().difference(DateTime.parse(iso).toLocal()).inDays;
    if (days <= 0) return 'Today';
    if (days == 1) return '1 day ago';
    if (days < 30) return '$days days ago';
    final d = DateTime.parse(iso).toLocal();
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];
    return '${d.day} ${months[d.month - 1]} ${d.year}';
  }
}
