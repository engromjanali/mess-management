import 'package:injectable/injectable.dart';
import 'package:dio/dio.dart';
import 'package:mess_pilot/config/util/app_constants.dart';
import 'package:mess_pilot/core/network/api_client.dart';
import 'package:mess_pilot/features/notifications/data/datasources/interfaces/notification_data_source.dart';
import 'package:mess_pilot/features/notifications/data/models/notification_open_model.dart';
import 'package:mess_pilot/features/notifications/data/models/notification_page_model.dart';
import 'package:mess_pilot/features/notifications/domain/entities/notification_open_entity.dart';
import 'package:mess_pilot/features/notifications/domain/entities/notification_page_entity.dart';

/// The notification inbox APIs under `/api/v1/user/notifications`.
@LazySingleton(as: NotificationDataSource)
class NotificationRemoteDataSourceImpl implements NotificationDataSource {
  NotificationRemoteDataSourceImpl(this._apiClient);

  final ApiClient _apiClient;

  Options get _options => Options(extra: {'sensitive': true});

  @override
  Future<NotificationPage> list({int? before, String? noticeId, CancelToken? cancelToken}) async {
    final query = <String, dynamic>{'before': ?before, 'notice_id': ?noticeId};
    final response = await _apiClient.get<Map<String, dynamic>>(AppConstants.notificationsEndpoint, queryParameters: query, options: _options, cancelToken: cancelToken);
    return NotificationPageModel.fromJson(response.data);
  }

  @override
  Future<NotificationOpenResult> open(int id, {CancelToken? cancelToken}) async {
    final response = await _apiClient.post<Map<String, dynamic>>('${AppConstants.notificationsEndpoint}/$id/open', options: _options, cancelToken: cancelToken);
    return NotificationOpenModel.fromJson(response.data!);
  }

  @override
  Future<bool> hasUnread({CancelToken? cancelToken}) async {
    final response = await _apiClient.get<Map<String, dynamic>>(AppConstants.notificationsEndpoint, queryParameters: {'unread_only': 'true'}, options: _options, cancelToken: cancelToken);
    return response.data?['has_unread'] == true;
  }

  @override
  Future<void> markAllRead() async {
    await _apiClient.post<void>(AppConstants.notificationsReadAllEndpoint, options: _options);
  }

  @override
  Future<Map<String, bool>> pushSettings() async => _settings((await _apiClient.get<Map<String, dynamic>>(AppConstants.notificationSettingsEndpoint, options: _options)).data);

  @override
  Future<Map<String, bool>> setPush(String category, {required bool enabled}) async =>
      _settings((await _apiClient.patch<Map<String, dynamic>>(AppConstants.notificationSettingsEndpoint, data: {'category': category, 'enabled': enabled}, options: _options)).data);

  Map<String, bool> _settings(Map<String, dynamic>? data) =>
      {for (final item in (data?['categories'] as List? ?? []).cast<Map<String, dynamic>>()) item['key'] as String: item['enabled'] == true};
}
