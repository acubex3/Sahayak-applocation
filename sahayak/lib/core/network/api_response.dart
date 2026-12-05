/// Standard API response wrapper for Spring Boot JSON payloads.
class ApiResponse<T> {
  const ApiResponse({
    required this.success,
    required this.data,
    this.message,
  });

  final bool success;
  final T data;
  final String? message;

  factory ApiResponse.fromJson(
    Map<String, dynamic> json,
    T Function(dynamic raw) fromData,
  ) {
    return ApiResponse<T>(
      success: json['success'] as bool? ?? true,
      data: fromData(json['data'] ?? json),
      message: json['message'] as String?,
    );
  }
}

class PaginatedResponse<T> {
  const PaginatedResponse({
    required this.items,
    required this.page,
    required this.limit,
    required this.total,
    required this.hasMore,
  });

  final List<T> items;
  final int page;
  final int limit;
  final int total;
  final bool hasMore;

  factory PaginatedResponse.fromJson(
    Map<String, dynamic> json,
    T Function(Map<String, dynamic> item) fromItem,
  ) {
    final rawList = (json['items'] as List<dynamic>? ?? const []);
    final page = json['page'] as int? ?? 1;
    final limit = json['limit'] as int? ?? 20;
    final total = json['total'] as int? ?? rawList.length;
    return PaginatedResponse<T>(
      items: [
        for (final e in rawList) fromItem(Map<String, dynamic>.from(e as Map)),
      ],
      page: page,
      limit: limit,
      total: total,
      hasMore: json['hasMore'] as bool? ?? (page * limit < total),
    );
  }
}
