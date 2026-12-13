import 'dart:ui' show Offset;

import 'package:latlong2/latlong.dart';

/// One group of map items that share a screen cell (FR-M-142).
class MapCluster<T> {
  MapCluster(this.items, this.center);
  final List<T> items;

  /// The middle of its items: where the count bubble stands and where a tap zooms in.
  final LatLng center;
  bool get single => items.length == 1;
}

/// Grid clustering: each item goes into the square cell of [cellPx] screen pixels its projected point falls in;
/// a cell with one item stays that item. Linear in the number of items (the customer map has a thousand pins
/// or more), stable for a given zoom, and the order of [items] is kept within and across cells (the caller sorts
/// the most urgent last so it is drawn on top).
List<MapCluster<T>> gridCluster<T>(List<T> items, {required LatLng Function(T) pointOf, required Offset Function(LatLng) project, double cellPx = 64}) {
  final cells = <(int, int), List<T>>{};
  for (final it in items) {
    final p = project(pointOf(it));
    (cells[((p.dx / cellPx).floor(), (p.dy / cellPx).floor())] ??= <T>[]).add(it);
  }
  return [
    for (final members in cells.values)
      MapCluster<T>(
        members,
        members.length == 1
            ? pointOf(members.first)
            : LatLng(
                members.map((m) => pointOf(m).latitude).reduce((a, b) => a + b) / members.length,
                members.map((m) => pointOf(m).longitude).reduce((a, b) => a + b) / members.length,
              ),
      ),
  ];
}
