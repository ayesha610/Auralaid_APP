import 'package:flutter/material.dart';

/// Shared observer so [CommandCenter] can release the mic when another route
/// (e.g. Sound Event Radar) is pushed on top.
final RouteObserver<PageRoute<dynamic>> appRouteObserver =
    RouteObserver<PageRoute<dynamic>>();
