import 'package:dio/dio.dart';

import '../../core/config.dart';
import '../local/local_store.dart';

enum ApiErrorKind { network, unauthorized, notFound, maintenance, server, other }

/// Error dari backend Kioku dengan pesan siap tampil (bahasa Indonesia).
class ApiException implements Exception {
  ApiException(this.kind, this.message, {this.statusCode});

  final ApiErrorKind kind;
  final String message;
  final int? statusCode;

  bool get isNetwork => kind == ApiErrorKind.network;

  @override
  String toString() => message;

  static ApiException from(Object e) {
    if (e is ApiException) return e;
    if (e is DioException) {
      switch (e.type) {
        case DioExceptionType.connectionError:
        case DioExceptionType.connectionTimeout:
        case DioExceptionType.receiveTimeout:
        case DioExceptionType.sendTimeout:
          return ApiException(
            ApiErrorKind.network,
            'Tidak dapat terhubung ke server Kioku. Pastikan backend menyala '
            'dan `adb reverse tcp:8000 tcp:8000` sudah dijalankan.',
          );
        default:
          break;
      }
      final code = e.response?.statusCode;
      final detail = _detail(e.response?.data);
      if (code == 401) {
        return ApiException(ApiErrorKind.unauthorized,
            detail ?? 'Sesi berakhir. Silakan masuk kembali.',
            statusCode: code);
      }
      if (code == 404) {
        return ApiException(ApiErrorKind.notFound,
            detail ?? 'Data tidak ditemukan.',
            statusCode: code);
      }
      if (code == 503) {
        return ApiException(ApiErrorKind.maintenance,
            'Server sedang dalam pemeliharaan.',
            statusCode: code);
      }
      if (code != null && code >= 500) {
        return ApiException(ApiErrorKind.server,
            detail ?? 'Terjadi masalah pada server ($code).',
            statusCode: code);
      }
      return ApiException(ApiErrorKind.other,
          detail ?? 'Permintaan gagal${code != null ? ' ($code)' : ''}.',
          statusCode: code);
    }
    return ApiException(ApiErrorKind.other, e.toString());
  }

  /// FastAPI selalu mengirim `{ "detail": ... }` (string atau daftar error validasi).
  static String? _detail(dynamic data) {
    if (data is Map && data['detail'] != null) {
      final d = data['detail'];
      if (d is String) return d;
      if (d is List && d.isNotEmpty) {
        final first = d.first;
        if (first is Map && first['msg'] != null) return first['msg'].toString();
      }
      return d.toString();
    }
    return null;
  }
}

/// Membuat instance Dio untuk backend Kioku dengan header Bearer otomatis.
Dio createKiokuDio(LocalStore store) {
  final dio = Dio(
    BaseOptions(
      baseUrl: AppConfig.apiBaseUrl,
      connectTimeout: const Duration(seconds: 10),
      receiveTimeout: const Duration(seconds: 60),
      sendTimeout: const Duration(minutes: 10),
    ),
  );
  dio.interceptors.add(
    InterceptorsWrapper(
      onRequest: (options, handler) {
        final token = store.token;
        if (token != null && !options.path.startsWith('/auth/login')) {
          options.headers['Authorization'] = 'Bearer $token';
        }
        handler.next(options);
      },
      onError: (e, handler) {
        final isLogin = e.requestOptions.path.startsWith('/auth/login');
        if (e.response?.statusCode == 401 && !isLogin) {
          store.notifyUnauthorized();
        }
        handler.next(e);
      },
    ),
  );
  return dio;
}
