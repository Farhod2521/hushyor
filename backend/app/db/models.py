"""Barcha ORM modellari shu yerda import qilinadi (Alembic uchun)."""

from app.models.alert import Alert  # noqa: F401
from app.models.app_rule import AppRule  # noqa: F401
from app.models.child import Child  # noqa: F401
from app.models.command import Command  # noqa: F401
from app.models.device import Device  # noqa: F401
from app.models.installed_app import InstalledApp  # noqa: F401
from app.models.location import Location  # noqa: F401
from app.models.place import Place, PlacePresence  # noqa: F401
from app.models.refresh_token import RefreshToken  # noqa: F401
from app.models.schedule import Schedule  # noqa: F401
from app.models.site_visit import SiteVisit  # noqa: F401
from app.models.time_request import Override, TimeRequest  # noqa: F401
from app.models.usage_daily import UsageDaily, UsageHourly  # noqa: F401
from app.models.user import User  # noqa: F401
from app.models.web_filter import WebFilter  # noqa: F401
