import 'package:flutter/foundation.dart';

import 'package:dio/dio.dart';

import '../errors/app_exception.dart';

class DioClient {
  DioClient({required String token, HttpClientAdapter? adapter})
    : this._(
        token: token,
        baseUrl: 'https://api.football-data.org/v4',
        adapter: adapter,
      );

  DioClient.sportsDb({HttpClientAdapter? adapter})
    : this._(
        baseUrl: 'https://www.thesportsdb.com/api/v1/json/123',
        adapter: adapter,
      );

  DioClient._({
    String? token,
    required String baseUrl,
    HttpClientAdapter? adapter,
  }) : _token = token?.trim(),
       _dio = Dio(
         BaseOptions(
           baseUrl: baseUrl,
           headers: {
             if (token != null) 'X-Auth-Token': token.trim(),
             'Accept': 'application/json',
           },
           connectTimeout: const Duration(seconds: 10),
           receiveTimeout: const Duration(seconds: 15),
           sendTimeout: const Duration(seconds: 10),
           followRedirects: false,
         ),
       ) {
    if (adapter != null) _dio.httpClientAdapter = adapter;
  }

  final String? _token;
  final Dio _dio;

  Future<T> get<T>(
    String path,
    T Function(Object?) decode, {
    Map<String, String>? query,
  }) async {
    try {
      if (_token == '') {
        throw const AppException('Falta configurar FOOTBALL_API_TOKEN.');
      }
      final response = await _dio.get<Object?>(path, queryParameters: query);
      return decode(response.data);
    } on AppException catch (error) {
      throw _report(path, error.detail);
    } on FormatException {
      throw _report(path, 'Respuesta JSON inválida o incompleta.');
    } on DioException catch (error) {
      final status = error.response?.statusCode;
      final detail = switch (error.type) {
        DioExceptionType.connectionTimeout => 'Tiempo de conexión agotado.',
        DioExceptionType.receiveTimeout => 'Tiempo de recepción agotado.',
        DioExceptionType.sendTimeout => 'Tiempo de envío agotado.',
        DioExceptionType.transformTimeout => 'Tiempo de procesamiento agotado.',
        DioExceptionType.connectionError =>
          'No se pudo conectar con el servidor.',
        DioExceptionType.badCertificate => 'Certificado del servidor inválido.',
        DioExceptionType.cancel => 'Petición cancelada.',
        DioExceptionType.badResponse => switch (status) {
          401 || 403 => 'Acceso denegado. HTTP $status.',
          404 => 'Recurso no encontrado. HTTP 404.',
          429 => 'Se excedió el límite de peticiones. HTTP 429.',
          int code when code >= 500 => 'Error del servidor. HTTP $status.',
          _ => 'Respuesta HTTP inesperada. Código $status.',
        },
        DioExceptionType.unknown =>
          error.error is FormatException
              ? 'Respuesta JSON inválida.'
              : 'Error de comunicación con el servidor.',
      };
      throw _report(path, detail);
    }
  }

  AppException _report(String path, String detail) {
    debugPrint('CANCHA GET $path — $detail');
    return AppException(detail);
  }
}
