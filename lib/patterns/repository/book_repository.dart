import '../../services/book_service.dart';

abstract class BookRepository {
  Future<Book?> loadBook();
}
