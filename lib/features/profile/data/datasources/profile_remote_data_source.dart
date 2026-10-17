import 'dart:io';

import 'package:dio/dio.dart';
import 'package:wayflo_mobile/core/constants/api_constants.dart';
import 'package:wayflo_mobile/core/errors/api_error_response_mapper.dart';
import 'package:wayflo_mobile/core/errors/app_exception.dart';
import 'package:wayflo_mobile/core/network/api_response_decoder.dart';
import 'package:wayflo_mobile/features/profile/data/models/user_account_model.dart';

class ProfileRemoteDataSource {
  const ProfileRemoteDataSource(this._dio);

  final Dio _dio;

  Future<UserAccountModel> getProfile() async {
    try {
      final response = await _dio.get<Object?>(ApiConstants.accountMe);
      final body = ApiResponseDecoder.tryDecodeMap(response.data);

      if (body == null || body['success'] != true) {
        throw ServerException(_readErrorMessage(body));
      }

      final data = body['data'];
      if (data is! Map) {
        throw const ServerException(
          'Thông tin tài khoản không đúng định dạng.',
        );
      }

      return UserAccountModel.fromJson(Map<String, dynamic>.from(data));
    } on DioException catch (error) {
      if (error.type == DioExceptionType.connectionError ||
          error.type == DioExceptionType.connectionTimeout ||
          error.type == DioExceptionType.receiveTimeout ||
          error.type == DioExceptionType.sendTimeout) {
        throw const NetworkException();
      }

      throw ApiErrorResponseMapper.toException(
        error.response?.data,
        statusCode: error.response?.statusCode,
        fallbackMessage: 'Không thể tải thông tin cá nhân.',
      );
    }
  }

  Future<UserAccountModel> updateProfile({
    String? fullName,
    String? phoneNumber,
    String? address,
  }) async {
    try {
      final dataMap = <String, dynamic>{};
      if (fullName != null) dataMap['fullName'] = fullName.trim();
      // Backend AccountProfileService accepts the JSON key `phone`.
      if (phoneNumber != null) {
        final normalizedPhone = phoneNumber.trim();
        dataMap['phone'] = normalizedPhone.isEmpty ? null : normalizedPhone;
      }
      if (address != null) {
        final normalizedAddress = address.trim();
        dataMap['address'] = normalizedAddress.isEmpty
            ? null
            : normalizedAddress;
      }

      final response = await _dio.patch<Object?>(
        ApiConstants.accountMe,
        data: dataMap,
      );
      final body = ApiResponseDecoder.tryDecodeMap(response.data);

      if (body == null || body['success'] != true) {
        throw ServerException(_readErrorMessage(body));
      }

      final data = body['data'];
      if (data is Map) {
        return UserAccountModel.fromJson(Map<String, dynamic>.from(data));
      }

      // If data is null or empty, re-fetch profile
      return await getProfile();
    } on DioException catch (error) {
      if (error.type == DioExceptionType.connectionError ||
          error.type == DioExceptionType.connectionTimeout ||
          error.type == DioExceptionType.receiveTimeout ||
          error.type == DioExceptionType.sendTimeout) {
        throw const NetworkException();
      }

      throw ApiErrorResponseMapper.toException(
        error.response?.data,
        statusCode: error.response?.statusCode,
        fallbackMessage: 'Không thể cập nhật thông tin cá nhân.',
      );
    }
  }

  Future<String?> uploadAvatar(String filePath) async {
    try {
      final fileSize = await File(filePath).length();
      if (fileSize == 0 || fileSize > 5 * 1024 * 1024) {
        throw const ServerException(
          'Vui lòng chọn ảnh không rỗng và có dung lượng tối đa 5 MB.',
        );
      }
      final fileName = filePath.split(RegExp(r'[/\\]')).last;
      final extension = fileName.split('.').last.toLowerCase();
      final mime = switch (extension) {
        'jpg' || 'jpeg' => 'image/jpeg',
        'png' => 'image/png',
        'webp' => 'image/webp',
        _ => null,
      };
      if (mime == null) {
        throw const ServerException('Vui lòng chọn ảnh JPEG, PNG hoặc WebP.');
      }
      final formData = FormData.fromMap({
        'file': await MultipartFile.fromFile(
          filePath,
          filename: fileName,
          contentType: DioMediaType.parse(mime),
        ),
      });

      final response = await _dio.post<Object?>(
        ApiConstants.accountAvatar,
        data: formData,
      );
      final body = ApiResponseDecoder.tryDecodeMap(response.data);

      if (body == null || body['success'] != true) {
        throw ServerException(_readErrorMessage(body));
      }

      final data = body['data'];
      if (data is Map &&
          data['avatarUrl'] is String &&
          (data['avatarUrl'] as String).isNotEmpty) {
        return data['avatarUrl'] as String;
      }
      throw const ServerException(
        'Máy chủ chưa trả về ảnh đại diện đã lưu. Vui lòng thử lại.',
      );
    } on DioException catch (error) {
      if ((error.response?.statusCode ?? 0) >= 500) {
        throw const ServerException(
          'Máy chủ chưa lưu được ảnh đại diện. Vui lòng thử lại sau.',
        );
      }
      if (error.type == DioExceptionType.connectionError ||
          error.type == DioExceptionType.connectionTimeout ||
          error.type == DioExceptionType.receiveTimeout ||
          error.type == DioExceptionType.sendTimeout) {
        throw const NetworkException();
      }

      throw ApiErrorResponseMapper.toException(
        error.response?.data,
        statusCode: error.response?.statusCode,
        fallbackMessage: 'Không thể tải ảnh đại diện lên.',
      );
    }
  }

  Future<void> deleteAvatar() async {
    try {
      final response = await _dio.delete<Object?>(ApiConstants.accountAvatar);
      final body = ApiResponseDecoder.tryDecodeMap(response.data);

      if (body == null || body['success'] != true) {
        throw ServerException(_readErrorMessage(body));
      }
    } on DioException catch (error) {
      if (error.type == DioExceptionType.connectionError ||
          error.type == DioExceptionType.connectionTimeout ||
          error.type == DioExceptionType.receiveTimeout ||
          error.type == DioExceptionType.sendTimeout) {
        throw const NetworkException();
      }

      throw ApiErrorResponseMapper.toException(
        error.response?.data,
        statusCode: error.response?.statusCode,
        fallbackMessage: 'Không thể xóa ảnh đại diện.',
      );
    }
  }

  String _readErrorMessage(Object? body) {
    if (body is Map<String, dynamic>) {
      final error = body['error'];
      if (error is Map<String, dynamic>) {
        return error['message'] as String? ?? 'Thao tác thất bại.';
      }
    }
    return 'Thao tác thất bại.';
  }
}
