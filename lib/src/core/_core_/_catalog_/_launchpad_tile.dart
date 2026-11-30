part of '__catalog.dart';

class _LaunchpadTile extends StatefulWidget {
  final AppCatalog catalog;
  final CatalogNode node;
  final bool isSelected;
  final CatalogIconResolver iconResolver;
  final VoidCallback? onTogglePin;

  const _LaunchpadTile({
    required this.catalog,
    required this.node,
    required this.isSelected,
    required this.iconResolver,
    this.onTogglePin,
  });

  @override
  State<_LaunchpadTile> createState() => _LaunchpadTileState();
}

class _LaunchpadTileState extends State<_LaunchpadTile> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final CatalogNode node = widget.node;
    final bool isSelected = widget.isSelected;
    final CatalogItem? item = node is CatalogItemNode ? node.item : null;
    final bool isPinned =
        item != null && FlutterArtist.userWorkspace.isPinned(item.itemKey);

    // Constant border width across all tiles to avoid layout shift or flicker.
    final Color borderColor = isSelected
        ? Colors.white.withValues(alpha: 0.92)
        : _hovered
            ? Colors.white.withValues(alpha: 0.45)
            : Colors.white.withValues(alpha: 0.22);

    final Color fillColor = isSelected
        ? Colors.white.withValues(alpha: 0.20)
        : _hovered
            ? Colors.white.withValues(alpha: 0.11)
            : Colors.white.withValues(alpha: 0.05);

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 120),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
        decoration: BoxDecoration(
          color: fillColor,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: borderColor,
            width: 1.5,
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            SizedBox(
              width: 78,
              height: 66,
              child: Stack(
                clipBehavior: Clip.none,
                alignment: Alignment.center,
                children: [
                  switch (node) {
                    CatalogGroupNode(:final group) => _buildFolderIcon(group),
                    CatalogItemNode(:final item) => _buildItemIcon(item),
                  },
                  if (item != null && widget.onTogglePin != null)
                    Positioned(
                      top: -2,
                      right: 0,
                      child: Tooltip(
                        message: isPinned
                            ? 'Keep in memory: ON (Space)'
                            : 'Keep in memory: OFF (Space)',
                        child: GestureDetector(
                          onTap: widget.onTogglePin,
                          child: Container(
                            width: 22,
                            height: 22,
                            decoration: BoxDecoration(
                              color: isPinned
                                  ? Colors.tealAccent.shade700
                                  : Colors.black.withValues(alpha: 0.55),
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.8),
                                width: 1.1,
                              ),
                            ),
                            child: Icon(
                              isPinned
                                  ? Icons.check_rounded
                                  : Icons.check_box_outline_blank_rounded,
                              size: 14,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Text(
              node.title,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 12.5,
                fontWeight: FontWeight.w500,
                height: 1.2,
                shadows: [
                  Shadow(
                    color: Colors.black54,
                    blurRadius: 4,
                    offset: Offset(0, 1),
                  ),
                ],
              ),
            ),
            if (isPinned) ...[
              const SizedBox(height: 4),
              Container(
                width: 5,
                height: 5,
                decoration: const BoxDecoration(
                  color: Colors.tealAccent,
                  shape: BoxShape.circle,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildFolderIcon(CatalogGroup group) {
    final List<CatalogNode> previewNodes = [
      ...group.groups.map(CatalogGroupNode.new),
      ...widget.catalog.resolveItems(group.itemKeys).map(
            (CatalogItem item) =>
                CatalogItemNode(item, parentGroupId: group.id),
          ),
    ].take(4).toList();

    return Container(
      width: 64,
      height: 64,
      padding: const EdgeInsets.all(7),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.22),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.35),
          width: 1,
        ),
      ),
      child: previewNodes.isEmpty
          ? Icon(
              widget.iconResolver(group.iconKey, isGroup: true),
              color: Colors.white,
              size: 32,
            )
          : GridView.count(
              crossAxisCount: 2,
              mainAxisSpacing: 4,
              crossAxisSpacing: 4,
              physics: const NeverScrollableScrollPhysics(),
              children: previewNodes.map((CatalogNode childNode) {
                return Container(
                  decoration: BoxDecoration(
                    color: Colors.indigo.shade400.withValues(alpha: 0.85),
                    borderRadius: BorderRadius.circular(5),
                  ),
                  child: Icon(
                    widget.iconResolver(
                      childNode.iconKey,
                      isGroup: childNode is CatalogGroupNode,
                    ),
                    size: 13,
                    color: Colors.white,
                  ),
                );
              }).toList(),
            ),
    );
  }

  Widget _buildItemIcon(CatalogItem item) {
    return Container(
      width: 64,
      height: 64,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Colors.indigo.shade400,
            Colors.blue.shade700,
          ],
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.3),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Icon(
            widget.iconResolver(item.iconKey, isGroup: false),
            color: Colors.white,
            size: 32,
          ),
          if (item.badge != null && item.badge!.isNotEmpty)
            Positioned(
              bottom: 4,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.45),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  item.badge!,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 9.5,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
