part of '../__quick.dart';

/// Resolves logical [iconKey] strings from [AppCatalog] into Flutter [IconData].
typedef CatalogIconResolver = IconData Function(
    String? iconKey, {
    required bool isGroup,
    });

/// Default icon resolver mapping common semantic keys to Material icons.
IconData defaultCatalogIconResolver(String? iconKey, {
  required bool isGroup,
}) {
  return switch (iconKey) {
    'folder_basic' => Icons.folder_special_rounded,
    'folder_advanced' => Icons.auto_awesome_mosaic_rounded,
    'folder_master' => Icons.inventory_2_rounded,
    'folder_system' => Icons.settings_applications_rounded,
    'currency' => Icons.currency_exchange_rounded,
    'supplier' => Icons.local_shipping_rounded,
    'country' => Icons.public_rounded,
    'employee' => Icons.badge_rounded,
    'product' => Icons.category_rounded,
    'sales_order' => Icons.receipt_long_rounded,
    'report' => Icons.analytics_rounded,
    'log' => Icons.history_edu_rounded,
    'config' => Icons.tune_rounded,
    _ => isGroup ? Icons.folder_rounded : Icons.widgets_rounded,
  };
}

/// Lightweight UI view-node resolved by [AppCatalogController] for rendering
/// Launchpad tiles and TreeView rows without duplicating [CatalogItem] data.
sealed class CatalogNode {
  /// Contextual node identifier used for keyboard focus in the current view.
  String get nodeId;

  String get title;

  String? get subtitle;

  String? get iconKey;
}

final class CatalogGroupNode extends CatalogNode {
  final CatalogGroup group;

  CatalogGroupNode(this.group);

  @override
  String get nodeId => 'group:${group.id}';

  @override
  String get title => group.title;

  @override
  String? get subtitle => group.subtitle;

  @override
  String? get iconKey => group.iconKey;
}

final class CatalogItemNode extends CatalogNode {
  final CatalogItem item;
  final String? parentGroupId;

  CatalogItemNode(this.item, {this.parentGroupId});

  @override
  String get nodeId => 'item:${parentGroupId ?? 'root'}:${item.itemKey}';

  @override
  String get title => item.title;

  @override
  String? get subtitle => item.subtitle;

  @override
  String? get iconKey => item.iconKey;
}

/// Shared state controller for [AppCatalog] views (both Launchpad grid and TreeView).
/// Delegates pin state directly to [UserWorkspaceState] (`FlutterArtist.workspaceState`).
class AppCatalogController extends ChangeNotifier {
  final AppCatalog catalog;
  final UserWorkspaceState workspaceState;
  final Set<String> _expandedGroupIds;
  final List<CatalogGroup> _groupStack = [];

  String _searchQuery = '';
  String? _focusedNodeId;

  AppCatalogController({
    required this.catalog,
    UserWorkspaceState? workspaceState,
  })
      : workspaceState = workspaceState ?? FlutterArtist.userWorkspace,
        _expandedGroupIds = _collectDefaultExpandedGroupIds(catalog.groups) {
    this.workspaceState.addListener(_onWorkspaceStateChanged);
    final List<CatalogNode> initial = currentNodes;
    if (initial.isNotEmpty) {
      _focusedNodeId = initial.first.nodeId;
    }
  }

  @override
  void dispose() {
    workspaceState.removeListener(_onWorkspaceStateChanged);
    super.dispose();
  }

  void _onWorkspaceStateChanged() {
    notifyListeners();
  }

  static Set<String> _collectDefaultExpandedGroupIds(
      List<CatalogGroup> groups,) {
    final Set<String> ids = {};
    void visit(List<CatalogGroup> list) {
      for (final CatalogGroup group in list) {
        if (group.expandedByDefault) {
          ids.add(group.id);
        }
        visit(group.groups);
      }
    }

    visit(groups);
    return ids;
  }

  String get searchQuery => _searchQuery;

  bool get isSearching =>
      _searchQuery
          .trim()
          .isNotEmpty;

  List<CatalogGroup> get groupStack => List.unmodifiable(_groupStack);

  CatalogGroup? get currentGroup =>
      _groupStack.isEmpty ? null : _groupStack.last;

  List<String> get pinnedItemKeys => workspaceState.pinnedItemKeys;

  String? get focusedNodeId => _focusedNodeId;

  Set<String> get expandedGroupIds => Set.unmodifiable(_expandedGroupIds);

  /// Nodes visible in the current Launchpad view (sub-groups first, then resolved items).
  List<CatalogNode> get currentNodes {
    if (isSearching) {
      return catalog
          .search(_searchQuery)
          .map((item) => CatalogItemNode(item))
          .toList();
    }
    final CatalogGroup? activeGroup = currentGroup;
    if (activeGroup != null) {
      return [
        ...activeGroup.groups.map(CatalogGroupNode.new),
        ...catalog.resolveItems(activeGroup.itemKeys).map(
              (item) => CatalogItemNode(item, parentGroupId: activeGroup.id),
        ),
      ];
    }
    return [
      ...catalog.groups.map(CatalogGroupNode.new),
      ...catalog.rootItems.map(CatalogItemNode.new),
    ];
  }

  bool isPinned(String itemKey) => workspaceState.isPinned(itemKey);

  void setSearchQuery(String value) {
    if (_searchQuery == value) return;
    _searchQuery = value;
    final List<CatalogNode> nodes = currentNodes;
    _focusedNodeId = nodes.isNotEmpty ? nodes.first.nodeId : null;
    notifyListeners();
  }

  void clearSearch() {
    setSearchQuery('');
  }

  void setFocusedNodeId(String? nodeId) {
    if (_focusedNodeId == nodeId) return;
    _focusedNodeId = nodeId;
    notifyListeners();
  }

  bool togglePin(CatalogItem item) {
    return workspaceState.togglePin(item.itemKey);
  }

  void openGroup(CatalogGroup group) {
    _groupStack.add(group);
    final List<CatalogNode> nodes = currentNodes;
    _focusedNodeId = nodes.isNotEmpty ? nodes.first.nodeId : null;
    notifyListeners();
  }

  bool closeCurrentGroup() {
    if (_groupStack.isEmpty) return false;
    final CatalogGroup popped = _groupStack.removeLast();
    _focusedNodeId = 'group:${popped.id}';
    notifyListeners();
    return true;
  }

  void navigateToBreadcrumb(CatalogGroup? targetGroup) {
    if (targetGroup == null) {
      if (_groupStack.isEmpty) return;
      final CatalogGroup first = _groupStack.first;
      _groupStack.clear();
      _focusedNodeId = 'group:${first.id}';
      notifyListeners();
      return;
    }
    final int idx = _groupStack.indexOf(targetGroup);
    if (idx < 0 || idx == _groupStack.length - 1) return;
    _groupStack.removeRange(idx + 1, _groupStack.length);
    final List<CatalogNode> nodes = currentNodes;
    _focusedNodeId = nodes.isNotEmpty ? nodes.first.nodeId : null;
    notifyListeners();
  }

  void toggleGroupExpanded(String groupId) {
    if (!_expandedGroupIds.add(groupId)) {
      _expandedGroupIds.remove(groupId);
    }
    notifyListeners();
  }
}
