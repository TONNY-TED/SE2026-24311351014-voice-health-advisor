import '../../services/book_service.dart';
import 'book_repository.dart';

class LocalBookRepository implements BookRepository {
  @override
  Future<Book?> loadBook() async {
    return await BookService.loadBook();
  }
}
