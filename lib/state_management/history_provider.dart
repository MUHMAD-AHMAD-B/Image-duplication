import 'package:flutter/material.dart';
import 'package:image_duplication_mobile_ui/api/api_client.dart';
import 'package:image_duplication_mobile_ui/api/api_result.dart';
import 'package:image_duplication_mobile_ui/api/apis.dart';

/// Represents one image history record
class HistoryItem {
  HistoryItem({
    required this.id,
    required this.fileName,
    required this.mime,
    required this.sizeBytes,
    required this.uploadedAt,
    required this.school,
    this.meta,
    this.imageUrl,
  });

  final String id;
  final String fileName;
  final String mime;
  final int sizeBytes;
  final DateTime uploadedAt;
  final String school;
  final Map<String, dynamic>? meta;
  final String? imageUrl;

  bool expanded = false;
}

/// Provider for fetching and managing image history
class HistoryProvider extends ChangeNotifier {
  final ApiClient _api;
  final int userId;

  HistoryProvider({required ApiClient api, required this.userId}) : _api = api;

  final List<HistoryItem> _items = [];
  List<HistoryItem> get items => List.unmodifiable(_items);

  bool _loading = false;
  bool get loading => _loading;

  String? _error;
  String? get error => _error;
  String? get errorMessage => _error; // alias to avoid analyzer cache issues

  String _sortCriteria = 'Newest';
  String get sortCriteria => _sortCriteria;
  set sortCriteria(String v) {
    _sortCriteria = v;
    _applySort();
    notifyListeners();
  }

  Future<void> load({bool force = false}) async {
    if (_loading) return;
    _loading = true;
    _error = null;
    notifyListeners();

    try {
      final result = await _api.get(ApiConfig.recentImagesPath, query: {'user_id': userId});

      if (result is ApiOk) {
        final raw = result.data;
        final List data = (raw is List) ? raw : <dynamic>[];

        _items
          ..clear()
          ..addAll(data.map<HistoryItem>((e) {
            final fileName = (e['original_filename'] ?? 'image').toString();
            final mime = _inferMime(fileName);

            final tsRaw = e['upload_timestamp'] ??
                e['uploaded_at'] ??
                e['created_at'] ??
                e['timestamp'];
            final uploadedAt = _parseTimestamp(tsRaw);

            final rawPath = (e['image_file'] ?? '').toString();
            final imageUrl = _buildMediaUrl(rawPath);

            return HistoryItem(
              id: '${e['id']}',
              fileName: fileName,
              mime: mime,
              sizeBytes: (e['size_bytes'] is int) ? e['size_bytes'] as int : 0,
              uploadedAt: uploadedAt,
              school: (e['user']?['school']?['name'] ?? '').toString(),
              imageUrl: imageUrl,
              meta: {
                if (e['duplicate_flag'] != null) 'Duplicate': '${e['duplicate_flag']}',
                if (e['head_count'] != null) 'Head count': '${e['head_count']}',
                if (e['attendence'] != null) 'Attendance': '${e['attendence']}',
                if (e['image_hash'] != null) 'Hash': '${e['image_hash']}',
              },
            );
          }));
        _applySort();
      } else if (result is ApiErr) {
        _error = result.message;
      } else {
        _error = 'Unexpected response';
      }
    } catch (e) {
      _error = e.toString();
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  void removeAt(int index) {
    if (index < 0 || index >= _items.length) return;
    _items.removeAt(index);
    notifyListeners();
  }

  void _applySort() {
    _items.sort((a, b) {
      switch (_sortCriteria) {
        case 'Name':
          return a.fileName.toLowerCase().compareTo(b.fileName.toLowerCase());
        case 'Date':
          return a.uploadedAt.compareTo(b.uploadedAt);
        case 'Newest':
        default:
          return b.uploadedAt.compareTo(a.uploadedAt);
      }
    });
  }

  static String _inferMime(String name) {
    final n = name.toLowerCase();
    if (n.endsWith('.png')) return 'image/png';
    if (n.endsWith('.jpg') || n.endsWith('.jpeg')) return 'image/jpeg';
    if (n.endsWith('.webp')) return 'image/webp';
    return 'image/*';
  }

  static DateTime _parseTimestamp(dynamic v) {
    if (v == null) return DateTime.fromMillisecondsSinceEpoch(0, isUtc: true);

    if (v is int) return _fromEpochInt(v);
    if (v is double) {
      return DateTime.fromMillisecondsSinceEpoch((v * 1000).round(), isUtc: true);
    }

    final s = v.toString().trim();
    if (s.isEmpty) return DateTime.fromMillisecondsSinceEpoch(0, isUtc: true);

    final asInt = int.tryParse(s);
    if (asInt != null) return _fromEpochInt(asInt);

    try {
      final dt = DateTime.parse(s);
      return dt.isUtc
          ? dt
          : DateTime.utc(dt.year, dt.month, dt.day, dt.hour, dt.minute, dt.second, dt.millisecond, dt.microsecond);
    } catch (_) {
      final isoLike = s.replaceFirst(' ', 'T');
      try {
        final dt2 = DateTime.parse(isoLike);
        return dt2.isUtc
            ? dt2
            : DateTime.utc(dt2.year, dt2.month, dt2.day, dt2.hour, dt2.minute, dt2.second, dt2.millisecond, dt2.microsecond);
      } catch (_) {
        return DateTime.fromMillisecondsSinceEpoch(0, isUtc: true);
      }
    }
  }

  static DateTime _fromEpochInt(int v) {
    final len = v.abs().toString().length;
    if (len <= 10) {
      return DateTime.fromMillisecondsSinceEpoch(v * 1000, isUtc: true);
    } else if (len == 13) {
      return DateTime.fromMillisecondsSinceEpoch(v, isUtc: true);
    } else if (len == 16) {
      return DateTime.fromMillisecondsSinceEpoch((v / 1000).round(), isUtc: true);
    } else {
      return DateTime.fromMillisecondsSinceEpoch(v, isUtc: true);
    }
  }

  /// ===== FIXED: robust media URL builder that preserves "/images/images/..." =====
  static String _buildMediaUrl(String raw) {
    if (raw.isEmpty) return '';

    // Absolute URL → return as-is. Do NOT de-dupe "/images/images/".
    if (raw.startsWith('http://') || raw.startsWith('https://')) {
      return raw.trim();
    }

    // Relative path handling
    String path = raw.trim();

    // Strip "/api" if present (backend quirk)
    if (path.startsWith('/api/')) path = path.substring(4);

    // Ensure leading slash
    if (!path.startsWith('/')) path = '/$path';

    // Enforce everything under "/images/images/..."
    if (path.startsWith('/images/images/')) {
      // correct already
    } else if (path.startsWith('/images/')) {
      // upgrade single "images" to the required double segment
      path = path.replaceFirst('/images/', '/images/images/');
    } else {
      // general case
      path = '/images/images$path';
    }

    // Clean accidental multiple slashes (safe; keeps "images/images")
    path = path.replaceAll(RegExp(r'/{2,}'), '/');

    final b = Uri.parse(ApiConfig.baseUrl);
    final origin = '${b.scheme}://${b.host}${b.hasPort ? ':${b.port}' : ''}';
    return '$origin$path';
  }
}
