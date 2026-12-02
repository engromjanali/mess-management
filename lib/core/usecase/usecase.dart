import 'package:mess_pilot/config/util/result.dart';

/// Base class for all use cases
///
/// [T] is the return type
/// [Params] is the input parameter type
abstract class UseCase<T, Params> {
  ResultFuture<T> call(Params params);
}

/// Use this class when use case doesn't need any parameters
class NoParams {
  const NoParams();
}
