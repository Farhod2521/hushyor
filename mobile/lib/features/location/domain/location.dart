// Joylashuv entity'lari va repository interfeysi (HUSHYOR.md §8.3).
import 'package:equatable/equatable.dart';
import 'package:latlong2/latlong.dart';

class TrackPoint extends Equatable {
  const TrackPoint({required this.at, required this.position, this.accuracy});

  final DateTime at;
  final LatLng position;

  /// Metrda.
  final double? accuracy;

  @override
  List<Object?> get props => [at, position, accuracy];
}

enum PlaceKind { home, school, other }

/// GET /children/{id}/location/latest
class ChildLocation extends Equatable {
  const ChildLocation({
    required this.paired,
    required this.permission,
    this.point,
    this.battery,
    this.placeName,
    this.placeSince,
  });

  final bool paired;

  /// Farzand telefonida joylashuvga "har doim" ruxsat bor.
  final bool permission;
  final TrackPoint? point;
  final int? battery;
  final String? placeName;
  final DateTime? placeSince;

  @override
  List<Object?> get props => [
    paired,
    permission,
    point,
    battery,
    placeName,
    placeSince,
  ];
}

class Visit extends Equatable {
  const Visit({
    required this.position,
    required this.arrivedAt,
    required this.minutes,
    this.leftAt,
    this.placeName,
    this.placeKind,
  });

  final LatLng position;
  final DateTime arrivedAt;

  /// null — hali shu yerda.
  final DateTime? leftAt;
  final int minutes;
  final String? placeName;
  final PlaceKind? placeKind;

  @override
  List<Object?> get props => [
    position,
    arrivedAt,
    leftAt,
    minutes,
    placeName,
    placeKind,
  ];
}

class Place extends Equatable {
  const Place({
    required this.name,
    required this.kind,
    required this.position,
    this.id,
    this.radius = 150,
    this.notifyEnter = true,
    this.notifyExit = false,
  });

  static const minRadius = 50;
  static const maxRadius = 1000;

  /// null — hali saqlanmagan.
  final String? id;
  final String name;
  final PlaceKind kind;
  final LatLng position;

  /// Metrda.
  final int radius;
  final bool notifyEnter;
  final bool notifyExit;

  @override
  List<Object?> get props => [
    id,
    name,
    kind,
    position,
    radius,
    notifyEnter,
    notifyExit,
  ];
}

abstract interface class LocationRepository {
  Future<ChildLocation> latest(String childId);

  /// Kun treki, vaqt tartibida.
  Future<List<TrackPoint>> track(String childId, DateTime day);

  Future<List<Visit>> visits(String childId, DateTime day);

  Future<List<Place>> places(String childId);

  /// `id` bo'lmasa yaratadi, bo'lsa o'zgartiradi.
  Future<Place> savePlace(String childId, Place place);

  Future<void> deletePlace(String childId, String placeId);
}
