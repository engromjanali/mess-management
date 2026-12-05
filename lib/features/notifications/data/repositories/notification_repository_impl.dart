import 'package:dio/dio.dart';
import 'package:injectable/injectable.dart';
import 'package:mess_pilot/config/util/result.dart';
import 'package:mess_pilot/core/errors/exceptions.dart';
import 'package:mess_pilot/core/errors/failures.dart';
import 'package:mess_pilot/features/notifications/data/datasources/interfaces/notification_data_source.dart';
import 'package:mess_pilot/features/notifications/domain/entities/notification_open_entity.dart';
import 'package:mess_pilot/features/notifications/domain/entities/notification_page_entity.dart';
import 'package:mess_pilot/features/notifications/domain/repositories/notification_repository.dart';

/// Concrete [NotificationRepository] in the data layer.
@LazySingleton(as: NotificationRepository)
class NotificationRepositoryImpl implements NotificationRepository {
  NotificationRepositoryImpl(this._dataSource);

  final NotificationDataSource _dataSource;

  @override
  ResultFuture<NotificationPage> list({int? before, String? noticeId, CancelToken? cancelToken}) => _guard(() => _dataSource.list(before: before, noticeId: noticeId, cancelToken: cancelToken));

  @override
  ResultFuture<NotificationOpenResult> open(int id, {CancelToken? cancelToken}) => _guard(() => _dataSource.open(id, cancelToken: cancelToken));

  @override
  ResultVoid markAllRead() => _guard(() => _dataSource.markAllRead());

  @override
  ResultFuture<bool> hasUnread({CancelToken? cancelToken}) => _guard(() => _dataSource.hasUnread(cancelToken: cancelToken));

  @override
  ResultFuture<Map<String, bool>> pushSettings() => _guard(() => _dataSource.pushSettings());

  @override
  ResultFuture<Map<String, bool>> setPush(String category, {required bool enabled}) => _guard(() => _dataSource.setPush(category, enabled: enabled));

  /// Shared try/catch mapping data-layer exceptions to domain failures.
  ResultFuture<T> _guard<T>(Future<T> Function() action) async {
    try {
      final data = await action();
      return Result.success(data: data);
    } on NoInternetException catch (e) {
      return Result.failure(error: NetworkFailure(message: e.message));
    } on RequestTimeoutException catch (e) {
      return Result.failure(error: NetworkFailure(message: e.message));
    } on NetworkException catch (e) {
      return Result.failure(error: NetworkFailure(message: e.message));
    } on UnauthorizedException catch (e) {
      return Result.failure(
        error: AuthenticationFailure(message: e.message, statusCode: e.statusCode),
      );
    } on ServerException catch (e) {
      return Result.failure(
        error: ServerFailure(message: e.message, statusCode: e.statusCode, fieldErrors: e.fieldErrors),
      );
    } catch (e) {
      return Result.failure(error: ServerFailure(message: 'An unexpected error occurred: ${e.toString()}'));
    }
  }
}
