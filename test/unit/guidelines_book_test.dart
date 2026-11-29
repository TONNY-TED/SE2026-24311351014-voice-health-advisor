// Unit tests for the Guidelines Book service (structured JSON parsing + search).

import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:healthcare_assistant/services/book_service.dart';

void main() {
  const raw = '''
  {
    "source_id": "MSTG-6th-2023",
    "title": "Malawi Standard Treatment Guidelines",
    "edition": "6th",
    "edition_year": 2023,
    "incorporating": "Malawi Essential Medicines List (MEML)",
    "publisher": "Ministry of Health, Malawi",
    "printed_pages": 559,
    "citation": "MoH, 2023, Malawi Standard Treatment Guidelines, sixth Edition.",
    "full_citation": "Ministry of Health, Malawi. (2023). Malawi Standard Treatment Guidelines (6th ed.), incorporating the Malawi Essential Medicines List (MEML). Lilongwe: Ministry of Health.",
    "cover_page": 4,
    "references_page": 5,
    "contributors_page": 6,
    "prescribing_guidelines_page": 11,
    "chapters": [
      {
        "chapter": 1,
        "title": "Management of Emergencies",
        "printed_page": 21,
        "sections": [
          {
            "number": "1.1",
            "title": "Management of Emergencies and Trauma in Adults",
            "printed_page": 21,
            "blocks": [
              {"type": "heading", "text": "1.1 Management of Emergencies and Trauma in Adults", "page": 21},
              {"type": "paragraph", "text": "Follow the emergency protocol.", "page": 21}
            ]
          }
        ]
      }
    ]
  }
  ''';

  group('GuidelinesBook service', () {
    test('parses the structured book JSON', () {
      final book = BookService.bookFromJson(raw);
      expect(book, isNotNull);
      expect(book!.sourceId, 'MSTG-6th-2023');
      expect(book.title, 'Malawi Standard Treatment Guidelines');
      expect(book.edition, '6th');
      expect(book.editionYear, 2023);
      expect(book.printedPages, 559);
      expect(book.chapters.length, 1);
      expect(book.chapters.first.number, 1);
      expect(book.chapters.first.printedPage, 21);
      expect(book.chapters.first.sections.length, 1);
      expect(book.chapters.first.sections.first.number, '1.1');
    });

    test('returns null for invalid JSON', () {
      expect(BookService.bookFromJson('not-json-at-all'), isNull);
    });

    test('searches blocks in the book', () {
      final book = BookService.bookFromJson(raw)!;
      final results = BookService.searchBookIn(book, 'emergency');
      expect(results, isNotEmpty);
      expect(results.first['chapter'], 1);
      expect(BookService.searchBookIn(book, 'zzzz-not-present'), isEmpty);
      expect(BookService.searchBookIn(book, ''), isEmpty);
    });

    test('content block parses table rows', () {
      final block = ContentBlock.fromJson(
        jsonDecode('{"type":"table","page":21,"table":[["Intervention","AVPU"],["Paracetamol","Alert"]]}')
          as Map<String, dynamic>,
      );
      expect(block.type, 'table');
      expect(block.page, 21);
      expect(block.table, isNotNull);
      expect(block.table!.length, 2);
      expect(block.table!.first[0], 'Intervention');
    });
  });
}
