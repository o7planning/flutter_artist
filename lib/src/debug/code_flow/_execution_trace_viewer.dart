import 'package:flutter/material.dart';
import 'package:flutter_artist_commons_ui/flutter_artist_commons_ui.dart';
import 'package:flutter_breadcrumb/flutter_breadcrumb.dart';

import '../../core/_core_/_enums_/_enums.dart';
import '../../core/_core_/core.dart';
import '../../core/widgets/__widgets.dart';
import '../code_flow_helper/code_flow_export_helper.dart';
import '../code_flow_helper/code_flow_export_utils.dart';
import '../dialog/_code_flow_settings_dialog.dart';
import '_execution_trace_box.dart';
import '_execution_trace_box_detail.dart';

class ExecutionTraceViewer extends StatefulWidget {
  const ExecutionTraceViewer({
    super.key,
  });

  @override
  State<ExecutionTraceViewer> createState() => _ExecutionTraceViewerState();
}

class _ExecutionTraceViewerState extends State<ExecutionTraceViewer> {
  bool checkAll = true;
  ExecutionTrace? selectedExecutionTrace;

  final Map<ExecutionTraceType, bool> executionTraceTypeFilterMap = {};

  @override
  void initState() {
    super.initState();
    for (final ExecutionTraceType type in ExecutionTraceType.values) {
      executionTraceTypeFilterMap.putIfAbsent(type, () => true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final List<ExecutionTrace> items =
        FlutterArtist.codeFlowLogger.executionTraces
            .where(
              (item) =>
                  executionTraceTypeFilterMap[item.executionTraceType] ?? false,
            )
            .toList();

    if (!items.contains(selectedExecutionTrace)) {
      selectedExecutionTrace = items.isNotEmpty ? items.first : null;
    }

    return Column(
      mainAxisAlignment: MainAxisAlignment.start,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildFilter(context),
        const SizedBox(height: 5),
        Expanded(
          child: selectedExecutionTrace == null
              ? const CustomAppContainer(
                  child: Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.inbox_outlined,
                          size: 48,
                          color: Colors.grey,
                        ),
                        SizedBox(height: 8),
                        Text(
                          "No execution traces found.",
                          style: TextStyle(fontSize: 13, color: Colors.grey),
                        ),
                      ],
                    ),
                  ),
                )
              : Row(
                  mainAxisAlignment: MainAxisAlignment.start,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SizedBox(
                      width: 280,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _buildLeftExportToolbar(context, items),
                          const SizedBox(height: 10),
                          Expanded(
                            child: _buildLeftList(items),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: ExecutionTraceDetailView(
                        executionTrace: selectedExecutionTrace!,
                      ),
                    ),
                  ],
                ),
        ),
      ],
    );
  }

  Widget _buildFilter(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      width: double.maxFinite,
      padding: const EdgeInsets.symmetric(vertical: 2, horizontal: 4),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.3),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: theme.dividerColor.withValues(alpha: 0.1),
          width: 0.5,
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Checkbox(
            visualDensity: VisualDensity.compact,
            value: checkAll,
            onChanged: (bool? value) {
              checkAll = value ?? false;
              executionTraceTypeFilterMap.forEach((k, v) {
                executionTraceTypeFilterMap[k] = checkAll;
              });
              setState(() {});
            },
          ),
          const SizedBox(
            height: 20,
            child: VerticalDivider(),
          ),
          Expanded(
            child: _buildBreadCrumb(context),
          ),
          const SizedBox(
            height: 20,
            child: VerticalDivider(),
          ),
          Tooltip(
            message: "Settings",
            child: SimpleSmallIconButton(
              iconData: Icons.settings,
              iconSize: 18,
              iconColor: theme.colorScheme.onSurfaceVariant,
              onPressed: _showCodeFlowSetting,
            ),
          ),
        ],
      ),
    );
  }

  /// Compact action bar aligned with the left trace list for copying,
  /// downloading (.txt / .md), and opening Markdown in a new browser tab.
  Widget _buildLeftExportToolbar(
    BuildContext context,
    List<ExecutionTrace> items,
  ) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Container(
      height: 36,
      // Match the right padding used by the left ListView so edges align cleanly.
      margin: const EdgeInsets.only(right: 10),
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainer.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: theme.dividerColor.withValues(alpha: 0.1),
          width: 0.5,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Tooltip(
            message: "Visible execution traces",
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.segment_rounded,
                  size: 14,
                  color: colorScheme.onSurfaceVariant,
                ),
                const SizedBox(width: 4),
                Text(
                  "${items.length}",
                  style: TextStyle(
                    fontSize: 11,
                    fontFamily: 'Courier',
                    fontWeight: FontWeight.bold,
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          const Spacer(),
          const SizedBox(
            height: 16,
            child: VerticalDivider(width: 8),
          ),
          // 1. Copy all traces as plain text
          Tooltip(
            message: "Copy all traces (Text)",
            child: SimpleCopyButton(
              getText: () => CodeFlowExportUtils.toPlainText(items),
            ),
          ),
          const SizedBox(width: 4),
          // 2. Download all traces as .txt
          _buildExportChipButton(
            context,
            tooltip: "Download all traces as .txt",
            icon: Icons.download_rounded,
            label: "TXT",
            onPressed: () => _downloadText(items),
          ),
          const SizedBox(width: 4),
          // 3. Download all traces as .md
          _buildExportChipButton(
            context,
            tooltip: "Download all traces as .md",
            icon: Icons.download_rounded,
            label: "MD",
            onPressed: () => _downloadMarkdown(items),
          ),
          const SizedBox(width: 4),
          // 4. Open rendered HTML report in a new browser tab
          Tooltip(
            message: "Open rendered HTML report in new tab",
            child: SimpleSmallIconButton(
              iconData: Icons.open_in_new_rounded,
              iconSize: 16,
              iconColor: colorScheme.primary,
              onPressed: () => _openHtmlInNewTab(items),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildExportChipButton(
    BuildContext context, {
    required String tooltip,
    required IconData icon,
    required String label,
    required VoidCallback onPressed,
  }) {
    final colorScheme = Theme.of(context).colorScheme;
    return Tooltip(
      message: tooltip,
      child: Material(
        color: colorScheme.primary.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(5),
        child: InkWell(
          borderRadius: BorderRadius.circular(5),
          onTap: onPressed,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 3),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 13, color: colorScheme.primary),
                const SizedBox(width: 2),
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    color: colorScheme.primary,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _downloadText(List<ExecutionTrace> items) {
    final String content = CodeFlowExportUtils.toPlainText(items);
    final String fileName = CodeFlowExportUtils.buildFileName(extension: 'txt');
    final bool ok = CodeFlowExportHelper.downloadTextFile(
      content: content,
      fileName: fileName,
      mimeType: 'text/plain;charset=utf-8',
    );
    _showExportFeedback(
      ok: ok,
      successMessage: 'Downloaded $fileName',
      failureMessage: 'File download is only supported on Web.',
      successIcon: Icons.download_done_rounded,
    );
  }

  void _downloadMarkdown(List<ExecutionTrace> items) {
    final String content = CodeFlowExportUtils.toMarkdown(items);
    final String fileName = CodeFlowExportUtils.buildFileName(extension: 'md');
    final bool ok = CodeFlowExportHelper.downloadTextFile(
      content: content,
      fileName: fileName,
      mimeType: 'text/markdown;charset=utf-8',
    );
    _showExportFeedback(
      ok: ok,
      successMessage: 'Downloaded $fileName',
      failureMessage: 'File download is only supported on Web.',
      successIcon: Icons.download_done_rounded,
    );
  }

  void _openHtmlInNewTab(List<ExecutionTrace> items) {
    final String htmlContent = CodeFlowExportUtils.toHtml(items);
    final bool ok = CodeFlowExportHelper.openTextInNewTab(
      content: htmlContent,
      mimeType: 'text/html;charset=utf-8',
    );
    _showExportFeedback(
      ok: ok,
      successMessage: 'Opened HTML report in a new tab',
      failureMessage:
          'Unable to open a new tab (unsupported platform or popup blocked).',
      successIcon: Icons.open_in_new_rounded,
    );
  }

  void _showExportFeedback({
    required bool ok,
    required String successMessage,
    required String failureMessage,
    required IconData successIcon,
  }) {
    FlutterArtist.overlayFeedback.showToast(
      message: ok ? successMessage : failureMessage,
      icon: ok ? successIcon : Icons.warning_amber_rounded,
      tone: ok ? ToastTone.success : ToastTone.warning,
      duration: const Duration(milliseconds: 1800),
    );
  }

  Widget _buildBreadCrumb(BuildContext context) {
    bool hasError(ExecutionTraceType type) {
      return FlutterArtist.codeFlowLogger.executionTraces
          .any((t) => t.executionTraceType == type && t.hasError());
    }

    return BreadCrumb(
      divider: const VerticalDivider(width: 10),
      overflow: ScrollableOverflow(
        keepLastDivider: false,
        reverse: false,
        direction: Axis.horizontal,
      ),
      items: ExecutionTraceType.values
          .map(
            (executionTraceType) => BreadCrumbItem(
              content: Tooltip(
                message: executionTraceType.desc,
                child: IconedCheckbox(
                  icon: Icon(
                    executionTraceType.getIconData(),
                    size: 16,
                    color: executionTraceType.getIconColor(
                      context,
                      hasError(executionTraceType),
                    ),
                  ),
                  value:
                      executionTraceTypeFilterMap[executionTraceType] ?? true,
                  onChanged: (bool? value) {
                    setState(() {
                      executionTraceTypeFilterMap[executionTraceType] =
                          value ?? false;
                    });
                  },
                ),
              ),
            ),
          )
          .toList(),
    );
  }

  Widget _buildLeftList(List<ExecutionTrace> items) {
    return ListView(
      padding: const EdgeInsets.only(right: 10),
      children: items
          .map(
            (executionTrace) => ExecutionTraceBox(
              key: Key("LogItem-${executionTrace.id}"),
              executionTrace: executionTrace,
              selected: executionTrace == selectedExecutionTrace,
              onTap: () {
                setState(() {
                  selectedExecutionTrace = executionTrace;
                });
              },
            ),
          )
          .toList(),
    );
  }

  void _showCodeFlowSetting() {
    CodeFlowSettingsDialog.show(context: context);
  }
}
