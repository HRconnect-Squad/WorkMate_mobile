import '../response/api_response.dart';

class PagedResponse<T> {
  final List<T> items;
  final Pagination pagination;

  const PagedResponse({required this.items, required this.pagination});
}