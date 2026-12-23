import 'package:flutter_artist_core/flutter_artist_core.dart';

import '../../core/_core_/_enums_/_enums.dart';
import '../../core/_core_/_precheck_/__precheck.dart';
import '../../core/_core_/_sync_/_block_sync_session_snapshot.dart';
import '../../core/_core_/core.dart';
import '../../core/utils/__utils.dart';

/// Utility class that formats a list of [ExecutionTrace] entries into clean
/// Plain Text or Markdown output suitable for human inspection and AI prompts.
class CodeFlowExportUtils {
  const CodeFlowExportUtils._();

  /// Builds a timestamped export file name (e.g. `code-flow-20261223-214708.md`).
  static String buildFileName({
    required String extension,
    DateTime? timestamp,
  }) {
    final DateTime dt = timestamp ?? DateTime.now();
    final String y = dt.year.toString().padLeft(4, '0');
    final String m = dt.month.toString().padLeft(2, '0');
    final String d = dt.day.toString().padLeft(2, '0');
    final String h = dt.hour.toString().padLeft(2, '0');
    final String min = dt.minute.toString().padLeft(2, '0');
    final String s = dt.second.toString().padLeft(2, '0');
    final String normalizedExt =
        extension.startsWith('.') ? extension.substring(1) : extension;
    return 'code-flow-$y$m$d-$h$min$s.$normalizedExt';
  }

  /// Exports [traces] as structured Plain Text.
  static String toPlainText(
    List<ExecutionTrace> traces, {
    DateTime? exportedAt,
  }) {
    final DateTime now = exportedAt ?? DateTime.now();
    final StringBuffer buffer = StringBuffer();

    buffer.writeln('CODE FLOW INSPECTOR EXPORT');
    buffer.writeln('App: ${FlutterArtist.appConfig.appName}');
    buffer.writeln('Exported At: ${_formatDateTime(now)}');
    buffer.writeln('Total Traces: ${traces.length}');

    if (traces.isEmpty) {
      buffer.writeln();
      buffer.writeln('(No execution traces to export.)');
      return buffer.toString();
    }

    // Overview section matching HTML/Markdown column order.
    buffer.writeln();
    buffer.writeln('OVERVIEW');
    buffer.writeln(
      '  # | Execution Trace | Method, Owner, Info | Trace Step | Type | Flags',
    );
    buffer.writeln('  ${'-' * 74}');
    for (final ExecutionTrace trace in traces) {
      final List<String> flags = _resolveFlags(trace);
      final String flagText = flags.isEmpty ? '-' : flags.join(', ');
      buffer.writeln(
        '  #${trace.id} '
        '| ${trace.getTitle()} '
        '| ${trace.getSubtitle()} '
        '| ${trace.traceSteps.length} '
        '| ${trace.executionTraceType.name} '
        '| $flagText',
      );
    }

    buffer.writeln();
    buffer.writeln('DETAILED TRACES');

    for (final ExecutionTrace trace in traces) {
      buffer.writeln();
      buffer.writeln('=' * 78);
      buffer.writeln(
        '[#${trace.id}] Execution Trace: ${trace.getTitle()} | ${trace.getSubtitle()}',
      );
      buffer.writeln('Type: ${trace.executionTraceType.name}');
      buffer.writeln('Time: ${_formatDateTime(trace.createdDateTime)}');

      final Shelf? shelf = trace.getShelf();
      if (shelf != null) {
        buffer.writeln('Shelf: ${shelf.name}');
      }

      final List<String> flags = _resolveFlags(trace);
      if (flags.isNotEmpty) {
        buffer.writeln('Flags: ${flags.join(', ')}');
      }

      _writeTraceSubtypePlainText(buffer, trace);

      if (trace.traceSteps.isEmpty) {
        buffer.writeln('Trace Step: (none)');
        continue;
      }

      buffer.writeln('Trace Step (${trace.traceSteps.length}):');
      for (final TraceStep step in trace.traceSteps) {
        if (step.traceStepType == TraceStepType.separator) {
          buffer.writeln('  ${'-' * 60}');
          continue;
        }

        final String desc = _htmlToPlainText(step.shortDesc).trim();
        buffer.writeln(
          '  ${step.lineId} [${step.traceStepType.name}] $desc',
        );

        final Map<String, dynamic>? params = step.parameters;
        if (params != null && params.isNotEmpty) {
          for (final MapEntry<String, dynamic> entry in params.entries) {
            buffer.writeln(
              '    - @${entry.key}: ${_formatIndentedValue(entry.value, indent: '      ')}',
            );
          }
        }

        if (step.actionable != null) {
          final Actionable actionable = step.actionable!;
          buffer.writeln('    - @actionable.errCode: ${actionable.errCode}');
          buffer.writeln('    - @actionable.message: ${actionable.message}');
          if (actionable.details != null && actionable.details!.isNotEmpty) {
            buffer.writeln('    - @actionable.details:');
            for (final String detail in actionable.details!) {
              buffer.writeln('      * $detail');
            }
          }
        }

        if (step.blockSyncDiagnosticSnapshot != null) {
          _writeSyncSnapshotPlainText(
            buffer,
            step.blockSyncDiagnosticSnapshot!,
          );
        }

        if (step.hasExtraInfos()) {
          buffer.writeln('    - @extraInfos:');
          for (final String info in step.extraInfos!) {
            buffer.writeln('      * ${_htmlToPlainText(info)}');
          }
        }

        if (step.errorInfo != null) {
          _writeErrorInfoPlainText(buffer, step.errorInfo!);
        }

        if (step.tipDocument != null) {
          buffer.writeln(
            '    - @tipDocument: ${step.tipDocument!.getTitle()}',
          );
        }

        if (step.note != null && step.note!.isNotEmpty) {
          buffer.writeln('    - @note: ${_htmlToPlainText(step.note!)}');
        }
      }
    }

    return buffer.toString();
  }

  /// Exports [traces] as structured Markdown with an overview table and detailed sections.
  static String toMarkdown(
    List<ExecutionTrace> traces, {
    DateTime? exportedAt,
  }) {
    final DateTime now = exportedAt ?? DateTime.now();
    final StringBuffer buffer = StringBuffer();

    buffer.writeln('# Code Flow Inspector Export');
    buffer.writeln();
    buffer.writeln('- **App:** ${FlutterArtist.appConfig.appName}');
    buffer.writeln('- **Exported At:** ${_formatDateTime(now)}');
    buffer.writeln('- **Total Traces:** ${traces.length}');

    if (traces.isEmpty) {
      buffer.writeln();
      buffer.writeln('_No execution traces to export._');
      return buffer.toString();
    }

    // Overview table matching HTML/Plain Text column order.
    buffer.writeln();
    buffer.writeln('## Overview');
    buffer.writeln();
    buffer.writeln(
      '| # | Execution Trace | Method, Owner, Info | Trace Step | Type | Flags |',
    );
    buffer.writeln('| --- | --- | --- | ---: | --- | --- |');
    for (final ExecutionTrace trace in traces) {
      final List<String> flags = _resolveFlags(trace);
      final String flagText = flags.isEmpty ? '-' : flags.join(', ');
      buffer.writeln(
        '| #${trace.id} '
        '| **${_escapeTableCell(trace.getTitle())}** '
        '| `${_escapeTableCell(trace.getSubtitle())}` '
        '| ${trace.traceSteps.length} '
        '| `${trace.executionTraceType.name}` '
        '| $flagText |',
      );
    }

    buffer.writeln();
    buffer.writeln('## Detailed Traces');

    for (final ExecutionTrace trace in traces) {
      buffer.writeln();
      buffer.writeln('---');
      buffer.writeln();
      buffer.writeln(
        '### #${trace.id} —${trace.getTitle()} (`${trace.getSubtitle()}`)',
      );
      buffer.writeln();
      buffer.writeln('- **Type:** `${trace.executionTraceType.name}`');
      buffer.writeln('- **Time:** ${_formatDateTime(trace.createdDateTime)}');

      final Shelf? shelf = trace.getShelf();
      if (shelf != null) {
        buffer.writeln('- **Shelf:** `${shelf.name}`');
      }

      final List<String> flags = _resolveFlags(trace);
      if (flags.isNotEmpty) {
        buffer.writeln('- **Flags:** ${flags.join(', ')}');
      }

      _writeTraceSubtypeMarkdown(buffer, trace);

      if (trace.traceSteps.isEmpty) {
        buffer.writeln();
        buffer.writeln('_No trace steps recorded._');
        continue;
      }

      for (final TraceStep step in trace.traceSteps) {
        buffer.writeln();
        if (step.traceStepType == TraceStepType.separator) {
          buffer.writeln('---');
          continue;
        }

        final String desc = _htmlToMarkdown(step.shortDesc).trim();
        buffer.writeln(
          '#### `${step.lineId}` · `${step.traceStepType.name}`',
        );
        if (desc.isNotEmpty) {
          buffer.writeln();
          buffer.writeln(desc);
        }

        final Map<String, dynamic>? params = step.parameters;
        if (params != null && params.isNotEmpty) {
          buffer.writeln();
          for (final MapEntry<String, dynamic> entry in params.entries) {
            _writeKeyValueMarkdown(buffer, '@${entry.key}', entry.value);
          }
        }

        if (step.actionable != null) {
          final Actionable actionable = step.actionable!;
          buffer.writeln();
          buffer.writeln('- **@actionable.errCode:** `${actionable.errCode}`');
          buffer.writeln('- **@actionable.message:** ${actionable.message}');
          if (actionable.details != null && actionable.details!.isNotEmpty) {
            buffer.writeln('- **@actionable.details:**');
            for (final String detail in actionable.details!) {
              buffer.writeln('  - $detail');
            }
          }
        }

        if (step.blockSyncDiagnosticSnapshot != null) {
          _writeSyncSnapshotMarkdown(
            buffer,
            step.blockSyncDiagnosticSnapshot!,
          );
        }

        if (step.hasExtraInfos()) {
          buffer.writeln();
          buffer.writeln('**Extra Info:**');
          for (final String info in step.extraInfos!) {
            buffer.writeln('- ${_htmlToMarkdown(info)}');
          }
        }

        if (step.errorInfo != null) {
          _writeErrorInfoMarkdown(buffer, step.errorInfo!);
        }

        if (step.tipDocument != null) {
          buffer.writeln();
          buffer.writeln(
            '- **@tipDocument:** ${step.tipDocument!.getTitle()}',
          );
        }

        if (step.note != null && step.note!.isNotEmpty) {
          buffer.writeln();
          buffer.writeln('> **Note:** ${_htmlToMarkdown(step.note!)}');
        }
      }
    }

    return buffer.toString();
  }

  // ===========================================================================
  // SUBTYPE & DETAIL WRITERS
  // ===========================================================================

  static void _writeTraceSubtypePlainText(
    StringBuffer buffer,
    ExecutionTrace trace,
  ) {
    if (trace is MethodCallExecutionTrace) {
      buffer.writeln(
        'Scope: ${trace.isLibMethod ? 'Library Method' : 'User Method'}',
      );
      if (!trace.isLibMethod && trace.funcCallInfo.hasTraceInfo()) {
        final FuncCallInfo info = trace.funcCallInfo;
        buffer.writeln(
          'Location: ${info.filePath ?? ''}:${info.lineNumber ?? '-'}:${info.columnNumber ?? '-'}',
        );
      }
      final Map<String, dynamic>? args = trace.funcCallInfo.arguments;
      if (args == null || args.isEmpty) {
        buffer.writeln('Arguments: None');
      } else {
        buffer.writeln('Arguments:');
        for (final MapEntry<String, dynamic> entry in args.entries) {
          buffer.writeln(
            '  - ${entry.key}:${_formatIndentedValue(entry.value, indent: '    ')}',
          );
        }
      }
    } else if (trace is ExecutionUnitExecutionTrace) {
      buffer.writeln('ExecutionUnitType: ${trace.executionUnitType.name}');
    } else if (trace is EventDispatcherExecutionTrace) {
      buffer.writeln('EventSourceType: ${trace.eventSourceType.name}');
    } else if (trace is NavigationIntentExecutionTrace) {
      buffer.writeln('NavigationIntent: ${trace.navigationIntent.name}');
    }
  }

  static void _writeTraceSubtypeMarkdown(
    StringBuffer buffer,
    ExecutionTrace trace,
  ) {
    if (trace is MethodCallExecutionTrace) {
      buffer.writeln(
        '- **Scope:** ${trace.isLibMethod ? 'Library Method' : 'User Method'}',
      );
      if (!trace.isLibMethod && trace.funcCallInfo.hasTraceInfo()) {
        final FuncCallInfo info = trace.funcCallInfo;
        buffer.writeln(
          '- **Location:** `${info.filePath ?? ''}:${info.lineNumber ?? '-'}:${info.columnNumber ?? '-'}`',
        );
      }
      final Map<String, dynamic>? args = trace.funcCallInfo.arguments;
      buffer.writeln();
      buffer.writeln('**Arguments:**');
      if (args == null || args.isEmpty) {
        buffer.writeln('- _None_');
      } else {
        for (final MapEntry<String, dynamic> entry in args.entries) {
          _writeKeyValueMarkdown(buffer, entry.key, entry.value);
        }
      }
    } else if (trace is ExecutionUnitExecutionTrace) {
      buffer.writeln(
        '- **ExecutionUnitType:** `${trace.executionUnitType.name}`',
      );
    } else if (trace is EventDispatcherExecutionTrace) {
      buffer.writeln(
        '- **EventSourceType:** `${trace.eventSourceType.name}`',
      );
    } else if (trace is NavigationIntentExecutionTrace) {
      buffer.writeln(
        '- **NavigationIntent:** `${trace.navigationIntent.name}`',
      );
    }
  }

  static void _writeSyncSnapshotPlainText(
    StringBuffer buffer,
    BlockSyncDiagnosticSnapshot<Comparable> snapshot,
  ) {
    final BlockViewportSyncConfig syncConfig =
        snapshot.effectiveConfig.viewportSyncConfig;
    buffer.writeln('    - @blockSyncDiagnosticSnapshot:');
    buffer.writeln(
      '      * blockDataState: ${snapshot.blockDataState.toBriefInfo()}',
    );
    buffer.writeln(
      '      * nativeQueryMode: ${snapshot.effectiveConfig.nativeQueryMode.name}',
    );
    buffer.writeln(
      '      * minStrategyOnFullQueryMode: ${syncConfig.minStrategyOnFullQueryMode.name}',
    );
    buffer.writeln(
      '      * minStrategyOnPageableQueryMode: ${syncConfig.minStrategyOnPageableQueryMode.name}',
    );
    buffer.writeln('      * queryHint: ${snapshot.queryHint.name}');
    buffer.writeln(
      '      * provideItemsContext: ${snapshot.provideItemsContext}',
    );
    buffer.writeln(
      '      * parentBlockCurrentItemId: ${snapshot.parentBlockCurrentItemId}',
    );
    buffer.writeln('      * filterCriteria: ${snapshot.filterCriteria}');
    buffer.writeln(
        '      * itemIds (${snapshot.itemIds.length}):${snapshot.itemIds}');
    if (snapshot.syncSessionState != null) {
      final DebugBlockSyncSessionState<Comparable> session =
          snapshot.syncSessionState!;
      buffer.writeln(
        '      * receivedEvents: ${session.receivedEventInfos.length}',
      );
      buffer.writeln(
        '      * effectedItemIds: ${session.getEffectedItemIds()}',
      );
    }
  }

  static void _writeSyncSnapshotMarkdown(
    StringBuffer buffer,
    BlockSyncDiagnosticSnapshot<Comparable> snapshot,
  ) {
    final BlockViewportSyncConfig syncConfig =
        snapshot.effectiveConfig.viewportSyncConfig;
    buffer.writeln();
    buffer.writeln('**Block Sync Snapshot:**');
    buffer.writeln(
      '- `blockDataState`: `${snapshot.blockDataState.toBriefInfo()}`',
    );
    buffer.writeln(
      '- `nativeQueryMode`: `${snapshot.effectiveConfig.nativeQueryMode.name}`',
    );
    buffer.writeln(
      '- `minStrategyOnFullQueryMode`: `${syncConfig.minStrategyOnFullQueryMode.name}`',
    );
    buffer.writeln(
      '- `minStrategyOnPageableQueryMode`: `${syncConfig.minStrategyOnPageableQueryMode.name}`',
    );
    buffer.writeln('- `queryHint`: `${snapshot.queryHint.name}`');
    buffer.writeln(
      '- `provideItemsContext`: `${snapshot.provideItemsContext}`',
    );
    buffer.writeln(
      '- `parentBlockCurrentItemId`: `${snapshot.parentBlockCurrentItemId}`',
    );
    buffer.writeln('- `filterCriteria`: `${snapshot.filterCriteria}`');
    buffer.writeln(
      '- `itemIds` (${snapshot.itemIds.length}): `${snapshot.itemIds}`',
    );
    if (snapshot.syncSessionState != null) {
      final DebugBlockSyncSessionState<Comparable> session =
          snapshot.syncSessionState!;
      buffer.writeln(
        '- `receivedEvents`: `${session.receivedEventInfos.length}`',
      );
      buffer.writeln(
        '- `effectedItemIds`: `${session.getEffectedItemIds()}`',
      );
    }
  }

  static void _writeErrorInfoPlainText(
    StringBuffer buffer,
    ErrorInfo errorInfo,
  ) {
    buffer.writeln('    - @errorMessage: ${errorInfo.errorMessage}');
    final dynamic details = errorInfo.errorDetails;
    if (details is Iterable && details.isNotEmpty) {
      buffer.writeln('    - @errorDetails:');
      for (final dynamic item in details) {
        buffer.writeln('      * $item');
      }
    } else if (details != null && details.toString().isNotEmpty) {
      buffer.writeln('    - @errorDetails: $details');
    }
  }

  static void _writeErrorInfoMarkdown(
    StringBuffer buffer,
    ErrorInfo errorInfo,
  ) {
    buffer.writeln();
    buffer.writeln('**Error Info:**');
    buffer.writeln('- **Message:** ${errorInfo.errorMessage}');
    final dynamic details = errorInfo.errorDetails;
    if (details is Iterable && details.isNotEmpty) {
      buffer.writeln('- **Details:**');
      for (final dynamic item in details) {
        buffer.writeln('  - $item');
      }
    } else if (details != null && details.toString().isNotEmpty) {
      buffer.writeln('- **Details:**');
      buffer.writeln('  ```text');
      for (final String line in details.toString().split('\n')) {
        buffer.writeln('  $line');
      }
      buffer.writeln('  ```');
    }
  }

  // ===========================================================================
  // FORMATTING HELPERS
  // ===========================================================================

  static List<String> _resolveFlags(ExecutionTrace trace) {
    final List<String> flags = [];
    if (trace.hasError()) flags.add('ERROR');
    if (trace.hasEvent()) flags.add('EVENT');
    return flags;
  }

  static String _formatDateTime(DateTime dt) {
    final String y = dt.year.toString().padLeft(4, '0');
    final String m = dt.month.toString().padLeft(2, '0');
    final String d = dt.day.toString().padLeft(2, '0');
    final String h = dt.hour.toString().padLeft(2, '0');
    final String min = dt.minute.toString().padLeft(2, '0');
    final String s = dt.second.toString().padLeft(2, '0');
    return '$y-$m-$d$h:$min:$s';
  }

  static String _htmlToPlainText(String html) {
    final String withNewlines = html.replaceAll(
      RegExp(r'<br\s*/?>', caseSensitive: false),
      '\n',
    );
    return HtmlUtils.removeTags(withNewlines);
  }

  static String _htmlToMarkdown(String html) {
    String result = html.replaceAll(
      RegExp(r'<br\s*/?>', caseSensitive: false),
      '\n',
    );
    result = result.replaceAllMapped(
      RegExp(r'<b>(.*?)</b>', caseSensitive: false, dotAll: true),
      (Match m) => '**${m.group(1) ?? ''}**',
    );
    result = result.replaceAllMapped(
      RegExp(r'<i>(.*?)</i>', caseSensitive: false, dotAll: true),
      (Match m) => '*${m.group(1) ?? ''}*',
    );
    result = result.replaceAllMapped(
      RegExp(r'<code>(.*?)</code>', caseSensitive: false, dotAll: true),
      (Match m) => '`${m.group(1) ?? ''}`',
    );
    return HtmlUtils.removeTags(result);
  }

  static String _formatIndentedValue(
    dynamic value, {
    required String indent,
  }) {
    final String text = value == null ? 'null' : value.toString();
    if (!text.contains('\n')) {
      return text;
    }
    final List<String> lines = text.split('\n');
    return '\n$indent${lines.join('\n$indent')}';
  }

  static void _writeKeyValueMarkdown(
    StringBuffer buffer,
    String key,
    dynamic value,
  ) {
    final String text = value == null ? 'null' : value.toString();
    if (text.contains('\n') || text.contains('`')) {
      buffer.writeln('- **$key:**');
      buffer.writeln('  ```text');
      for (final String line in text.split('\n')) {
        buffer.writeln('  $line');
      }
      buffer.writeln('  ```');
    } else {
      buffer.writeln('- **$key:** `$text`');
    }
  }

  static String _escapeTableCell(String input) {
    return input.replaceAll('|', '\\|').replaceAll('\n', ' ').trim();
  }

  /// Exports [traces] as a self-contained HTML report with inline CSS,
  /// collapsible trace cards, and an embedded "Copy Markdown" button.
  static String toHtml(
    List<ExecutionTrace> traces, {
    DateTime? exportedAt,
  }) {
    final DateTime now = exportedAt ?? DateTime.now();
    final String title =
        'Code Flow Inspector — ${FlutterArtist.appConfig.appName}';
    final String rawMarkdown = toMarkdown(traces, exportedAt: now);
    final StringBuffer buffer = StringBuffer();

    buffer.writeln('<!DOCTYPE html>');
    buffer.writeln('<html lang="en">');
    buffer.writeln('<head>');
    buffer.writeln('<meta charset="UTF-8">');
    buffer.writeln(
      '<meta name="viewport" content="width=device-width, initial-scale=1.0">',
    );
    buffer.writeln('<title>${_escapeHtml(title)}</title>');
    buffer.writeln('<style>');
    buffer.writeln(_htmlStyles);
    buffer.writeln('</style>');
    buffer.writeln('</head>');
    buffer.writeln('<body>');

    // Sticky top header
    buffer.writeln('<header class="topbar">');
    buffer.writeln('  <div class="brand">');
    buffer.writeln('    <span class="title">${_escapeHtml(title)}</span>');
    buffer.writeln(
      '    <span class="meta">Exported: ${_formatDateTime(now)} &middot; ${traces.length} traces</span>',
    );
    buffer.writeln('  </div>');
    buffer.writeln('  <div class="actions">');
    buffer.writeln(
      '    <button type="button" onclick="toggleAll(true)">Expand All</button>',
    );
    buffer.writeln(
      '    <button type="button" onclick="toggleAll(false)">Collapse All</button>',
    );
    buffer.writeln(
      '    <button type="button" class="primary" id="copyMdBtn" onclick="copyMarkdown()">Copy Markdown</button>',
    );
    buffer.writeln('  </div>');
    buffer.writeln('</header>');

    buffer.writeln('<main class="container">');

    if (traces.isEmpty) {
      buffer.writeln(
        '  <div class="empty">No execution traces to export.</div>',
      );
    } else {
      // Overview table matching Markdown/Plain Text column order.
      buffer.writeln('  <section class="card">');
      buffer.writeln('    <h2>Overview</h2>');
      buffer.writeln('    <div class="table-wrap"><table>');
      buffer.writeln(
        '      <thead><tr><th>#</th><th>Execution Trace</th><th>Method, Owner, Info</th><th class="num">Trace Step</th><th>Type</th><th>Flags</th></tr></thead>',
      );
      buffer.writeln('      <tbody>');
      for (final ExecutionTrace trace in traces) {
        final List<String> flags = _resolveFlags(trace);
        final String badges = flags.isEmpty
            ? '<span class="muted">-</span>'
            : flags
                .map(
                  (String f) =>
                      '<span class="badge ${f == 'ERROR' ? 'badge-error' : 'badge-event'}">$f</span>',
                )
                .join(' ');
        buffer.writeln('        <tr>');
        buffer.writeln(
          '          <td><a href="#trace-${trace.id}">#${trace.id}</a></td>',
        );
        buffer.writeln(
          '          <td><strong>${_escapeHtml(trace.getTitle())}</strong></td>',
        );
        buffer.writeln(
          '          <td><code>${_escapeHtml(trace.getSubtitle())}</code></td>',
        );
        buffer.writeln(
          '          <td class="num">${trace.traceSteps.length}</td>',
        );
        buffer.writeln(
          '          <td><code>${_escapeHtml(trace.executionTraceType.name)}</code></td>',
        );
        buffer.writeln('          <td>$badges</td>');
        buffer.writeln('        </tr>');
      }
      buffer.writeln('      </tbody>');
      buffer.writeln('    </table></div>');
      buffer.writeln('  </section>');

      // Detailed traces
      buffer.writeln('  <h2>Detailed Traces</h2>');
      for (final ExecutionTrace trace in traces) {
        final bool hasError = trace.hasError();
        final bool hasEvent = trace.hasEvent();
        final String openAttr = hasError ? ' open' : '';

        buffer.writeln(
          '  <details class="trace${hasError ? ' trace-error' : ''}" id="trace-${trace.id}"$openAttr>',
        );
        buffer.writeln('    <summary>');
        buffer.writeln('      <span class="trace-id">#${trace.id}</span>');
        buffer.writeln(
          '      <span class="trace-title">${_escapeHtml(trace.getTitle())}</span>',
        );
        buffer.writeln(
          '      <code class="trace-sub">${_escapeHtml(trace.getSubtitle())}</code>',
        );
        buffer.writeln(
          '      <span class="chip">${_escapeHtml(trace.executionTraceType.name)}</span>',
        );
        if (hasEvent) {
          buffer.writeln('      <span class="badge badge-event">EVENT</span>');
        }
        if (hasError) {
          buffer.writeln('      <span class="badge badge-error">ERROR</span>');
        }
        buffer.writeln(
          '      <span class="trace-time">${_formatDateTime(trace.createdDateTime)}</span>',
        );
        buffer.writeln('    </summary>');

        buffer.writeln('    <div class="trace-body">');
        final Shelf? shelf = trace.getShelf();
        if (shelf != null) {
          buffer.writeln(
            '      <div class="kv"><strong>Shelf:</strong> <code>${_escapeHtml(shelf.name)}</code></div>',
          );
        }

        _writeTraceSubtypeHtml(buffer, trace);

        if (trace.traceSteps.isEmpty) {
          buffer.writeln(
              '      <div class="muted">No trace steps recorded.</div>');
        } else {
          for (final TraceStep step in trace.traceSteps) {
            if (step.traceStepType == TraceStepType.separator) {
              buffer.writeln('      <hr class="sep">');
              continue;
            }
            _writeTraceStepHtml(buffer, step);
          }
        }

        buffer.writeln('    </div>');
        buffer.writeln('  </details>');
      }
    }

    buffer.writeln('</main>');

    // Embedded Markdown payload for one-click copying
    buffer.writeln(
      '<textarea id="mdPayload" style="display:none">${_escapeHtml(rawMarkdown)}</textarea>',
    );
    buffer.writeln('<script>');
    buffer.writeln(_htmlScripts);
    buffer.writeln('</script>');
    buffer.writeln('</body>');
    buffer.writeln('</html>');

    return buffer.toString();
  }

  static void _writeTraceSubtypeHtml(
    StringBuffer buffer,
    ExecutionTrace trace,
  ) {
    if (trace is MethodCallExecutionTrace) {
      buffer.writeln(
        '      <div class="kv"><strong>Scope:</strong> ${trace.isLibMethod ? 'Library Method' : 'User Method'}</div>',
      );
      if (!trace.isLibMethod && trace.funcCallInfo.hasTraceInfo()) {
        final FuncCallInfo info = trace.funcCallInfo;
        buffer.writeln(
          '      <div class="kv"><strong>Location:</strong> <code>${_escapeHtml(info.filePath ?? '')}:${info.lineNumber ?? '-'}:${info.columnNumber ?? '-'}</code></div>',
        );
      }
      final Map<String, dynamic>? args = trace.funcCallInfo.arguments;
      if (args != null && args.isNotEmpty) {
        buffer
            .writeln('      <div class="kv"><strong>Arguments:</strong></div>');
        buffer.writeln('      <ul class="params">');
        for (final MapEntry<String, dynamic> entry in args.entries) {
          _writeKeyValueHtml(buffer, entry.key, entry.value);
        }
        buffer.writeln('      </ul>');
      }
    } else if (trace is ExecutionUnitExecutionTrace) {
      buffer.writeln(
        '      <div class="kv"><strong>ExecutionUnitType:</strong> <code>${_escapeHtml(trace.executionUnitType.name)}</code></div>',
      );
    } else if (trace is EventDispatcherExecutionTrace) {
      buffer.writeln(
        '      <div class="kv"><strong>EventSourceType:</strong> <code>${_escapeHtml(trace.eventSourceType.name)}</code></div>',
      );
    } else if (trace is NavigationIntentExecutionTrace) {
      buffer.writeln(
        '      <div class="kv"><strong>NavigationIntent:</strong> <code>${_escapeHtml(trace.navigationIntent.name)}</code></div>',
      );
    }
  }

  static void _writeTraceStepHtml(
    StringBuffer buffer,
    TraceStep step,
  ) {
    final bool hasErr = step.errorInfo != null;
    buffer.writeln(
      '      <div class="step${hasErr ? ' step-error' : ''}">',
    );
    buffer.writeln('        <div class="step-head">');
    buffer.writeln(
      '          <span class="line-id">${_escapeHtml(step.lineId)}</span>',
    );
    buffer.writeln(
      '          <span class="chip">${_escapeHtml(step.traceStepType.name)}</span>',
    );
    buffer.writeln('        </div>');

    final String desc = _htmlToSafeHtml(step.shortDesc).trim();
    if (desc.isNotEmpty) {
      buffer.writeln('        <div class="step-desc">$desc</div>');
    }

    final Map<String, dynamic>? params = step.parameters;
    if (params != null && params.isNotEmpty) {
      buffer.writeln('        <ul class="params">');
      for (final MapEntry<String, dynamic> entry in params.entries) {
        _writeKeyValueHtml(buffer, '@${entry.key}', entry.value);
      }
      buffer.writeln('        </ul>');
    }

    if (step.actionable != null) {
      final Actionable actionable = step.actionable!;
      buffer.writeln('        <div class="callout">');
      buffer.writeln(
        '          <div><strong>@actionable.errCode:</strong> <code>${_escapeHtml('${actionable.errCode}')}</code></div>',
      );
      buffer.writeln(
        '          <div><strong>@actionable.message:</strong> ${_escapeHtml(actionable.message ?? "")}</div>',
      );
      if (actionable.details != null && actionable.details!.isNotEmpty) {
        buffer.writeln('          <ul>');
        for (final String detail in actionable.details!) {
          buffer.writeln('            <li>${_escapeHtml(detail)}</li>');
        }
        buffer.writeln('          </ul>');
      }
      buffer.writeln('        </div>');
    }

    if (step.blockSyncDiagnosticSnapshot != null) {
      final BlockSyncDiagnosticSnapshot<Comparable> snap =
          step.blockSyncDiagnosticSnapshot!;
      final BlockViewportSyncConfig syncConfig =
          snap.effectiveConfig.viewportSyncConfig;
      buffer.writeln('        <div class="callout">');
      buffer.writeln('          <strong>Block Sync Snapshot</strong>');
      buffer.writeln('          <ul class="params">');
      _writeKeyValueHtml(
          buffer, 'blockDataState', snap.blockDataState.toBriefInfo());
      _writeKeyValueHtml(
          buffer, 'nativeQueryMode', snap.effectiveConfig.nativeQueryMode.name);
      _writeKeyValueHtml(buffer, 'minStrategyOnFullQueryMode',
          syncConfig.minStrategyOnFullQueryMode.name);
      _writeKeyValueHtml(buffer, 'minStrategyOnPageableQueryMode',
          syncConfig.minStrategyOnPageableQueryMode.name);
      _writeKeyValueHtml(buffer, 'queryHint', snap.queryHint.name);
      _writeKeyValueHtml(
          buffer, 'provideItemsContext', snap.provideItemsContext);
      _writeKeyValueHtml(
          buffer, 'parentBlockCurrentItemId', snap.parentBlockCurrentItemId);
      _writeKeyValueHtml(buffer, 'filterCriteria', snap.filterCriteria);
      _writeKeyValueHtml(
          buffer, 'itemIds (${snap.itemIds.length})', snap.itemIds);
      if (snap.syncSessionState != null) {
        _writeKeyValueHtml(buffer, 'receivedEvents',
            snap.syncSessionState!.receivedEventInfos.length);
        _writeKeyValueHtml(buffer, 'effectedItemIds',
            snap.syncSessionState!.getEffectedItemIds());
      }
      buffer.writeln('          </ul>');
      buffer.writeln('        </div>');
    }

    if (step.hasExtraInfos()) {
      buffer.writeln('        <div class="callout">');
      buffer.writeln('          <strong>Extra Info</strong>');
      buffer.writeln('          <ul>');
      for (final String info in step.extraInfos!) {
        buffer.writeln('            <li>${_htmlToSafeHtml(info)}</li>');
      }
      buffer.writeln('          </ul>');
      buffer.writeln('        </div>');
    }

    if (step.errorInfo != null) {
      final ErrorInfo err = step.errorInfo!;
      buffer.writeln('        <div class="callout callout-error">');
      buffer.writeln(
        '          <div><strong>Error:</strong> ${_escapeHtml(err.errorMessage)}</div>',
      );
      final dynamic details = err.errorDetails;
      if (details is Iterable && details.isNotEmpty) {
        buffer.writeln('          <ul>');
        for (final dynamic item in details) {
          buffer.writeln('            <li>${_escapeHtml('$item')}</li>');
        }
        buffer.writeln('          </ul>');
      } else if (details != null && details.toString().isNotEmpty) {
        buffer
            .writeln('          <pre>${_escapeHtml(details.toString())}</pre>');
      }
      buffer.writeln('        </div>');
    }

    if (step.tipDocument != null) {
      buffer.writeln(
        '        <div class="kv"><strong>@tipDocument:</strong> ${_escapeHtml(step.tipDocument!.getTitle())}</div>',
      );
    }

    if (step.note != null && step.note!.isNotEmpty) {
      buffer.writeln(
        '        <div class="note"><strong>Note:</strong> ${_htmlToSafeHtml(step.note!)}</div>',
      );
    }

    buffer.writeln('      </div>');
  }

  static void _writeKeyValueHtml(
    StringBuffer buffer,
    String key,
    dynamic value,
  ) {
    final String text = value == null ? 'null' : value.toString();
    if (text.contains('\n')) {
      buffer.writeln(
        '<li><span class="k">${_escapeHtml(key)}:</span><pre>${_escapeHtml(text)}</pre></li>',
      );
    } else {
      buffer.writeln(
        '<li><span class="k">${_escapeHtml(key)}:</span> <code>${_escapeHtml(text)}</code></li>',
      );
    }
  }

  static String _escapeHtml(String input) {
    return input
        .replaceAll('&', '&amp;')
        .replaceAll('<', '&lt;')
        .replaceAll('>', '&gt;')
        .replaceAll('"', '&quot;')
        .replaceAll("'", '&#39;');
  }

  /// Preserves basic formatting tags (`<b>`, `<i>`, `<code>`, `<br>`) while
  /// escaping everything else so raw log payloads render safely in HTML.
  static String _htmlToSafeHtml(String html) {
    final String escaped = _escapeHtml(html);
    return escaped
        .replaceAll(RegExp(r'&lt;br\s*/?&gt;', caseSensitive: false), '<br>')
        .replaceAll(RegExp(r'&lt;b&gt;', caseSensitive: false), '<b>')
        .replaceAll(RegExp(r'&lt;/b&gt;', caseSensitive: false), '</b>')
        .replaceAll(RegExp(r'&lt;i&gt;', caseSensitive: false), '<i>')
        .replaceAll(RegExp(r'&lt;/i&gt;', caseSensitive: false), '</i>')
        .replaceAll(RegExp(r'&lt;code&gt;', caseSensitive: false), '<code>')
        .replaceAll(RegExp(r'&lt;/code&gt;', caseSensitive: false), '</code>');
  }

  static const String _htmlStyles = '''
:root {
  --bg: #f6f7fb;
  --surface: #ffffff;
  --surface-2: #f0f2f7;
  --trace-head-bg: #e3e8f4;
  --text: #1c2026;
  --muted: #5f6876;
  --border: #dfe3ec;
  --primary: #3b5bdb;
  --primary-soft: rgba(59, 91, 219, 0.12);
  --error: #c92a2a;
  --error-soft: rgba(201, 42, 42, 0.08);
  --event: #d9480f;
  --event-soft: rgba(217, 72, 15, 0.10);
  --mono: ui-monospace, SFMono-Regular, Menlo, Monaco, Consolas, "Courier New", monospace;
}
@media (prefers-color-scheme: dark) {
  :root {
    --bg: #111318;
    --surface: #181b22;
    --surface-2: #222631;
    --trace-head-bg: #262d3d;
    --text: #e6e9ef;
    --muted: #98a2b3;
    --border: #2c3140;
    --primary: #748ffc;
    --primary-soft: rgba(116, 143, 252, 0.16);
    --error: #ff6b6b;
    --error-soft: rgba(255, 107, 107, 0.12);
    --event: #ff922b;
    --event-soft: rgba(255, 146, 43, 0.14);
  }
}
* { box-sizing: border-box; }
body {
  margin: 0;
  font-family: -apple-system, BlinkMacSystemFont, "Segoe UI", Roboto, sans-serif;
  background: var(--bg);
  color: var(--text);
  font-size: 13px;
  line-height: 1.5;
}
.topbar {
  position: sticky;
  top: 0;
  z-index: 10;
  display: flex;
  flex-wrap: wrap;
  gap: 12px;
  align-items: center;
  justify-content: space-between;
  padding: 10px 20px;
  background: var(--surface);
  border-bottom: 1px solid var(--border);
}
.brand { display: flex; flex-direction: column; }
.title { font-size: 15px; font-weight: 700; }
.meta { font-size: 12px; color: var(--muted); }
.actions { display: flex; gap: 8px; }
button {
  cursor: pointer;
  padding: 6px 12px;
  border-radius: 6px;
  border: 1px solid var(--border);
  background: var(--surface-2);
  color: var(--text);
  font-size: 12px;
  font-weight: 600;
}
button.primary {
  background: var(--primary);
  border-color: var(--primary);
  color: #fff;
}
.container { max-width: 1180px; margin: 18px auto; padding: 0 16px 40px; }
h2 { font-size: 14px; margin: 18px 0 8px; color: var(--muted); text-transform: uppercase; letter-spacing: 0.04em; }
.card { background: var(--surface); border: 1px solid var(--border); border-radius: 10px; padding: 12px 14px; }
.card h2 { margin-top: 0; }
.table-wrap { overflow-x: auto; }
table { width: 100%; border-collapse: collapse; font-size: 12px; }
th, td { text-align: left; padding: 6px 8px; border-bottom: 1px solid var(--border); }
th { color: var(--muted); font-weight: 600; }
th.num, td.num { text-align: right; font-family: var(--mono); }
a { color: var(--primary); text-decoration: none; font-family: var(--mono); font-weight: 700; }
code { font-family: var(--mono); font-size: 12px; background: var(--surface-2); padding: 1px 5px; border-radius: 4px; }
pre { font-family: var(--mono); font-size: 12px; background: var(--surface-2); padding: 8px; border-radius: 6px; overflow-x: auto; margin: 4px 0; }
details.trace {
  background: var(--surface);
  border: 1px solid var(--border);
  border-radius: 10px;
  margin-bottom: 10px;
  overflow: hidden;
}
details.trace-error { border-color: var(--error); }
summary {
  cursor: pointer;
  list-style: none;
  display: flex;
  flex-wrap: wrap;
  align-items: center;
  gap: 8px;
  padding: 11px 14px;
  background: var(--trace-head-bg);
  border-bottom: 1px solid var(--border);
}
summary::-webkit-details-marker { display: none; }
.trace-id { font-family: var(--mono); font-size: 15px; font-weight: 700; color: var(--primary); }
.trace-title { font-size: 15px; font-weight: 700; }
.trace-sub { font-size: 13px; color: var(--muted); background: var(--surface); }
.trace-time { margin-left: auto; font-size: 11px; color: var(--muted); font-family: var(--mono); }
.chip { font-family: var(--mono); font-size: 11px; padding: 1px 6px; border-radius: 4px; background: var(--primary-soft); color: var(--primary); }
.badge { font-size: 10px; font-weight: 700; padding: 2px 6px; border-radius: 4px; }
.badge-error { background: var(--error-soft); color: var(--error); }
.badge-event { background: var(--event-soft); color: var(--event); }
.trace-body { padding: 12px 14px; display: flex; flex-direction: column; gap: 8px; }
.step { border: 1px solid var(--border); border-radius: 8px; padding: 8px 10px; }
.step-error { border-color: var(--error); background: var(--error-soft); }
.step-head { display: flex; align-items: center; gap: 8px; margin-bottom: 4px; }
.line-id { font-family: var(--mono); font-weight: 700; color: var(--primary); }
.step-desc { margin-bottom: 4px; }
.params { margin: 4px 0 0; padding-left: 18px; }
.params li { margin: 2px 0; }
.k { font-family: var(--mono); font-weight: 600; color: var(--muted); }
.callout { margin-top: 6px; padding: 8px 10px; border-radius: 6px; background: var(--surface-2); border-left: 3px solid var(--primary); }
.callout-error { border-left-color: var(--error); background: var(--error-soft); }
.note { margin-top: 6px; font-size: 12px; color: var(--muted); font-style: italic; }
.sep { border: none; border-top: 1px dashed var(--border); margin: 4px 0; }
.empty { text-align: center; padding: 40px; color: var(--muted); background: var(--surface); border-radius: 10px; border: 1px solid var(--border); }
.muted { color: var(--muted); }
''';

  static const String _htmlScripts = '''
function toggleAll(open) {
  document.querySelectorAll('details.trace').forEach(function (el) {
    el.open = open;
  });
}
function copyMarkdown() {
  var el = document.getElementById('mdPayload');
  var btn = document.getElementById('copyMdBtn');
  if (!el || !navigator.clipboard) return;
  navigator.clipboard.writeText(el.value).then(function () {
    var old = btn.textContent;
    btn.textContent = 'Copied!';
    setTimeout(function () { btn.textContent = old; }, 1400);
  });
}
''';
}
