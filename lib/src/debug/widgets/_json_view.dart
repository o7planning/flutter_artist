import 'package:flutter/material.dart';
import 'package:flutter_artist_styles/flutter_artist_styles.dart';

import '../../core/widgets/__widgets.dart';

class JsonView extends StatefulWidget {
  final String json;

  const JsonView({
    super.key,
    required this.json,
  });

  factory JsonView.map({
    Key? key,
    required Map<String, dynamic> map,
  }) {
    return JsonView(key: key, json: map.toString()); // Demo
  }

  @override
  State<JsonView> createState() => _JsonViewState();
}

class _JsonViewState extends State<JsonView> {
  final ScrollController _scrollController = ScrollController();

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.maxFinite,
      height: double.maxFinite,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: context.faColors.surface.standard,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: context.faColors.divider.subtle,
          width: 0.5,
        ),
      ),
      child: Stack(
        children: [
          Positioned.fill(
            child: Scrollbar(
              controller: _scrollController,
              child: SingleChildScrollView(
                controller: _scrollController,
                padding: const EdgeInsets.fromLTRB(12, 12, 52, 12),
                child: SizedBox(
                  width: double.infinity,
                  child: SelectableText(
                    widget.json,
                    style: TextStyle(
                      fontSize: 12,
                      fontFamily: 'Courier',
                      color: context.faColors.ink.code,
                      height: 1.5,
                    ),
                  ),
                ),
              ),
            ),
          ),
          Positioned(
            top: 8,
            right: 12,
            child: FloatingCopyButton(
              getText: () {
                return widget.json;
              },
            ),
          ),
        ],
      ),
    );
  }
}
