// Guidelines Book Screen: Malawi Standard Treatment Guidelines (6th ed, 2023).
// Book-style reading experience: cover -> table of contents -> chapter reader.
// Reader supports next/prev pages, go-to-chapter, page indicator, font size,
// light/dark/sepia theme, bookmarks, continue-where-left-off and in-book search.

import 'package:material_ui/material_ui.dart';
import 'dart:async';

import '../services/app_settings_service.dart';
import '../services/book_service.dart';
import '../services/tts_service.dart';

enum BookView {
  cover,
  toc,
  reading,
}

class GuidelinesBookScreen extends StatefulWidget {
  final AppSettingsService? settings;
  final int? initialChapterNumber;

  const GuidelinesBookScreen({super.key, this.settings, this.initialChapterNumber});

  @override
  State<GuidelinesBookScreen> createState() => _GuidelinesBookScreenState();
}

class _GuidelinesBookScreenState extends State<GuidelinesBookScreen> {
  Book? _book;
  BookView _view = BookView.cover;

  int? _chapterNumber;
  int _sectionIndex = 0;
  List<ContentBlock> _pageBlocks = const <ContentBlock>[];
  int _pagePrintedPage = 0;

  double _fontSize = 16.0;
  String _themeName = 'light'; // light | dark | sepia
  final List<String> _bookmarks = <String>[];

  late final AppSettingsService _settings = widget.settings ?? AppSettingsService();
  final TtsService _tts = TtsService();
  final TextEditingController _searchController = TextEditingController();
  List<Map<String, dynamic>> _searchResults = const <Map<String, dynamic>>[];
  bool _showSearch = false;
  bool _bookLoadFailed = false;

  @override
  void initState() {
    super.initState();
    _loadBook();
    _loadProgress();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  // ---- Data loading -----------------------------------------------------

  Future<void> _loadBook() async {
    final book = await BookService.loadBook();
    if (!mounted) return;
    setState(() {
      _book = book;
      _bookLoadFailed = book == null;
    });
    final storedProgress = await _settings.getBookProgress();
    if (!mounted) return;
    if (storedProgress != null && storedProgress.chapterNumber != null) {
      _openChapter(storedProgress.chapterNumber!);
    } else if (widget.initialChapterNumber != null) {
      _openChapter(widget.initialChapterNumber!);
    } else if (book?.chapters.isNotEmpty == true) {
      final first = book!.chapters.first;
      setState(() {
        _chapterNumber = first.number;
        _view = BookView.reading;
        _sectionIndex = 0;
        _pageBlocks = first.sections.isNotEmpty ? first.sections.first.blocks : const <ContentBlock>[];
        _pagePrintedPage = first.sections.isNotEmpty ? (first.sections.first.printedPage ?? first.printedPage) : first.printedPage;
      });
    }
  }

  Future<void> _loadProgress() async {}

  // ---- Navigation helpers -----------------------------------------------

  void _openChapter(int number) {
    final chapters = _book?.chapters.where((c) => c.number == number).toList();
    if (chapters == null || chapters.isEmpty) return;
    final ch = chapters.first;
    setState(() {
      _chapterNumber = ch.number;
      _view = BookView.reading;
      _sectionIndex = 0;
      _pageBlocks = ch.sections.isNotEmpty ? ch.sections.first.blocks : const <ContentBlock>[];
      _pagePrintedPage = ch.sections.isNotEmpty ? (ch.sections.first.printedPage ?? ch.printedPage) : ch.printedPage;
    });
    unawaited(_saveProgress());
  }

  void _goToNextSection() {
    if (_book == null || _chapterNumber == null) return;
    final sorted = [..._book!.chapters]..sort((a, b) => a.number.compareTo(b.number));
    final idx = sorted.indexWhere((c) => c.number == _chapterNumber);
    if (idx < 0) return;
    final ch = sorted[idx];
    if (_sectionIndex < ch.sections.length - 1) {
      // Next section inside the current chapter.
      setState(() {
        _sectionIndex += 1;
        _pageBlocks = ch.sections[_sectionIndex].blocks;
        _pagePrintedPage = ch.sections[_sectionIndex].printedPage ?? ch.printedPage;
      });
      unawaited(_saveProgress());
      return;
    }
    // At the last section: move to the first section of the next chapter.
    if (idx + 1 < sorted.length) {
      final next = sorted[idx + 1];
      setState(() {
        _chapterNumber = next.number;
        _sectionIndex = 0;
        _pageBlocks = next.sections.isNotEmpty ? next.sections.first.blocks : const <ContentBlock>[];
        _pagePrintedPage = next.sections.isNotEmpty ? (next.sections.first.printedPage ?? next.printedPage) : next.printedPage;
      });
      unawaited(_saveProgress());
    }
  }

  void _goToPrevSection() {
    if (_book == null || _chapterNumber == null) return;
    final sorted = [..._book!.chapters]..sort((a, b) => a.number.compareTo(b.number));
    final idx = sorted.indexWhere((c) => c.number == _chapterNumber);
    if (idx < 0) return;
    if (_sectionIndex > 0) {
      // Previous section inside the current chapter.
      setState(() {
        _sectionIndex -= 1;
        _pageBlocks = sorted[idx].sections[_sectionIndex].blocks;
        _pagePrintedPage = sorted[idx].sections[_sectionIndex].printedPage ?? sorted[idx].printedPage;
      });
      unawaited(_saveProgress());
      return;
    }
    // At the first section: move to the last section of the previous chapter.
    if (idx > 0) {
      final prev = sorted[idx - 1];
      setState(() {
        _chapterNumber = prev.number;
        _sectionIndex = prev.sections.isNotEmpty ? prev.sections.length - 1 : 0;
        _pageBlocks = prev.sections.isNotEmpty ? prev.sections.last.blocks : const <ContentBlock>[];
        _pagePrintedPage = prev.sections.isNotEmpty ? (prev.sections.last.printedPage ?? prev.printedPage) : prev.printedPage;
      });
      unawaited(_saveProgress());
    }
  }

  // ---- Bookmark / progress ----------------------------------------------

  void _toggleBookmark() {
    if (_chapterNumber == null) return;
    final key = '$_chapterNumber:$_sectionIndex';
    setState(() {
      if (_bookmarks.contains(key)) {
        _bookmarks.remove(key);
      } else {
        _bookmarks.add(key);
      }
    });
  }

  Future<void> _saveProgress() async {
    final progress = ReadingProgress(
      bookId: 1,
      chapterNumber: _chapterNumber,
      pageNumber: _pagePrintedPage,
    );
    await _settings.setBookProgress(progress);
  }

  // ---- Read aloud -------------------------------------------------------

  Future<void> _speakCurrentBlock() async {
    final text = _pageBlocks
        .map((b) => b.text ?? '')
        .where((t) => t.trim().isNotEmpty)
        .join(' ');
    if (text.trim().isEmpty) return;
    if (!(_settings.ttsEnabled)) return;
    // The screen owns its TtsService instance; keep it in sync with Settings.
    _tts.setEnabled(true);
    await _tts.setLanguage('en-US');
    await _tts.stop();
    await _tts.speak(text);
  }

  // ---- Search ------------------------------------------------------------

  Future<void> _runBookSearch() async {
    final q = _searchController.text.trim();
    if (q.isEmpty) {
      setState(() {
        _showSearch = false;
        _searchResults = const <Map<String, dynamic>>[];
      });
      return;
    }
    final results = await BookService.searchBook(q);
    if (!mounted) return;
    setState(() {
      _searchResults = results;
      _showSearch = true;
    });
  }

  void _openSearchResult(Map<String, dynamic> r) {
    final chNum = (r['chapter'] as num?)?.toInt() ?? _chapterNumber;
    if (chNum == null) return;
    _openChapter(chNum);
  }

  // ---- Build ------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          _view == BookView.cover
            ? 'Guidelines Book'
            : _view == BookView.toc
              ? 'Table of Contents'
              : 'Guidelines Book - Chapter ${_chapterNumber ?? ''}',
        ),
      ),
      body: _buildBody(),
      bottomNavigationBar: _view == BookView.reading ? _buildReaderControls() : null,
    );
  }

  Widget _buildBody() {
    switch (_view) {
      case BookView.cover:
        return _buildCover();
      case BookView.toc:
        return _buildToc();
      case BookView.reading:
        if (_showSearch) {
          return _buildSearch();
        }
        return _buildReader();
    }
  }

  // Book failed to load (missing asset, parse error, ...): show a friendly retry.
  Widget _buildBookError() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.error_outline, size: 48, color: Colors.redAccent),
            const SizedBox(height: 12),
            const Text(
              'The Guidelines Book could not be loaded.\nPlease try again.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 16),
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: () {
                setState(() {
                  _bookLoadFailed = false;
                  _book = null;
                  _view = BookView.cover;
                });
                _loadBook();
              },
              icon: const Icon(Icons.refresh),
              label: const Text('Retry'),
            ),
          ],
        ),
      ),
    );
  }

  // Cover page.
  Widget _buildCover() {
    final book = _book;
    if (book == null) {
      if (!_bookLoadFailed) {
        return const Center(child: CircularProgressIndicator());
      }
      return _buildBookError();
    }
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(book.title, style: const TextStyle(fontSize: 34, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          Text('Edition ${book.edition}, ${book.editionYear}', style: const TextStyle(fontSize: 18)),
          const SizedBox(height: 8),
          Text('Incorporating ${book.incorporating}', style: const TextStyle(fontSize: 16)),
          const SizedBox(height: 8),
          Text('Publisher: ${book.publisher}', style: const TextStyle(fontSize: 16)),
          const SizedBox(height: 16),
          const Text('Full citation:', style: TextStyle(fontWeight: FontWeight.bold)),
          Text(book.fullCitation),
          const SizedBox(height: 16),
          Text('Source: ${book.citation}', style: const TextStyle(fontStyle: FontStyle.italic)),
          const SizedBox(height: 24),
          FilledButton(
            onPressed: () => setState(() => _view = BookView.toc),
            child: const Text('Open Table of Contents'),
          ),
        ],
      ),
    );
  }

  // Table of contents.
  Widget _buildToc() {
    final book = _book;
    if (book == null) {
      if (!_bookLoadFailed) {
        return const Center(child: CircularProgressIndicator());
      }
      return _buildBookError();
    }
    return ListView.builder(
      itemCount: book.chapters.length,
      itemBuilder: (context, i) {
        final ch = book.chapters[i];
        return ListTile(
          title: Text('${ch.number}. ${ch.title}'),
          subtitle: Text('p. ${ch.printedPage}'),
          onTap: () => _openChapter(ch.number),
        );
      },
    );
  }

  // Reader page content.
  Widget _buildReader() {
    final chapters = _book?.chapters.where((c) => c.number == _chapterNumber).toList() ?? const <Chapter>[];
    final ch = chapters.isNotEmpty ? chapters.first : null;
    if (ch == null) {
      return const Center(child: Text('Chapter not found.'));
    }
    final bg = _themeName == 'dark'
      ? const Color(0xFF121212)
      : _themeName == 'sepia'
        ? const Color(0xFFF4EDDD)
        : Colors.white;
    final fg = _themeName == 'dark' ? Colors.white : _themeName == 'sepia' ? const Color(0xFF333333) : const Color(0xFF212121);
    return SingleChildScrollView(
      child: Container(
        color: bg,
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        child: DefaultTextStyle(
          style: TextStyle(color: fg, fontSize: _fontSize),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('${ch.number}. ${ch.title}', style: TextStyle(fontSize: _fontSize * 1.5, fontWeight: FontWeight.bold, color: fg)),
              const SizedBox(height: 12),
              for (final b in _pageBlocks) ...[
                if (b.type == 'heading')
                  Text(b.text ?? '', style: TextStyle(fontSize: _fontSize * 1.35, fontWeight: FontWeight.bold, color: fg))
                else if (b.type == 'paragraph')
                  Text(b.text ?? '', style: TextStyle(fontSize: _fontSize, color: fg))
                else if (b.type == 'note')
                  Text('Note: ${b.text ?? ''}', style: TextStyle(fontSize: _fontSize, fontStyle: FontStyle.italic, color: fg))
                else if (b.type == 'bullet')
                  Text('- ${b.text ?? ''}', style: TextStyle(fontSize: _fontSize, color: fg))
                else if (b.type == 'sub_bulleted')
                  Text('  - ${b.text ?? ''}', style: TextStyle(fontSize: _fontSize, color: fg))
                else if (b.type == 'table')
                  ...((b.table ?? const <List<String>>[]).map((row) => Text(row.join('  |  '), style: TextStyle(fontSize: _fontSize, color: fg)))),
              ],
              const SizedBox(height: 24),
              Text(
                'Source: Ministry of Health, Malawi. (2023). Malawi Standard Treatment Guidelines (6th ed.), incorporating the Malawi Essential Medicines List (MEML). Lilongwe: Ministry of Health. p. $_pagePrintedPage',
                style: TextStyle(fontSize: 12, color: fg, fontStyle: FontStyle.italic),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // In-book search view.
  Widget _buildSearch() {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(12),
          child: TextField(
            controller: _searchController,
            decoration: const InputDecoration(hintText: 'Search the book...'),
            onSubmitted: (_) => _runBookSearch(),
          ),
        ),
        Expanded(
          child: _searchResults.isEmpty
            ? const Center(child: Text('Start typing to search the book.'))
            : ListView.builder(
                itemCount: _searchResults.length,
                itemBuilder: (context, i) {
                  final r = _searchResults[i];
                  return ListTile(
                    title: Text('${r['section']} - ${r['sectionTitle']}'),
                    subtitle: Text('${r['chapterTitle']} - block: ${r['blockType']}'),
                    onTap: () => _openSearchResult(r),
                  );
                },
              ),
        ),
      ],
    );
  }

  // Reader controls.
  Widget _buildReaderControls() {
    return SafeArea(
      top: false,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                IconButton(onPressed: _goToPrevSection, icon: const Icon(Icons.chevron_left), tooltip: 'Previous'),
                Text('Chapter ${_chapterNumber ?? ''} · p. $_pagePrintedPage', style: const TextStyle(fontSize: 12)),
                IconButton(onPressed: _goToNextSection, icon: const Icon(Icons.chevron_right), tooltip: 'Next'),
              ],
            ),
            const SizedBox(height: 4),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                IconButton(onPressed: () => setState(() => _fontSize = (_fontSize - 2).clamp(12.0, 28.0)), icon: const Icon(Icons.text_decrease)),
                IconButton(onPressed: () => setState(() => _fontSize = (_fontSize + 2).clamp(12.0, 28.0)), icon: const Icon(Icons.text_increase)),
                IconButton(
                  onPressed: _toggleBookmark,
                  icon: Icon(_bookmarks.contains('$_chapterNumber:$_sectionIndex') ? Icons.bookmark : Icons.bookmark_border),
                ),
                IconButton(onPressed: _speakCurrentBlock, icon: const Icon(Icons.volume_up)),
                IconButton(onPressed: () => setState(() => _showSearch = !_showSearch), icon: const Icon(Icons.search)),
                IconButton(onPressed: () => setState(() => _themeName = _themeName == 'light' ? 'dark' : _themeName == 'dark' ? 'sepia' : 'light'), icon: const Icon(Icons.brightness_medium)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
