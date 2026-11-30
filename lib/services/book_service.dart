// Guidelines Book service: Malawi Standard Treatment Guidelines (6th ed, 2023).
// Loads the structured JSON assets produced by tools/extract_mstg.py and
// exposes book, chapter and section reads plus a simple in-book search.

import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;

// One content block inside a book section.
class ContentBlock {
  // Block kind: heading | paragraph | bullet | sub_bulleted | table | note.
  final String type;

  // Plain text for heading / paragraph / bullet / sub_bulleted / note.
  final String? text;

  // Printed page the block was found on (when known).
  final int? page;

  // Structured table rows (only for table blocks).
  final List<List<String>>? table;

  const ContentBlock({
    required this.type,
    this.text,
    this.page,
    this.table,
  });

  factory ContentBlock.fromJson(Map<String, dynamic> json) {
    return ContentBlock(
      type: json['type']?.toString() ?? 'paragraph',
      text: json['text']?.toString(),
      page: (json['page'] as num?)?.toInt(),
      table: (json['table'] as List? ?? [])
            .map((r) => (r as List? ?? []).map((c) => c.toString()).toList())
            .toList(),
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
        'type': type,
        'text': text,
        'page': page,
        'table': table,
      };
}

// One numbered section inside a chapter, e.g. "1.1 Management of Emergencies and Trauma in Adults".
class Section {
  final String number;
  final String title;
  final int? printedPage;
  final List<ContentBlock> blocks;

  const Section({
    required this.number,
    required this.title,
    required this.printedPage,
    required this.blocks,
  });

  factory Section.fromJson(Map<String, dynamic> json) {
    return Section(
      number: json['number']?.toString() ?? '',
      title: json['title']?.toString() ?? '',
      printedPage: (json['printed_page'] as num?)?.toInt(),
      blocks: (json['blocks'] as List? ?? [])
          .map((b) => ContentBlock.fromJson(b as Map<String, dynamic>))
          .toList(),
    );
  }
}

// One chapter of the book.
class Chapter {
  final int number;
  final String title;
  final int printedPage;
  final List<Section> sections;

  const Chapter({
    required this.number,
    required this.title,
    required this.printedPage,
    required this.sections,
  });

  factory Chapter.fromJson(Map<String, dynamic> json) {
    return Chapter(
      number: (json['chapter'] as num?)?.toInt() ?? 0,
      title: json['title']?.toString() ?? '',
      printedPage: (json['printed_page'] as num?)?.toInt() ?? 0,
      sections: (json['sections'] as List? ?? [])
          .map((s) => Section.fromJson(s as Map<String, dynamic>))
          .toList(),
    );
  }
}

// The Guidelines Book: Malawi Standard Treatment Guidelines (6th ed, 2023).
class Book {
  final String sourceId;
  final String title;
  final String edition;
  final int editionYear;
  final String incorporating;
  final String publisher;
  final int printedPages;
  final String citation;
  final String fullCitation;
  final int coverPage;
  final int referencesPage;
  final int contributorsPage;
  final int prescribingGuidelinesPage;
  final List<Chapter> chapters;

  const Book({
    required this.sourceId,
    required this.title,
    required this.edition,
    required this.editionYear,
    required this.incorporating,
    required this.publisher,
    required this.printedPages,
    required this.citation,
    required this.fullCitation,
    required this.coverPage,
    required this.referencesPage,
    required this.contributorsPage,
    required this.prescribingGuidelinesPage,
    required this.chapters,
  });

  factory Book.fromJson(Map<String, dynamic> json) {
    return Book(
      sourceId: json['source_id']?.toString() ?? '',
      title: json['title']?.toString() ?? '',
      edition: json['edition']?.toString() ?? '',
      editionYear: (json['edition_year'] as num?)?.toInt() ?? 0,
      incorporating: json['incorporating']?.toString() ?? '',
      publisher: json['publisher']?.toString() ?? '',
      printedPages: (json['printed_pages'] as num?)?.toInt() ?? 0,
      citation: json['citation']?.toString() ?? '',
      fullCitation: json['full_citation']?.toString() ?? '',
      coverPage: (json['cover_page'] as num?)?.toInt() ?? 0,
      referencesPage: (json['references_page'] as num?)?.toInt() ?? 0,
      contributorsPage: (json['contributors_page'] as num?)?.toInt() ?? 0,
      prescribingGuidelinesPage: (json['prescribing_guidelines_page'] as num?)?.toInt() ?? 0,
      chapters: (json['chapters'] as List? ?? [])
          .map((c) => Chapter.fromJson(c as Map<String, dynamic>))
          .toList(),
    );
  }
}

// Simple in-book reading progress (book + chapter + page), persisted locally.
class ReadingProgress {
  final int bookId;
  final int? chapterNumber;
  final int? pageNumber;

  const ReadingProgress({required this.bookId, this.chapterNumber, this.pageNumber});

  factory ReadingProgress.fromJson(Map<String, dynamic> json) {
    return ReadingProgress(
      bookId: (json['book_id'] as num?)?.toInt() ?? 0,
      chapterNumber: (json['chapter_number'] as num?)?.toInt(),
      pageNumber: (json['page_number'] as num?)?.toInt(),
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
        'book_id': bookId,
        'chapter_number': chapterNumber,
        'page_number': pageNumber,
      };
}

class BookService {
  static const String sourceId = 'MSTG-6th-2023';
  static const String defaultAssetPath = 'assets/book/index.json';

  // Load the full book from the bundled structured JSON asset.
  static Future<Book?> loadBook() async {
    try {
      final raw = await rootBundle.loadString(defaultAssetPath);
      return bookFromJson(raw);
    } catch (_) {
      return null;
    }
  }

  // Parse a book from a JSON string (used by tests and future remote sources).
  static Book? bookFromJson(String raw) {
    try {
      final data = jsonDecode(raw) as Map<String, dynamic>;
      return Book.fromJson(data);
    } catch (_) {
      return null;
    }
  }

  // Load all chapters.
  static Future<List<Chapter>> loadChapters() async {
    final book = await loadBook();
    return book?.chapters ?? const <Chapter>[];
  }

  // Load one chapter by number (e.g. 1 for Management of Emergencies).
  static Future<Chapter?> getChapter(int number) async {
    final chapters = await loadChapters();
    for (final c in chapters) {
      if (c.number == number) return c;
    }
    return null;
  }

  // Search the book across chapters / sections / block text.
  static Future<List<Map<String, dynamic>>> searchBook(String query, {int maxResults = 20}) async {
    final book = await loadBook();
    return searchBookIn(book, query, maxResults: maxResults);
  }

  // Search an already-loaded book (pure, testable).
  static List<Map<String, dynamic>> searchBookIn(Book? book, String query, {int maxResults = 20}) {
    final empty = <Map<String, dynamic>>[];
    if (book == null) return empty;
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return empty;
    final results = <Map<String, dynamic>>[];
    for (final chapter in book.chapters) {
      final chapterTitle = chapter.title.toLowerCase();
      for (final section in chapter.sections) {
        final sectionTitle = '${section.number} ${section.title}'.toLowerCase();
        for (final block in section.blocks) {
          final text = block.text ?? '';
          final table = block.table?.join(' | ') ?? '';
          final hay = '$chapterTitle $sectionTitle ${block.type} $text $table'.toLowerCase();
          if (hay.contains(q)) {
            results.add(<String, dynamic>{
              'chapter': chapter.number,
              'chapterTitle': chapter.title,
              'section': section.number,
              'sectionTitle': section.title,
              'blockType': block.type,
              'text': block.text,
              'page': block.page,
            });
          }
        }
      }
    }
    return results.take(maxResults).toList();
  }

  // Map a knowledge-base topic/condition to a book chapter number for deep
  // linking from the assistant result to the Guidelines Book reader.
  static int? chapterForTopic(String topic, String condition) {
    final haystack = '$topic $condition'.toLowerCase();
    const mapping = <String, int>{
      'management of emergencies': 1,
      'cardiovascular': 2,
      'central nervous system': 3,
      'ear, nose and throat': 4,
      'blood and haematological': 5,
      'endocrine': 6,
      'gastro-intestinal': 7,
      'hepatic': 8,
      'infectious diseases': 9,
      'oncology': 10,
      'musculoskeletal': 11,
      'sexual and reproductive health': 12,
      'ophthalmic': 13,
      'oral and maxillofacial': 14,
      'parasitic': 15,
      'respiratory': 16,
      'sti': 17,
      'skin': 18,
      'vaccinations': 19,
      'wounds, bites, stings and burns': 20,
      'renal': 21,
      'poisoning': 22,
      'nutritional': 23,
      'psychiatric': 24,
      'palliative care': 25,
      'anaesthesia and critical care': 26,
      'melf index': 27,
    };
    for (final entry in mapping.entries) {
      if (haystack.contains(entry.key)) return entry.value;
    }
    return null;
  }
}
