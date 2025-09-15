abstract class ApiResult {}

class ApiOk extends ApiResult {
  final dynamic data;
  ApiOk({required this.data});
}

class ApiErr extends ApiResult {
  final String message;
  ApiErr({required this.message});
}
