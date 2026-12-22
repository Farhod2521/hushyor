"""Ilova kategoriyasi: mashhur paketlar ro'yxati + Android kategoriyasi.

Kategoriyalar: social | games | video | education | other.
"""

KNOWN: dict[str, str] = {
    # Ijtimoiy tarmoq va messenjerlar
    "com.instagram.android": "social",
    "org.telegram.messenger": "social",
    "org.telegram.messenger.web": "social",
    "org.thunderdog.challegram": "social",
    "com.whatsapp": "social",
    "com.whatsapp.w4b": "social",
    "com.facebook.katana": "social",
    "com.facebook.lite": "social",
    "com.facebook.orca": "social",
    "com.snapchat.android": "social",
    "com.twitter.android": "social",
    "com.discord": "social",
    "com.vkontakte.android": "social",
    "ru.ok.android": "social",
    "com.pinterest": "social",
    "com.imo.android.imoim": "social",
    "com.viber.voip": "social",
    # Video
    "com.google.android.youtube": "video",
    "com.zhiliaoapp.musically": "video",
    "com.ss.android.ugc.trill": "video",
    "video.like": "video",
    "com.netflix.mediaclient": "video",
    "tv.twitch.android.app": "video",
    "com.google.android.apps.youtube.kids": "video",
    "uz.itv.app": "video",
    # Ta'lim
    "com.duolingo": "education",
    "com.google.android.apps.classroom": "education",
    "org.khanacademy.android": "education",
    "com.quizlet.quizletandroid": "education",
    "com.photomath.photomath": "education",
    "com.microsoft.math": "education",
    "com.google.android.apps.translate": "education",
    # O'yinlar
    "com.tencent.ig": "games",
    "com.pubg.imobile": "games",
    "com.roblox.client": "games",
    "com.mojang.minecraftpe": "games",
    "com.supercell.clashofclans": "games",
    "com.supercell.brawlstars": "games",
    "com.supercell.clashroyale": "games",
    "com.dts.freefireth": "games",
    "com.mobile.legends": "games",
    "com.kiloo.subwaysurf": "games",
    "com.activision.callofduty.shooter": "games",
    "com.innersloth.spacemafia": "games",
}

# ApplicationInfo.category (Android 8+): GAME=0, AUDIO=1, VIDEO=2, IMAGE=3,
# SOCIAL=4, NEWS=5, MAPS=6, PRODUCTIVITY=7, ACCESSIBILITY=8.
ANDROID_CATEGORY = {0: "games", 2: "video", 4: "social"}

GAMBLING_KEYWORDS = (
    "1xbet", "mostbet", "melbet", "pinup", "pin-up", "betwinner", "22bet",
    "parimatch", "linebet", "aviator", "luckyjet", "lucky jet", "casino",
    "kazino", "slot",
)


def categorize(package_name: str, android_category: int | None) -> str:
    if package_name in KNOWN:
        return KNOWN[package_name]
    if android_category is not None and android_category in ANDROID_CATEGORY:
        return ANDROID_CATEGORY[android_category]
    return "other"


def looks_like_gambling(package_name: str, label: str) -> bool:
    text = f"{package_name} {label}".lower()
    return any(k in text for k in GAMBLING_KEYWORDS)
