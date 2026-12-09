part of '../core.dart';

// https://pub.dev/packages/navigation_history_observer/example
class _FlutterArtistNavigatorObserver extends RouteObserver<ModalRoute> {
  ModalRoute? _topRoute;

  ModalRoute? get topRoute => _topRoute;

  bool get topRouteIsPopupRoute => _topRoute is PopupRoute;

  void __addCommonRouteName(ModalRoute modalRoute) {
    if (modalRoute.settings.arguments is FaRouteData) {
      final data = modalRoute.settings.arguments as FaRouteData;
      FlutterArtist._addCommonRouteKey(data.key);
    }
  }

  void __removeCommonRouteName(ModalRoute modalRoute) {
    if (modalRoute.settings.arguments is FaRouteData) {
      final data = modalRoute.settings.arguments as FaRouteData;
      // FlutterArtist._removeCommonRouteKey(data.key);
    }
  }

  /// Records workspace recent access for [modalRoute] when it matches a
  /// permitted [CatalogItem] route.
  void __recordRecentRouteAccess(ModalRoute modalRoute) {
    if (modalRoute is PopupRoute) return;

    final AppCatalog? catalog =
        FlutterArtist.globalsManager.permittedAppCatalog;
    if (catalog == null) return;

    String? routePath;
    if (modalRoute.settings.arguments is FaRouteData) {
      final FaRouteData data = modalRoute.settings.arguments as FaRouteData;
      routePath = data.route.path;
    } else {
      routePath = modalRoute.settings.name;
    }

    if (routePath != null && routePath.isNotEmpty) {
      FlutterArtist.userWorkspace.recordRouteAccess(catalog, routePath);
    }
  }

  @override
  void didPush(Route route, Route? previousRoute) {
    if (route is ModalRoute) {
      __addCommonRouteName(route);
      __recordRecentRouteAccess(route);
    }
    DebugPrinter.printDebug(
      DebugCat.navigatorObserver,
      '[NavigatorObserver] -----------------> Route didPush: ${route.settings
          .name}'
          ' - previousRoute: ${previousRoute?.settings.name}',
    );
    //
    super.didPush(route, previousRoute);
  }

  @override
  bool debugObservingRoute(ModalRoute route) {
    DebugPrinter.printDebug(
      DebugCat.navigatorObserver,
      '[NavigatorObserver] -----------------> Route debugObservingRoute: ${route
          .settings.name}',
    );
    //
    return super.debugObservingRoute(route);
  }

  @override
  void didPop(Route route, Route? previousRoute) {
    if (route is ModalRoute) {
      _onRouteRemovedForever(route.settings.name);
      __removeCommonRouteName(route);
    }
    DebugPrinter.printDebug(
      DebugCat.navigatorObserver,
      '[NavigatorObserver] -----------------> Route didPop: ${route.settings
          .name}'
          ' - previousRoute: ${previousRoute?.settings.name}',
    );
    //
    super.didPop(route, previousRoute);
  }

  @override
  void didChangeTop(Route<dynamic> topRoute, Route<dynamic>? previousTopRoute) {
    DebugPrinter.printDebug(
      DebugCat.navigatorObserver,
      '[NavigatorObserver] -----------------> Route didChangeTop: ${topRoute
          .settings.name}'
          ' - previousTopRoute: ${previousTopRoute?.settings.name}',
    );
    //
    if (topRoute is ModalRoute) {
      _topRoute = topRoute;
    }
    //
    super.didChangeTop(topRoute, previousTopRoute);
  }

  @override
  void didRemove(Route<dynamic> route, Route<dynamic>? previousRoute) {
    if (route is ModalRoute) {
      _onRouteRemovedForever(route.settings.name);
      __removeCommonRouteName(route);
    }
    DebugPrinter.printDebug(
      DebugCat.navigatorObserver,
      '[NavigatorObserver] -----------------> Route didRemove: ${route.settings
          .name}'
          ' - previousRoute: ${previousRoute?.settings.name}',
    );
    //
    super.didRemove(route, previousRoute);
  }

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) {
    if (oldRoute is ModalRoute) {
      _onRouteRemovedForever(oldRoute.settings.name);
      __removeCommonRouteName(oldRoute);
    }
    if (newRoute is ModalRoute) {
      __addCommonRouteName(newRoute);
      __recordRecentRouteAccess(newRoute);
    }
    DebugPrinter.printDebug(
      DebugCat.navigatorObserver,
      '[NavigatorObserver] -----------------> Route didReplace: ${newRoute
          ?.settings.name}'
          ' - oldRoute: ${oldRoute?.settings.name}',
    );
    //
    super.didReplace(newRoute: newRoute, oldRoute: oldRoute);
  }

  @override
  void didStartUserGesture(Route<dynamic> route,
      Route<dynamic>? previousRoute) {
    DebugPrinter.printDebug(
      DebugCat.navigatorObserver,
      '[NavigatorObserver] -----------------> Route didStartUserGesture: ${route
          .settings.name}'
          ' - previousRoute: ${previousRoute?.settings.name}',
    );
    //
    super.didStartUserGesture(route, previousRoute);
  }

  @override
  void didStopUserGesture() {
    DebugPrinter.printDebug(
      DebugCat.navigatorObserver,
      '[NavigatorObserver] -----------------> Route didStopUserGesture',
    );
    //
    super.didStopUserGesture();
  }

  @override
  void subscribe(RouteAware routeAware, ModalRoute route) {
    DebugPrinter.printDebug(
      DebugCat.navigatorObserver,
      '[NavigatorObserver] -----------------> Route subscribe: ${route.settings
          .name}'
          ' - routeAware: $routeAware',
    );
    //
    super.subscribe(routeAware, route);
  }

  @override
  void unsubscribe(RouteAware routeAware) {
    DebugPrinter.printDebug(
      DebugCat.navigatorObserver,
      '[NavigatorObserver] -----------------> Route unsubscribe: routeAware: $routeAware',
    );
    //
    super.unsubscribe(routeAware);
  }

  // --- INTERNAL DISPOSAL LOGIC ---
  void _onRouteRemovedForever(String? routeName) {
    if (routeName != null) {
      DebugPrinter.printDebug(
          DebugCat.navigatorObserver, 'Disposing route: $routeName');
    }
  }
}
