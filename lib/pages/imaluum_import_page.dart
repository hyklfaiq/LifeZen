import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../services/imaluum/imaluum_exam_slip.dart';
import '../services/imaluum/imaluum_exams.dart';
import '../services/imaluum/imaluum_timetable.dart';

/// Imports the class timetable.
class ImaluumImportPage extends StatelessWidget {
  const ImaluumImportPage({super.key, required this.onImport});

  final Future<int> Function(List<ImaluumMeeting> meetings) onImport;

  @override
  Widget build(BuildContext context) => _PortalImportPage<ImaluumMeeting>(
    path: '/MyAcademic/schedule',
    pageName: 'Class Timetable',
    noun: 'timetable',
    headerWords: const ['code', 'day', 'time'],
    itemName: (count) => count == 1 ? 'meeting' : 'meetings',
    nothingFound: 'No class meetings found.',
    parse: (tables, _) =>
        (const ImaluumTimetableParser().parseTables(tables), null),
    onImport: (meetings) async {
      final added = await onImport(meetings);
      return added == 0
          ? 'Your timetable is already up to date.'
          : 'Imported $added class ${added == 1 ? 'meeting' : 'meetings'}.';
    },
  );
}

/// Imports the final exam schedule.
class ImaluumExamImportPage extends StatelessWidget {
  const ImaluumExamImportPage({super.key, required this.onImport});

  final Future<({int added, int updated})> Function(List<ImaluumExam> exams)
  onImport;

  @override
  Widget build(BuildContext context) => _PortalImportPage<ImaluumExam>(
    path: '/MyAcademic/final-exam',
    pageName: 'Final Exam page',
    noun: 'exam schedule',
    headerWords: const ['code', 'date', 'time'],
    itemName: (count) => count == 1 ? 'exam' : 'exams',
    nothingFound: 'No exams found.',
    // The Print button opens the first one. Sometimes only one of them works.
    slipPaths: const ['/MyAcademic/ExamPrint', '/examslip'],
    parse: (tables, slip) {
      final reading = const ImaluumExamSlipParser()
          .parse(slip ?? '')
          .orElse(const ImaluumExamParser().parseTables(tables));
      final note = [
        ?reading.note,
        if (reading.exams.any((e) => e.session != null))
          'The exam slip could not be read, so some times only say AM or PM.',
      ].join(' ');
      return (reading.exams, note.isEmpty ? null : note);
    },
    onImport: (exams) async {
      final (:added, :updated) = await onImport(exams);
      if (added + updated == 0) return 'Your exams are already up to date.';
      return [
        if (added > 0) 'Added $added ${added == 1 ? 'exam' : 'exams'}.',
        if (updated > 0) 'Updated $updated ${updated == 1 ? 'exam' : 'exams'}.',
        if (exams.any((e) => e.session != null))
          'Tap an exam to set its exact time.',
      ].join(' ');
    },
  );
}

/// Opens one i-Ma'luum page in a WebView, where the student signs in, and
/// reads its table once it appears.
class _PortalImportPage<T> extends StatefulWidget {
  const _PortalImportPage({
    required this.path,
    required this.pageName,
    required this.noun,
    required this.headerWords,
    required this.itemName,
    required this.nothingFound,
    required this.parse,
    required this.onImport,
    this.slipPaths = const [],
  });

  final String path;

  /// The page's name on the portal.
  final String pageName;

  /// What the page holds, for use inside a sentence.
  final String noun;

  /// Lower-case words that together identify the table's header row.
  final List<String> headerWords;

  final String Function(int count) itemName;
  final String nothingFound;

  /// Returns the items, and a note about rows that were left out.
  final (List<T>, String?) Function(
    List<Map<String, dynamic>> tables,
    String? slip,
  )
  parse;

  /// PDF versions of the page, tried in order. The first that opens is passed
  /// to [parse].
  final List<String> slipPaths;

  /// Saves the items and returns the message to show.
  final Future<String> Function(List<T> items) onImport;

  @override
  State<_PortalImportPage<T>> createState() => _PortalImportPageState<T>();
}

class _PortalImportPageState<T> extends State<_PortalImportPage<T>> {
  static const _portalHost = 'imaluum.iium.edu.my';

  /// Signed-out users are sent to the IIUM sign-in page, which returns them
  /// here afterwards.
  late final _pageUrl = Uri.https(_portalHost, widget.path);

  late final WebViewController _controller;

  bool _loading = true;
  bool _extracting = false;


  bool _pageDetected = false;

  /// On the portal itself, not on the IIUM sign-in page.
  bool _onPortal = false;

  /// The home page is only skipped once, so it can never cause a loop.
  bool _skippedHome = false;

  Timer? _autoTimer;


  int _pageSerial = 0;

  bool _polling = false;

  List<T> _items = const [];

  /// About rows that were left out of [_items].
  String? _note;

  bool get _hasRead => _items.isNotEmpty || _note != null;

  @override
  void initState() {
    super.initState();

    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setNavigationDelegate(
        NavigationDelegate(
          onPageStarted: (_) {
            if (mounted) {
              setState(() {
                _loading = true;
                // Fresh page: drop the previous read so the poller picks
                // up the new table instead of keeping a stale count.
                _items = const [];
                _note = null;
                _pageSerial += 1;
              });
              // Restart polling for the newly loading page. Gentle 5s
              // cadence so the portal server is never hammered.
              _autoTimer ??= Timer.periodic(
                const Duration(seconds: 5),
                (_) => _autoPoll(),
              );
              _autoPoll();
            }
          },
          onPageFinished: (url) {
            if (mounted) {
              final uri = Uri.tryParse(url);
              setState(() {
                _loading = false;
                _onPortal = uri?.host == _portalHost;
              });
              // In case signing in ends on the portal's home page.
              if (_onPortal &&
                  !_skippedHome &&
                  const {'', '/', '/home'}.contains(uri!.path)) {
                _skippedHome = true;
                _openPage();
                return;
              }
              // Try a read right away; the periodic poll below covers
              // client-side navigation and late-rendered tables.
              _autoPoll();
            }
          },
        ),
      )
      ..loadRequest(_pageUrl);

    _autoTimer = Timer.periodic(
      // Gentle cadence: the poller backs off further once a reading
      // succeeds, and stops entirely (see _autoPoll).
      const Duration(seconds: 5),
      (_) => _autoPoll(),
    );
  }

  void _openPage() => _controller.loadRequest(_pageUrl);

  @override
  void dispose() {
    _autoTimer?.cancel();
    super.dispose();
  }

  /// Lightweight poller: cheap page-path gate first (no DOM scan off the
  /// timetable, so SSO/CAPTCHA/dashboard pages cost nothing), at most one
  /// poll at a time, and the timer parks once a reading succeeds.
  Future<void> _autoPoll() async {
    if (!mounted || _loading || _extracting || _polling) return;
    if (_hasRead) return;
    _polling = true;
    try {
      int signal;
      try {
        signal = await _pageSignal();
      } catch (_) {
        return;
      }
      if (!mounted || _hasRead) return;

      final onPage = signal > 0;
      if (onPage != _pageDetected) {
        setState(() {
          _pageDetected = onPage;
        });
      }
      if (signal != 2) return;

      final serial = _pageSerial;

      await _extract(automatic: true, skipPageCheck: true, serial: serial);
      if (!mounted || serial != _pageSerial) return;
    } finally {
      _polling = false;
    }
  }

  /// Opens the script and tells it which page and table to look for.
  String _scriptSetup() =>
      '(function () {\n'
      '  const pagePath = ${jsonEncode(widget.path.toLowerCase())};\n'
      '  const headerWords = ${jsonEncode(widget.headerWords)};\n';

  /// 2 when the table is there, 1 when only the page is, otherwise 0.
  Future<int> _pageSignal() async {
    final probe = '${_scriptSetup()}${r'''
  const path = (window.location.pathname || '').toLowerCase();
  const onPage = path.indexOf(pagePath) === 0;
  const tables = Array.from(document.querySelectorAll('table'));
  for (const table of tables) {
    const rows = Array.from(table.querySelectorAll('tr')).filter(
      (row) => row.closest('table') === table
    );
    for (const row of rows) {
      const cells = Array.from(row.children).filter(
        (child) => child.tagName === 'TD' || child.tagName === 'TH'
      );
      // textContent instead of innerText: innerText forces a layout
      // reflow of the timetable on every poll, which can freeze the page.
      const text = cells
        .map((cell) => cell.textContent || '')
        .join(' ')
        .toLowerCase();
      if (
        headerWords.every((word) => text.indexOf(word) !== -1)
      ) {
        return 2;
      }
    }
  }
  if (onPage) return 1;
  return 0;
})()
'''}';
    final response = await _controller
        .runJavaScriptReturningResult(probe)
        .timeout(const Duration(seconds: 8));
    var text = response.toString().trim();
    if (text.length >= 2 && text.startsWith('"') && text.endsWith('"')) {
      text = text.substring(1, text.length - 1);
    }
    return int.tryParse(text) ?? 0;
  }

  Future<void> _extract(
      {bool automatic = false,
      bool skipPageCheck = false,
      int? serial}) async {
    if (_extracting) return;

    if (!skipPageCheck && !await _isOnPage()) {
      // Automatic reads stay silent off the schedule page (the user may
      // still be signing in); manual taps keep the guidance message.
      if (!automatic && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Open ${widget.pageName} before reading it.'),
          ),
        );
      }

      return;
    }

    if (mounted) {
      setState(() {
        _extracting = true;
      });
    }

    try {
      final script = '${_scriptSetup()}${r'''
  const tables = Array.from(
    document.querySelectorAll('table')
  );

  const output = []

  // Find semester from the page.
  //
  // Example text on i-Ma'luum:
  // "Schedule Sem 1, 2026/2027"
  //
  // We only keep:
  // "Sem 1, 2026/2027"
  const bodyText = document.body.innerText || '';

  const semesterMatch = bodyText.match(
    /Schedule\s+sem\s+\d+\s*,?\s*\d{4}\s*\/\s*\d{4}/i
  );

  let semester = '';

  if (semesterMatch) {
    semester = semesterMatch[0]
      .replace(/^Schedule\s*/i, '')
      .trim();

    // Make the formatting consistent.
    semester = semester.replace(
      /^sem\s+/i,
      'Sem '
    );
  }

  for (const table of tables) {
    // Only rows that belong to this table itself: each nested table is
    // visited again on its own turn, so its rows must not leak into the
    // outer table. Without this filter an outer row merges its cell text
    // with every nested cell, collapsing two subjects into one row and
    // hiding the next subject entirely.
    const rows = Array.from(
      table.querySelectorAll('tr')
    ).filter((row) => row.closest('table') === table);

    // Direct cell children only, so a cell that holds a nested table
    // does not leak the nested cells into this row.
    const directCells = (row) =>
      Array.from(row.children).filter(
        (child) => child.tagName === 'TD' || child.tagName === 'TH'
      );

    const cellText = (cell) =>
      (cell.innerText || cell.textContent || '').trim();

    if (rows.length === 0) {
      continue;
    }

    let headerIndex = -1;

    for (let i = 0; i < rows.length; i++) {
      const values = directCells(rows[i]).map(cellText);

      const text = values.join(' ').toLowerCase();

      if (headerWords.every((word) => text.includes(word))) {
        headerIndex = i;
        break;
      }
    }

    if (headerIndex === -1) {
      continue;
    }

    const headers = directCells(rows[headerIndex]).map(cellText);

    // Expand rowspan/colspan so every data row carries the full column
    // count. A subject that shares a cell with the row above (course
    // block, shared venue) or whose empty cell was absorbed by a span
    // otherwise shifts every value left: its day/time land in the wrong
    // columns and fail to parse, and the same block hides the next
    // subject's cells as well.
    const dataRows = [];
    const active = [];

    for (
      let i = headerIndex + 1;
      i < rows.length;
      i++
    ) {
      const cells = directCells(rows[i]);

      if (cells.length === 0) {
        continue;
      }

      const values = [];
      let domIndex = 0;

      for (let col = 0; domIndex < cells.length; col++) {
        const carried = active[col];

        if (carried && carried.left > 0) {
          carried.left -= 1;
          values.push(carried.value);

          if (carried.left <= 0) {
            active[col] = undefined;
          }

          continue;
        }

        const cell = cells[domIndex++];

        const text = cellText(cell);

        const rowSpan = Math.max(
          1,
          parseInt(cell.getAttribute('rowspan') || '1', 10) || 1
        );

        const colSpan = Math.max(
          1,
          parseInt(cell.getAttribute('colspan') || '1', 10) || 1
        );

        for (let k = 0; k < colSpan; k++) {
          active[col + k] = rowSpan > 1
            ? { value: text, left: rowSpan - 1 }
            : undefined;
          values.push(text);
        }

        col += colSpan - 1;
      }

      // Carry spanned values from the row above into trailing columns.
      for (let col = values.length; col < active.length; col++) {
        const carried = active[col];

        if (carried && carried.left > 0) {
          carried.left -= 1;
          values.push(carried.value);

          if (carried.left <= 0) {
            active[col] = undefined;
          }
        } else {
          break;
        }
      }

      dataRows.push(values);
    }

    if (
      headers.length > 0 &&
      dataRows.length > 0
    ) {
      output.push({
        headers: headers,
        rows: dataRows,
        semester: semester
      });
    }
  }

  return JSON.stringify(output);
})()
'''}';

      final response = await _controller
          .runJavaScriptReturningResult(script)
          .timeout(const Duration(seconds: 15));

      final decoded = _decode(response);

      if (decoded is! List) {
        throw const FormatException('Invalid table data');
      }

      final tables = decoded
          .map<Map<String, dynamic>>(
            (item) => Map<String, dynamic>.from(item as Map),
          )
          .toList();

      final slip = await _readSlip();
      final (items, note) = widget.parse(tables, slip);

      if (!mounted || (serial != null && serial != _pageSerial)) {
        return;
      }

      setState(() {
        _items = items;
        _note = note;
      });

      // First valid read: park the auto-poller so the portal is left alone.
      // Navigation restarts it; the AppBar button re-reads on demand.
      if (automatic && _hasRead) {
        _autoTimer?.cancel();
        _autoTimer = null;
      }

      if (!_hasRead && !automatic) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              '${widget.nothingFound} Open ${widget.pageName}, then try again.',
            ),
          ),
        );
      }
    } catch (error) {
      if (!mounted) {
        return;
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Could not read this ${widget.noun}. '
            'Please open ${widget.pageName} and try again.',
          ),
          action: SnackBarAction(label: 'OK', onPressed: () {}),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _extracting = false;
        });
      }
    }
  }

  /// Decodes JSON returned by a script. Android WebView may return it encoded
  /// a second time.
  Object? _decode(Object response) {
    final decoded = jsonDecode(response.toString());
    return decoded is String ? jsonDecode(decoded) : decoded;
  }

  /// Downloads the slip inside the signed-in page, because a WebView cannot
  /// show a PDF. Returns null when none of [_PortalImportPage.slipPaths] works,
  /// so the import can go on without it.
  Future<String?> _readSlip() async {
    if (widget.slipPaths.isEmpty) return null;
    final start =
        '(function () {\n'
        '  const paths = ${jsonEncode(widget.slipPaths)};\n'
        '${r'''
  const state = { done: false, text: null };
  window.lifezenSlip = state;
  (async function () {
    for (const path of paths) {
      const abort = new AbortController();
      const timer = setTimeout(() => abort.abort(), 8000);
      try {
        const response = await fetch(path, { signal: abort.signal });
        const text = new TextDecoder('latin1').decode(
          await response.arrayBuffer()
        );
        if (text.includes('%PDF') && text.includes('(Venue')) {
          state.text = text;
          break;
        }
      } catch (_) {
        // Try the next one.
      } finally {
        clearTimeout(timer);
      }
    }
    state.done = true;
  })();
  return 1;
})()
'''}';
    try {
      await _controller
          .runJavaScriptReturningResult(start)
          .timeout(const Duration(seconds: 8));
      for (var i = 0; i < 36 && mounted; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 500));
        final state = _decode(
          await _controller
              .runJavaScriptReturningResult(
                'JSON.stringify(window.lifezenSlip || { done: true })',
              )
              .timeout(const Duration(seconds: 8)),
        );
        if (state is! Map) return null;
        if (state['done'] == true) return state['text'] as String?;
      }
    } catch (error) {
      debugPrint('Could not read the exam slip: $error');
    }
    return null;
  }

  /// Visible auto-read status
  Widget _buildAutoStatus() {
    final scheme = Theme.of(context).colorScheme;
    late final String text;
    late final bool busy;
    late final IconData icon;
    if (_extracting) {
      text = 'Reading ${widget.noun}…';
      busy = true;
      icon = Icons.sync_outlined;
    } else if (_hasRead) {
      text = [
        if (_items.isEmpty)
          widget.nothingFound
        else
          'Found ${_items.length} ${widget.itemName(_items.length)} '
              '— tap Import below.',
        ?_note,
      ].join(' ');
      busy = false;
      icon = Icons.check_circle_outlined;
    } else if (_pageDetected) {
      text = '${widget.pageName} open — waiting for the table to load…';
      busy = true;
      icon = Icons.hourglass_bottom_outlined;
    } else {
      text = _loading
          ? 'Opening your ${widget.noun}…'
          : _onPortal
          ? 'This is not your ${widget.pageName}.'
          : 'Sign in below. Your ${widget.noun} opens by itself.';
      busy = _loading;
      icon = Icons.info_outlined;
    }
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHighest,
        border: Border(bottom: BorderSide(color: scheme.outlineVariant)),
      ),
      child: Row(
        children: [
          if (busy)
            const SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          else
            Icon(icon, size: 16),
          const SizedBox(width: 8),
          Expanded(child: Text(text)),
          if (_onPortal &&
              !_loading &&
              !_extracting &&
              !_pageDetected &&
              !_hasRead)
            TextButton(
              onPressed: _openPage,
              child: Text('Open ${widget.noun}'),
            ),
        ],
      ),
    );
  }

  Future<bool> _isOnPage() async {
    final currentUrl = await _controller.currentUrl();

    final path = Uri.tryParse(currentUrl ?? '')?.path.toLowerCase() ?? '';

    return path.startsWith(widget.path.toLowerCase());
  }

  Future<void> _import() async {
    if (_items.isEmpty) {
      return;
    }

    final message = await widget.onImport(_items);

    if (!mounted) {
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );

    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Import from i-Ma'luum"),
        actions: [
          IconButton(
            onPressed: (_loading || _extracting) ? null : _extract,
            icon: const Icon(Icons.download_outlined),
            tooltip: 'Re-read ${widget.noun}',
          ),
        ],
        bottom: _loading
            ? const PreferredSize(
                preferredSize: Size.fromHeight(2),
                child: LinearProgressIndicator(),
              )
            : null,
      ),
      floatingActionButton: _items.isEmpty
          ? null
          : FloatingActionButton.extended(
              onPressed: _extracting ? null : _import,
              icon: const Icon(Icons.add_task_outlined),
              label: Text(
                'Import ${_items.length} ${widget.itemName(_items.length)}',
              ),
            ),
      body: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
            child: Text(
              'Sign in directly with IIUM and complete any CAPTCHA yourself. '
              'Your ${widget.noun} then opens and is read automatically. '
              'LifeZen does not read or store your password, cookies, '
              'or authentication tokens.',
            ),
          ),

          _buildAutoStatus(),

          if (_extracting) const LinearProgressIndicator(),

          Expanded(child: WebViewWidget(controller: _controller)),
        ],
      ),
    );
  }
}
