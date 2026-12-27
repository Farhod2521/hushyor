"""Joylashuv hisob-kitobi (bazasiz): masofa, tashriflar, trekni siyraklashtirish."""

import math
from collections.abc import Sequence
from dataclasses import dataclass
from datetime import datetime, timedelta
from typing import Protocol

VISIT_RADIUS_M = 100
VISIT_MIN = timedelta(minutes=10)
# Bundan noaniq nuqta (masalan, faqat antenna bo'yicha) joyni aniqlashga yaramaydi.
MAX_ACCURACY_M = 150
# Qisqa GPS sakrashi bitta tashrifni ikkiga bo'lmasin.
MERGE_GAP = timedelta(minutes=15)


class Point(Protocol):
    recorded_at: datetime
    lat: float
    lon: float
    accuracy_m: float | None


def distance_m(lat1: float, lon1: float, lat2: float, lon2: float) -> float:
    """Haversine, metrda."""
    p1, p2 = math.radians(lat1), math.radians(lat2)
    dp, dl = p2 - p1, math.radians(lon2 - lon1)
    a = math.sin(dp / 2) ** 2 + math.cos(p1) * math.cos(p2) * math.sin(dl / 2) ** 2
    return 2 * 6_371_000 * math.asin(math.sqrt(min(1.0, a)))


def is_precise(p: Point) -> bool:
    return p.accuracy_m is None or p.accuracy_m <= MAX_ACCURACY_M


@dataclass
class Visit:
    lat: float
    lon: float
    arrived_at: datetime
    left_at: datetime
    points: int = 1

    def add(self, p: Point) -> None:
        self.points += 1
        self.lat += (p.lat - self.lat) / self.points
        self.lon += (p.lon - self.lon) / self.points
        self.left_at = p.recorded_at

    def near(self, lat: float, lon: float) -> bool:
        return distance_m(self.lat, self.lon, lat, lon) <= VISIT_RADIUS_M


def build_visits(points: Sequence[Point]) -> list[Visit]:
    """100 m ichida 10 daqiqadan ko'p turilgan joylar; nuqtalar vaqt tartibida."""
    stays: list[Visit] = []
    for p in points:
        if not is_precise(p):
            continue
        if stays and stays[-1].near(p.lat, p.lon):
            stays[-1].add(p)
        elif (
            len(stays) > 1
            and stays[-2].near(p.lat, p.lon)
            and p.recorded_at - stays[-2].left_at <= MERGE_GAP
        ):
            stays.pop()
            stays[-1].add(p)
        else:
            stays.append(Visit(p.lat, p.lon, p.recorded_at, p.recorded_at))
    return [s for s in stays if s.left_at - s.arrived_at >= VISIT_MIN]


def thin[T](items: Sequence[T], limit: int) -> list[T]:
    """Bir tekis siyraklashtiradi; birinchi va oxirgi element qoladi."""
    if len(items) <= limit:
        return list(items)
    step = (len(items) - 1) / (limit - 1)
    return [items[round(i * step)] for i in range(limit)]
