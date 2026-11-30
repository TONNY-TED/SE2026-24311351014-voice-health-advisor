// Guidelines PDF viewer: Malawi Standard Treatment Guidelines (6th ed, 2023).
//
// Renders the bundled PDF with pinch-to-zoom, page scrolling, a page indicator
// ("Page X of N"), jump-to-page and a citation/disclaimer dialog.

import 'package:material_ui/material_ui.dart';
import 'package:pdfx/pdfx.dart';

import '../constants/guidelines_constants.dart';
import '../services/guidelines_service.dart';

class GuidelinesPdfViewerScreen extends StatefulWidget {
  const GuidelinesPdfViewerScreen({
    super.key,
    required this.document,
    this.initialPage = 1,
    this.service,
  });

  final Future<PdfDocument> document;
  final int initialPage;
  final GuidelinesService? service;

  @override
  State<GuidelinesPdfViewerScreen> createState() =>
      _GuidelinesPdfViewerScreenState();
}

class _GuidelinesPdfViewerScreenState extends State<GuidelinesPdfViewerScreen> {
  late final PdfControllerPinch _pdfController;
  final TextEditingController _pageInput = TextEditingController();
  FocusNode? _pageFocusNode;

  PdfDocument? _document;
  int? _pageCount;
  late int _currentPage;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _pageFocusNode = FocusNode();
    _currentPage =
        widget.initialPage.clamp(1, GuidelinesConstants.printedPageCount);
    _pageInput.text = _currentPage.toString();

    _pdfController = PdfControllerPinch(
      document: widget.document,
      initialPage: _currentPage,
    );

    widget.document.then((document) {
      if (!mounted) {
        // The viewer was closed before the document finished opening.
        document.close();
        return;
      }
      _document = document;
      final count = document.pagesCount;
      setState(() {
        _pageCount = count;
        // A saved page can be out of range if the PDF was replaced.
        if (_currentPage > count) {
          _currentPage = 1;
          _pageInput.text = '1';
        }
      });
      (widget.service ?? GuidelinesService.instance).saveLastPage(_currentPage);
    }).catchError((Object _) {
      if (mounted) setState(() => _failed = true);
    });
  }

  @override
  void dispose() {
    _pageFocusNode?.dispose();
    _pageInput.dispose();
    _pdfController.dispose();
    _document?.close();
    super.dispose();
  }

  Future<void> _goToPage(int page) async {
    // Hide the keyboard so the page becomes visible straight away.
    FocusScope.of(context).unfocus();

    final count = _pageCount;
    debugPrint('[GUIDELINES] jump page=$page current=$_currentPage '
        'count=$count controllerPages=${_pdfController.pagesCount}');
    if (count == null) {
      _showMessage('The document is still opening. Please wait a moment.');
      return;
    }
    final target = page.clamp(1, count);

    var moved = false;
    try {
      // animateToPage is 1-based (jumpToPage is off by one in pdfx 2.11.1).
      await _pdfController.animateToPage(
        pageNumber: target,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeInOut,
      );
      moved = true;
      debugPrint('[GUIDELINES] animateToPage ok -> matrix=${_pdfController.value}');
    } catch (error) {
      moved = false;
      debugPrint('[GUIDELINES] animateToPage failed: $error');
    }

    if (!moved) {
      // Fallback: set the transformation matrix for the page directly.
      try {
        final matrix =
            _pdfController.calculatePageFitMatrix(pageNumber: target);
        debugPrint('[GUIDELINES] fallback matrix=$matrix');
        if (matrix != null) {
          _pdfController.value = matrix;
          moved = true;
        }
      } catch (error) {
        moved = false;
        debugPrint('[GUIDELINES] fallback failed: $error');
      }
    }

    if (!mounted) return;
    debugPrint('[GUIDELINES] moved=$moved value=${_pdfController.value} '
        'page=${_pdfController.page} visible=${_pdfController.visiblePages.keys}');
    if (!moved) {
      _showMessage('Could not open page $target. Please try again.');
      return;
    }
    setState(() {
      _currentPage = target;
      _pageInput.text = target.toString();
    });
    await (widget.service ?? GuidelinesService.instance).saveLastPage(target);
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  void _jumpFromInput() {
    final page = int.tryParse(_pageInput.text.trim());
    if (page != null) {
      _goToPage(page);
    } else {
      _pageInput.text = _currentPage.toString();
    }
  }

  void _showCitation() {
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('About these guidelines'),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(GuidelinesConstants.fullCitation),
              const SizedBox(height: 12),
              Text(GuidelinesConstants.disclaimer),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        centerTitle: true,
        title: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Guidelines'),
            Text(
              'Page $_currentPage of ${_pageCount ?? GuidelinesConstants.printedPageCount}',
              style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w400),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.info_outline),
            tooltip: 'Citation and disclaimer',
            onPressed: _showCitation,
          ),
        ],
      ),
      body: _buildBody(),
      bottomNavigationBar: _failed
          ? null
          : SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(8, 4, 8, 8),
                child: Row(
                  children: [
                    IconButton(
                      tooltip: 'Previous page',
                      onPressed: _currentPage > 1
                          ? () => _goToPage(_currentPage - 1)
                          : null,
                      icon: const Icon(Icons.chevron_left),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: FilledButton(
                        onPressed: _jumpFromInput,
                        style: FilledButton.styleFrom(
                          minimumSize: const Size(56, 44),
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                        ),
                        child: const Text('Go'),
                      ),
                    ),
                    Expanded(
                      child: Center(
                        child: SizedBox(
                          width: 96,
                          child: TextField(
                            controller: _pageInput,
                            focusNode: _pageFocusNode,
                            textAlign: TextAlign.center,
                            keyboardType: TextInputType.number,
                            textInputAction: TextInputAction.go,
                            decoration: const InputDecoration(
                              isDense: true,
                              labelText: 'Page',
                              border: OutlineInputBorder(),
                            ),
                            onSubmitted: (_) => _jumpFromInput(),
                            // Select the number on tap so typing replaces it.
                            onTap: () {
                              _pageFocusNode?.requestFocus();
                              _pageInput.selection = TextSelection(
                                baseOffset: 0,
                                extentOffset: _pageInput.text.length,
                              );
                            },
                          ),
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Next page',
                      onPressed: _pageCount == null || _currentPage < _pageCount!
                          ? () => _goToPage(_currentPage + 1)
                          : null,
                      icon: const Icon(Icons.chevron_right),
                    ),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _buildBody() {
    return FutureBuilder<PdfDocument>(
      future: widget.document,
      builder: (context, snapshot) {
        if (snapshot.hasError || _failed) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.error_outline, size: 40),
                  const SizedBox(height: 12),
                  const Text(
                    'Could not open the Guidelines PDF.',
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('Back'),
                  ),
                ],
              ),
            ),
          );
        }

        if (snapshot.connectionState != ConnectionState.done) {
          return const Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                CircularProgressIndicator(),
                SizedBox(height: 12),
                Text('Opening guidelines...'),
              ],
            ),
          );
        }

        return PdfViewPinch(
          controller: _pdfController,
          onPageChanged: (page) {
            if (!mounted) return;
            setState(() {
              _currentPage = page;
              _pageInput.text = page.toString();
            });
            (widget.service ?? GuidelinesService.instance).saveLastPage(page);
          },
        );
      },
    );
  }
}
