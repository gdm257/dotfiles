"""Agent-editable phone helpers.

Add task-specific primitives here. Core helpers from phone_harness.helpers
load this file at import time; anything defined here is available in
phone-harness scripts alongside the core helpers.
"""

from phone_harness import helpers as _helpers


def tap_icon(label, index=0):
    """Tap a Home-Screen app icon by its label.

    Learned: tapping the label text itself does NOT launch the app in the
    mirrored Home Screen — the tappable icon is ~35 points above the label.
    Verified against Weather (label tap: no-op; icon tap: launches).
    """
    from phone_harness.helpers import find_text, tap
    hits = find_text(label)
    if not hits:
        raise RuntimeError(f"no Home-Screen label matching {label!r}")
    h = hits[index]
    tap(h["x"], h["y"] - 35)
    return h


_stock_screen_status = type(_helpers.phone)._screen_status


def _screen_status(self):
    """(awake, locked) with a fallback for Android 8.1 and older.

    Learned: those releases have no `isKeyguardShowing` in `dumpsys window`,
    so the stock probe's grep exits 1 and every helper reports `no-adb` while
    adb is fine. `isStatusBarKeyguard` exists there. Verified on a Mate 10 Pro
    (Android 8.1); stock behaviour is kept wherever the stock probe works.
    """
    try:
        return _stock_screen_status(self)
    except RuntimeError:
        awake = "Awake" in self._sh("dumpsys power | grep -m1 mWakefulness= || true")
        locked = "isStatusBarKeyguard=true" in self._sh(
            "dumpsys window | grep -m1 isStatusBarKeyguard || true")
        return awake, locked


type(_helpers.phone)._screen_status = _screen_status
