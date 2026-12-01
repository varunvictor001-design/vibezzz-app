import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

class RoomInfo {
  const RoomInfo(
      {required this.id, required this.name, required this.isPrivate});
  final String id;
  final String name;
  final bool isPrivate;

  factory RoomInfo.fromJson(Map<String, dynamic> json) => RoomInfo(
        id: json['id'] as String,
        name: json['name'] as String,
        isPrivate: json['isPrivate'] as bool? ?? true,
      );
}

class CallCredentials {
  const CallCredentials(
      {required this.serverUrl, required this.token, required this.identity});
  final String serverUrl;
  final String token;
  final String identity;

  factory CallCredentials.fromJson(Map<String, dynamic> json) =>
      CallCredentials(
        serverUrl: json['serverUrl'] as String,
        token: json['token'] as String,
        identity: json['identity'] as String,
      );
}

class RoomApi {
  RoomApi()
      : _dio = Dio(BaseOptions(
            baseUrl: _baseUrl,
            connectTimeout: const Duration(seconds: 8),
            receiveTimeout: const Duration(seconds: 8)));

  final Dio _dio;

  static String get _baseUrl {
    if (kIsWeb) return 'https://vibezzz-backend.vercel.app/api';
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return 'https://vibezzz-backend.vercel.app/api';
      case TargetPlatform.iOS:
      case TargetPlatform.macOS:
      case TargetPlatform.windows:
      case TargetPlatform.linux:
      case TargetPlatform.fuchsia:
        return 'https://vibezzz-backend.vercel.app/api';
    }
  }

  Future<RoomInfo> createRoom(
      {required String name, required bool isPrivate}) async {
    final response = await _dio.post<Map<String, dynamic>>('/rooms',
        data: {'name': name, 'isPrivate': isPrivate});
    return RoomInfo.fromJson(response.data!);
  }

  Future<RoomInfo> getRoom(String id) async {
    final response = await _dio
        .get<Map<String, dynamic>>('/rooms/${Uri.encodeComponent(id)}');
    return RoomInfo.fromJson(response.data!);
  }

  Future<CallCredentials> createCallToken(
      {required String roomId, required String displayName}) async {
    final response = await _dio.post<Map<String, dynamic>>(
      '/rooms/${Uri.encodeComponent(roomId)}/token',
      data: {'displayName': displayName},
    );
    return CallCredentials.fromJson(response.data!);
  }
}
