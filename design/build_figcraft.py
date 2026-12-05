#!/usr/bin/env python3
"""Sakuin (索引) — Unified V2-B (Indigo Ink & Vermilion Seal) FigCraft Generator.

Single source of truth for Sakuin's complete UI redesign:
  - Light: Archival Chalk (#F7F6F2) + Indigo Ink (#1A2B49) + Vermilion Seal (#C83E24)
  - Dark:  Obsidian Ink (#0E1117) + Prussian Slate (#182438) + Ice Blue (#7AB8FF) + Off-White CTA (#EEF2F6)
  - Expenses always RED (#B93228 Light / #EE6E67 Dark); Income always GREEN (#157A4B / #56C291)
  - 4 real bottom tabs: Home · Transaksi · Analitik · Chat (Settings via Home gear icon)
  - Selective Liquid Glass (max 1-2 floating foreground controls per screen)
  - Full BYOK + Local AI multi-model selector (Gemini 3.8/3.5/4, OpenAI 6.2/6, Claude 5.5, Gemma 4 E2B/E4B)
"""

from __future__ import annotations

import json
import subprocess
import sys
import tempfile
from pathlib import Path
from typing import Any

FIGCRAFT_CLI = r"C:\Program Files\ArtCraft\FigCraft\figcraft-cli.exe"
OUT_PATH = Path(r"d:\Coding\Sakuin\design\sakuin_ui_redesign.figcraft")

FONT_DISPLAY = "Poppins"
FONT_UI = "Inter"
FONT_MONO = "Liberation Mono"

# ---------------------------------------------------------------------------
# Locked V2-B Color Tokens (Theme variable collection: Light & Dark)
# ---------------------------------------------------------------------------
THEME_VARS: list[tuple[str, str, str]] = [
    ("bg/canvas", "#F7F6F2", "#0E1117"),
    ("bg/surface", "#FFFFFF", "#151A23"),
    ("bg/subtle", "#ECE9E1", "#202735"),
    ("bg/elevated", "#FAF9F5", "#1B2230"),
    ("border/hairline", "#14182014", "#EEF2F614"),
    ("border/strong", "#14182026", "#EEF2F626"),
    ("hero/surface", "#1A2B49", "#182438"),
    ("hero/text", "#FAF9F5", "#EEF2F6"),
    ("hero/muted", "#C7D1E2", "#B4C3D9"),
    ("hero/chip", "#FFFFFF20", "#FFFFFF1C"),
    ("hero/sparkline", "#F07256", "#F07256"),
    ("hero/income", "#A7F3D0", "#6EE7B7"),
    ("hero/expense", "#FDBA74", "#FCA5A5"),
    ("text/primary", "#141820", "#EEF2F6"),
    ("text/secondary", "#4D5564", "#A8B2C2"),
    ("text/muted", "#616877", "#8F99AB"),
    ("accent/primary", "#1A2B49", "#7AB8FF"),
    ("accent/onPrimary", "#FFFFFF", "#0E1117"),
    ("accent/container", "#E7ECF4", "#1B283D"),
    ("accent/onContainer", "#1A2B49", "#A2CEFF"),
    ("seal/primary", "#C83E24", "#EEF2F6"),
    ("seal/onPrimary", "#FFFFFF", "#0E1117"),
    ("semantic/income", "#157A4B", "#56C291"),
    ("semantic/incomeBg", "#E3F4EB", "#132920"),
    ("semantic/expense", "#B93228", "#EE6E67"),
    ("semantic/expenseBg", "#FBEAE8", "#2D1818"),
    ("semantic/warning", "#A65E08", "#E5B052"),
    ("semantic/warningBg", "#FDF3E3", "#2B2212"),
    ("cat/food", "#B8321A", "#F07256"),
    ("cat/foodBg", "#FBEAE6", "#2E1C18"),
    ("cat/trans", "#1A2B49", "#7AB8FF"),
    ("cat/transBg", "#E7ECF4", "#1A293F"),
    ("cat/util", "#A65E08", "#E5B052"),
    ("cat/utilBg", "#FDF3E3", "#2B2212"),
    ("cat/other", "#616877", "#6D7789"),
    ("glass/fill", "#FFFFFF96", "#171E2AA8"),
    ("glass/stroke", "#FFFFFFE0", "#EEF2F62E"),
    ("glass/pillActive", "#1A2B491A", "#7AB8FF26"),
]


def v(name: str) -> dict[str, str]:
    return {"$var": name}


def glass_effects(dark: bool = False) -> list[dict[str, Any]]:
    if dark:
        return [
            {
                "type": "glass",
                "refraction": 0.72,
                "depth": 16,
                "dispersion": 0.28,
                "frost": 12,
                "lightAngle": -45,
                "lightIntensity": 0.68,
                "splay": 0.16,
                "visible": True,
            },
            {
                "type": "dropShadow",
                "color": "#00000066",
                "offset": [0, 10],
                "radius": 28,
                "spread": 0,
                "visible": True,
            },
        ]
    return [
        {
            "type": "glass",
            "refraction": 0.65,
            "depth": 14,
            "dispersion": 0.22,
            "frost": 10,
            "lightAngle": -45,
            "lightIntensity": 0.78,
            "splay": 0.14,
            "visible": True,
        },
        {
            "type": "dropShadow",
            "color": "#14182018",
            "offset": [0, 8],
            "radius": 24,
            "spread": 0,
            "visible": True,
        },
    ]


# ---------------------------------------------------------------------------
# Crisp 24x24 ViewBox Vector Paths (1.75px stroke, zero emoji)
# ---------------------------------------------------------------------------
ICONS: dict[str, str] = {
    "home": "M3 10.5L12 3L21 10.5V20C21 20.55 20.55 21 20 21H15V14H9V21H4C3.45 21 3 20.55 3 20V10.5Z",
    "tx": "M6 3H18V21L15 19L12 21L9 19L6 21V3ZM9 8H15M9 12H15M9 16H13",
    "chart": "M4 20H20M7 16V11M12 16V6M17 16V9",
    "chat": "M4 5H20V16H8L4 20V5ZM8 9H16M8 12H13",
    "inbox": "M4 4H20V16L16 20H8L4 16V4ZM4 13H9L10.5 15H13.5L15 13H20",
    "eye": "M2 12C4.5 7.5 8 5.5 12 5.5C16 5.5 19.5 7.5 22 12C19.5 16.5 16 18.5 12 18.5C8 18.5 4.5 16.5 2 12ZM12 9.5C10.6 9.5 9.5 10.6 9.5 12C9.5 13.4 10.6 14.5 12 14.5C13.4 14.5 14.5 13.4 14.5 12C14.5 10.6 13.4 9.5 12 9.5Z",
    "settings": "M12 8.5C10.07 8.5 8.5 10.07 8.5 12C8.5 13.93 10.07 15.5 12 15.5C13.93 15.5 15.5 13.93 15.5 12C15.5 10.07 13.93 8.5 12 8.5ZM19.4 15L21 12L19.4 9L17 8.2L15.8 5.8L12 4.5L8.2 5.8L7 8.2L4.6 9L3 12L4.6 15L7 15.8L8.2 18.2L12 19.5L15.8 18.2L17 15.8L19.4 15Z",
    "wallet": "M3 6C3 4.9 3.9 4 5 4H19C20.1 4 21 4.9 21 6V18C21 19.1 20.1 20 19 20H5C3.9 20 3 19.1 3 18V6ZM15 10H21V14H15C13.9 14 13 13.1 13 12C13 10.9 13.9 10 15 10Z",
    "goal": "M12 3C7.03 3 3 7.03 3 12C3 16.97 7.03 21 12 21C16.97 21 21 16.97 21 12C21 7.03 16.97 3 12 3ZM12 7.5C9.51 7.5 7.5 9.51 7.5 12C7.5 14.49 9.51 16.5 12 16.5C14.49 16.5 16.5 14.49 16.5 12C16.5 9.51 14.49 7.5 12 7.5ZM12 11V13M11 12H13",
    "bill": "M5 3H19V21L16 19.5L12 21L8 19.5L5 21V3ZM8 8H16M8 12H13M8 16H11",
    "grid": "M4 4H10V10H4V4ZM14 4H20V10H14V4ZM4 14H10V20H4V14ZM14 14H20V20H14V14Z",
    "debt": "M7 7H17M17 7L14 4M17 7L14 10M17 17H7M7 17L10 14M7 17L10 20",
    "pen": "M4 20H8L18.5 9.5C19.3 8.7 19.3 7.3 18.5 6.5L17.5 5.5C16.7 4.7 15.3 4.7 14.5 5.5L4 16V20Z",
    "scan": "M4 8V5C4 4.45 4.45 4 5 4H8M16 4H19C19.55 4 20 4.45 20 5V8M20 16V19C20 19.55 19.55 20 19 20H16M8 20H5C4.45 20 4 19.55 4 19V16M7 12H17",
    "mic": "M12 3C10.34 3 9 4.34 9 6V11C9 12.66 10.34 14 12 14C13.66 14 15 12.66 15 11V6C15 4.34 13.66 3 12 3ZM6 11C6 14.31 8.69 17 12 17C15.31 17 18 14.31 18 11M12 17V21M9 21H15",
    "plus": "M12 5V19M5 12H19",
    "back": "M15 5L8 12L15 19",
    "search": "M10.5 4C6.91 4 4 6.91 4 10.5C4 14.09 6.91 17 10.5 17C14.09 17 17 14.09 17 10.5C17 6.91 14.09 4 10.5 4ZM15.5 15.5L20 20",
    "coffee": "M4 8H16V15C16 17.76 13.76 20 11 20H9C6.24 20 4 17.76 4 15V8ZM16 9H18.5C19.88 9 21 10.12 21 11.5C21 12.88 19.88 14 18.5 14H16",
    "car": "M5 11L6.5 6.5H17.5L19 11M4 11H20V17H4V11ZM7 14H8M16 14H17",
    "bolt": "M13 3L5 14H12L11 21L19 10H12L13 3Z",
    "lock": "M6 10H18V20H6V10ZM8 10V7C8 4.79 9.79 3 12 3C14.21 3 16 4.79 16 7V10",
    "fingerprint": "M12 4C8.5 4 6 6.5 6 10V13M18 13V10C18 8.2 17.2 6.6 15.9 5.5M9 11V14C9 16.5 10.5 19 12 20M15 11V15C15 17 14 18.5 13 19.5M12 8V14",
    "check": "M5 12.5L9.5 17L19 7",
    "close": "M6 6L18 18M18 6L6 18",
    "send": "M4 12L20 4L14 20L11 13L4 12Z",
    "key": "M15 7.5C15 9.99 12.99 12 10.5 12C8.01 12 6 9.99 6 7.5C6 5.01 8.01 3 10.5 3C12.99 3 15 5.01 15 7.5ZM10.5 12V21M10.5 17H14",
}


# ---------------------------------------------------------------------------
# Node Builder Helpers
# ---------------------------------------------------------------------------
def txt(
    text: str,
    size: int = 14,
    weight: int = 400,
    color: Any = None,
    *,
    font: str = FONT_UI,
    align: str = "left",
    tnum: bool = False,
    line_height: int | str = "auto",
    width: int | None = None,
    fill_h: bool = False,
    name: str | None = None,
) -> dict[str, Any]:
    props: dict[str, Any] = {
        "fontFamily": font,
        "fontWeight": weight,
        "fontSize": size,
        "fill": color if color is not None else v("text/primary"),
        "textAlign": align,
        "lineHeight": line_height,
        "letterSpacing": 0,
    }
    if tnum:
        props["features"] = {"tnum": True}
    if fill_h:
        props["sizingH"] = "fill"
    elif width is not None:
        props["textAutoResize"] = "height"
    node: dict[str, Any] = {
        "type": "text",
        "name": name or text[:24],
        "text": text,
        "props": props,
    }
    if width is not None:
        node["width"] = width
    return node


def icon(
    key: str,
    size: int = 18,
    color: Any = None,
    stroke_weight: float = 1.75,
    name: str | None = None,
) -> dict[str, Any]:
    return {
        "type": "vector",
        "name": name or f"ic/{key}",
        "path": ICONS[key],
        "width": size,
        "height": size,
        "props": {
            "fill": "none",
            "stroke": color if color is not None else v("text/secondary"),
            "strokeWeight": stroke_weight,
            "strokeCap": "round",
            "strokeJoin": "round",
        },
    }


def hstack(
    name: str,
    children: list[dict[str, Any]],
    *,
    gap: int = 8,
    pad: int | list[int] = 0,
    main_align: str = "min",
    cross_align: str = "center",
    fill: Any = "none",
    stroke: Any = None,
    stroke_w: float = 1,
    radius: int = 0,
    width: int | None = None,
    height: int | None = None,
    fill_h: bool = False,
    hug_h: bool = False,
    hug_v: bool = True,
    x: int | None = None,
    y: int | None = None,
    effects: list[dict[str, Any]] | None = None,
    clip: bool = False,
) -> dict[str, Any]:
    props: dict[str, Any] = {
        "layout": "horizontal",
        "gap": gap,
        "padding": pad,
        "mainAlign": main_align,
        "crossAlign": cross_align,
        "fill": fill,
        "clip": clip,
    }
    if stroke is not None:
        props["stroke"] = stroke
        props["strokeWeight"] = stroke_w
        props["strokeAlign"] = "inside"
    if radius:
        props["cornerRadius"] = radius
        props["cornerSmoothing"] = 0.6
    if effects:
        props["effects"] = effects
    if fill_h:
        props["sizingH"] = "fill"
    elif hug_h:
        props["sizingH"] = "hug"
    elif width is not None:
        props["sizingH"] = "fixed"
    if hug_v and height is None:
        props["sizingV"] = "hug"
    elif height is not None:
        props["sizingV"] = "fixed"
    node: dict[str, Any] = {"type": "frame", "name": name, "props": props, "children": children}
    if width is not None:
        node["width"] = width
    if height is not None:
        node["height"] = height
    if x is not None:
        node["x"] = x
    if y is not None:
        node["y"] = y
    return node


def vstack(
    name: str,
    children: list[dict[str, Any]],
    *,
    gap: int = 8,
    pad: int | list[int] = 0,
    main_align: str = "min",
    cross_align: str = "min",
    fill: Any = "none",
    stroke: Any = None,
    stroke_w: float = 1,
    radius: int = 0,
    width: int | None = None,
    height: int | None = None,
    fill_h: bool = False,
    hug_v: bool = True,
    x: int | None = None,
    y: int | None = None,
    effects: list[dict[str, Any]] | None = None,
    clip: bool = False,
) -> dict[str, Any]:
    props: dict[str, Any] = {
        "layout": "vertical",
        "gap": gap,
        "padding": pad,
        "mainAlign": main_align,
        "crossAlign": cross_align,
        "fill": fill,
        "clip": clip,
    }
    if stroke is not None:
        props["stroke"] = stroke
        props["strokeWeight"] = stroke_w
        props["strokeAlign"] = "inside"
    if radius:
        props["cornerRadius"] = radius
        props["cornerSmoothing"] = 0.6
    if effects:
        props["effects"] = effects
    if fill_h:
        props["sizingH"] = "fill"
    elif width is not None:
        props["sizingH"] = "fixed"
    if hug_v and height is None:
        props["sizingV"] = "hug"
    elif height is not None:
        props["sizingV"] = "fixed"
    node: dict[str, Any] = {"type": "frame", "name": name, "props": props, "children": children}
    if width is not None:
        node["width"] = width
    if height is not None:
        node["height"] = height
    if x is not None:
        node["x"] = x
    if y is not None:
        node["y"] = y
    return node


def rect(
    name: str,
    width: int,
    height: int,
    fill: Any,
    *,
    radius: int = 0,
    stroke: Any = None,
    stroke_w: float = 1,
    x: int = 0,
    y: int = 0,
) -> dict[str, Any]:
    props: dict[str, Any] = {"fill": fill}
    if radius:
        props["cornerRadius"] = radius
    if stroke is not None:
        props["stroke"] = stroke
        props["strokeWeight"] = stroke_w
        props["strokeAlign"] = "inside"
    return {
        "type": "rectangle",
        "name": name,
        "x": x,
        "y": y,
        "width": width,
        "height": height,
        "props": props,
    }


def badge_pill(
    label: str,
    bg: Any,
    fg: Any,
    *,
    ic: str | None = None,
) -> dict[str, Any]:
    items: list[dict[str, Any]] = []
    if ic:
        items.append(icon(ic, size=13, color=fg, stroke_weight=1.75))
    items.append(txt(label, size=12, weight=500, color=fg, tnum=True))
    return hstack(
        f"Badge/{label}",
        items,
        gap=4,
        pad=[4, 12, 4, 12],
        fill=bg,
        radius=8,
        hug_h=True,
    )


def btn(
    label: str,
    variant: str = "primary",
    *,
    width: int | None = None,
    fill_h: bool = False,
    height: int = 44,
    ic: str | None = None,
) -> dict[str, Any]:
    if variant == "primary":
        bg, fg, brd = v("seal/primary"), v("seal/onPrimary"), None
    elif variant == "secondary":
        bg, fg, brd = v("bg/subtle"), v("text/primary"), v("border/hairline")
    elif variant == "danger":
        bg, fg, brd = v("semantic/expenseBg"), v("semantic/expense"), None
    else:
        bg, fg, brd = "none", v("accent/primary"), v("border/strong")
    items: list[dict[str, Any]] = []
    if ic:
        items.append(icon(ic, size=16, color=fg))
    items.append(txt(label, size=14, weight=600, color=fg))
    return hstack(
        f"Btn/{label}",
        items,
        gap=8,
        pad=[0, 16, 0, 16],
        main_align="center",
        cross_align="center",
        fill=bg,
        stroke=brd,
        radius=12,
        width=width,
        height=height,
        fill_h=fill_h,
        hug_h=(width is None and not fill_h),
    )


def monogram_badge(code: str, color_hex: str, size: int = 36) -> dict[str, Any]:
    return hstack(
        f"Wallet/{code}",
        [txt(code, size=12, weight=600, color="#FFFFFF", font=FONT_MONO)],
        pad=0,
        main_align="center",
        cross_align="center",
        fill=color_hex,
        radius=12,
        width=size,
        height=size,
    )


def money_row(prefix: str, amount: str, size: int = 32, color: Any = None, *, prefix_color: Any = None) -> dict[str, Any]:
    fg = color if color is not None else v("text/primary")
    pfg = prefix_color if prefix_color is not None else v("text/secondary")
    return hstack(
        f"Money/{amount}",
        [
            txt(prefix, size=max(12, int(size * 0.56)), weight=400, color=pfg, font=FONT_DISPLAY),
            txt(amount, size=size, weight=600, color=fg, font=FONT_DISPLAY, tnum=True),
        ],
        gap=4,
        cross_align="baseline",
        hug_h=True,
    )


def toggle_switch(on: bool, name: str = "Toggle") -> dict[str, Any]:
    track_fill = v("accent/primary") if on else v("bg/subtle")
    thumb_fill = v("accent/onPrimary") if on else v("text/muted")
    return hstack(
        name,
        [rect("Thumb", 16, 16, thumb_fill, radius=8)],
        pad=4,
        main_align="max" if on else "min",
        cross_align="center",
        fill=track_fill,
        stroke=None if on else v("border/strong"),
        radius=12,
        width=44,
        height=24,
    )


def status_bar() -> dict[str, Any]:
    fg = v("text/primary")
    return hstack(
        "StatusBar",
        [
            txt("09:41", size=12, weight=600, color=fg, tnum=True),
            hstack("SysIcons", [txt("5G", size=12, weight=600, color=fg), rect("Battery", 20, 12, fg, radius=4)], gap=8, hug_h=True),
        ],
        pad=[12, 20, 8, 20],
        main_align="spaceBetween",
        width=390,
        height=40,
        x=0,
        y=0,
    )


def screen_header(
    title: str,
    subtitle: str | None = None,
    *,
    show_back: bool = False,
    right_icons: list[str] | None = None,
) -> dict[str, Any]:
    left_children: list[dict[str, Any]] = []
    if show_back:
        left_children.append(
            hstack(
                "BtnBack",
                [icon("back", size=18, color=v("text/primary"))],
                main_align="center",
                fill=v("bg/surface"),
                stroke=v("border/hairline"),
                radius=12,
                width=40,
                height=40,
            )
        )
    title_col = vstack(
        "TitleCol",
        [txt(title, size=22, weight=600, font=FONT_DISPLAY)]
        + ([txt(subtitle, size=12, weight=400, color=v("text/muted"))] if subtitle else []),
        gap=2,
    )
    left_children.append(title_col)
    left = hstack("HeaderLeft", left_children, gap=12, hug_h=True)

    right_children = [
        hstack(
            f"Action/{ic_k}",
            [icon(ic_k, size=18, color=v("text/primary"))],
            main_align="center",
            fill=v("bg/surface"),
            stroke=v("border/hairline"),
            radius=12,
            width=40,
            height=40,
        )
        for ic_k in (right_icons or [])
    ]
    right = hstack("HeaderRight", right_children, gap=8, hug_h=True)
    return hstack("AppHeader", [left, right], main_align="spaceBetween", cross_align="center", width=350, height=44)


# ---------------------------------------------------------------------------
# Core V2-B Components (Colored Hero + Cardless Rows + Tinted Category Icons)
# ---------------------------------------------------------------------------
def colored_hero_card(hidden: bool = False) -> dict[str, Any]:
    bal = "••••••••" if hidden else "14.850.000"
    in_t = "+Rp ••• masuk" if hidden else "+Rp 8,4jt masuk"
    out_t = "-Rp ••• keluar" if hidden else "-Rp 3,1jt keluar"
    spark = {
        "type": "frame",
        "name": "BalanceSparkline",
        "width": 310,
        "height": 44,
        "props": {"fill": "none", "clip": False},
        "children": [
            {
                "type": "vector",
                "name": "Curve30d",
                "x": 0,
                "y": 4,
                "width": 302,
                "height": 36,
                "path": "M2 32 C38 28, 62 34, 98 22 C132 12, 158 26, 196 14 C230 6, 264 12, 300 4",
                "props": {"fill": "none", "stroke": v("hero/sparkline"), "strokeWeight": 2.25, "strokeCap": "round"},
            },
            {"type": "ellipse", "name": "LiveDot", "x": 297, "y": 4, "width": 8, "height": 8, "props": {"fill": v("hero/sparkline")}},
        ],
    }
    return vstack(
        "HeroMomentCard",
        [
            hstack(
                "HeroTop",
                [
                    txt("Total saldo bersih", size=13, weight=500, color=v("hero/muted")),
                    badge_pill("Desember 2026", v("hero/chip"), v("hero/text")),
                ],
                main_align="spaceBetween",
                fill_h=True,
            ),
            hstack(
                "HeroBal",
                [
                    txt("Rp", size=18, weight=500, color=v("hero/muted"), font=FONT_DISPLAY),
                    txt(bal, size=32, weight=600, color=v("hero/text"), font=FONT_DISPLAY, tnum=True, line_height=40),
                ],
                gap=6,
                cross_align="baseline",
            ),
            spark,
            hstack(
                "HeroFooter",
                [
                    txt(in_t, size=12, weight=600, color=v("hero/income"), tnum=True),
                    txt(out_t, size=12, weight=600, color=v("hero/expense"), tnum=True),
                    txt("Sisa aman 142rb/hr", size=12, weight=500, color=v("hero/muted"), tnum=True),
                ],
                main_align="spaceBetween",
                width=310,
            ),
        ],
        gap=12,
        pad=20,
        fill=v("hero/surface"),
        radius=20,
        width=350,
    )


def tx_row(
    title: str,
    meta: str,
    amount: str,
    *,
    kind: str = "expense",
    ic_key: str = "coffee",
    cat_token: str = "food",
    width: int = 350,
) -> dict[str, Any]:
    if kind == "income":
        amt_c = v("semantic/income")
        ic_fg, ic_bg = v("semantic/income"), v("semantic/incomeBg")
    elif kind == "transfer":
        amt_c = v("accent/primary")
        ic_fg, ic_bg = v("accent/primary"), v("accent/container")
    else:
        amt_c = v("semantic/expense")  # Expenses ALWAYS RED
        ic_fg = v(f"cat/{cat_token}")
        ic_bg = v(f"cat/{cat_token}Bg")

    return hstack(
        f"Tx/{title}",
        [
            hstack(
                "TxLeft",
                [
                    hstack(
                        "TxIcon",
                        [icon(ic_key, size=17, color=ic_fg)],
                        main_align="center",
                        fill=ic_bg,
                        radius=12,
                        width=40,
                        height=40,
                    ),
                    vstack(
                        "TxMeta",
                        [
                            txt(title, size=14, weight=500),
                            txt(meta, size=12, color=v("text/muted")),
                        ],
                        gap=2,
                    ),
                ],
                gap=12,
                hug_h=True,
            ),
            txt(amount, size=14, weight=600, color=amt_c, tnum=True, align="right"),
        ],
        main_align="spaceBetween",
        cross_align="center",
        width=width,
        height=56,
    )


def budget_strip_open(pct: int = 64, state: str = "normal") -> dict[str, Any]:
    bar_c = v("accent/primary")
    status_lbl = f"{pct}% · Sisa Rp 1,73jt"
    lbl_c = v("text/muted")
    if state == "warning":
        bar_c = v("semantic/warning")
        status_lbl = f"{pct}% mendekati batas"
        lbl_c = v("semantic/warning")
    elif state == "over":
        bar_c = v("semantic/expense")
        status_lbl = f"{pct}% melebihi batas"
        lbl_c = v("semantic/expense")
    fill_w = max(24, min(350, int(350 * min(pct, 100) / 100)))
    return vstack(
        "BudgetOpen",
        [
            hstack(
                "BH",
                [
                    txt("Anggaran Desember", size=15, weight=600),
                    txt(status_lbl, size=12, weight=500, color=lbl_c, tnum=True),
                ],
                main_align="spaceBetween",
                width=350,
            ),
            hstack(
                "BTrack",
                [
                    rect("BFill", fill_w, 8, bar_c, radius=4),
                    rect("PaceMarker", 2, 12, v("text/primary"), x=156, y=-2),
                ],
                fill=v("bg/subtle"),
                radius=4,
                width=350,
                height=8,
                clip=False,
            ),
        ],
        gap=8,
        width=350,
    )


def donut_pie_card() -> dict[str, Any]:
    slices = [
        ("Makanan", "41%", "Rp 1,28jt", v("cat/food"), -90, 144),
        ("Utilitas", "24%", "Rp 749rb", v("cat/util"), 58, 84),
        ("Transport", "19%", "Rp 593rb", v("cat/trans"), 146, 66),
        ("Lainnya", "16%", "Rp 498rb", v("cat/other"), 216, 50),
    ]
    ring = {
        "type": "frame",
        "name": "DonutRing",
        "width": 124,
        "height": 124,
        "props": {"fill": "none", "clip": False},
        "children": [
            {"type": "ellipse", "name": f"Slice/{lbl}", "x": 0, "y": 0, "width": 124, "height": 124, "props": {"fill": clr, "arcStart": sa, "arcSweep": sw, "arcInner": 0.64}}
            for lbl, _, _, clr, sa, sw in slices
        ]
        + [
            vstack(
                "DonutCenter",
                [txt("Total", size=11, color=v("text/muted")), txt("Rp 3,1jt", size=14, weight=600, tnum=True)],
                gap=0,
                main_align="center",
                cross_align="center",
                fill=v("bg/surface"),
                radius=36,
                width=72,
                height=72,
                x=26,
                y=26,
            )
        ],
    }
    legend = vstack(
        "PieLegend",
        [
            hstack(
                f"Leg/{lbl}",
                [
                    hstack("LL", [rect("Dot", 8, 8, clr, radius=4), txt(lbl, size=12, weight=500, color=v("text/secondary"))], gap=8),
                    hstack("LR", [txt(pct, size=12, color=v("text/muted"), tnum=True), txt(amt, size=12, weight=600, tnum=True)], gap=8),
                ],
                main_align="spaceBetween",
                width=178,
                height=24,
            )
            for lbl, pct, amt, clr, _, _ in slices
        ],
        gap=8,
    )
    return vstack(
        "DonutPieCard",
        [
            hstack("PH", [txt("Proporsi pengeluaran", size=15, weight=600), badge_pill("Ketuk detail", v("accent/container"), v("accent/onContainer"))], main_align="spaceBetween", fill_h=True),
            hstack("PB", [ring, legend], gap=16, cross_align="center"),
        ],
        gap=12,
        pad=16,
        fill=v("bg/surface"),
        stroke=v("border/hairline"),
        radius=16,
        width=350,
    )


# ---------------------------------------------------------------------------
# Selective Liquid Glass Floating Overlays (4 Real Tabs: Home · Transaksi · Analitik · Chat)
# ---------------------------------------------------------------------------
def floating_glass_capture_bar(placeholder: str = "Catat: kopi 28rb gopay", *, dark: bool = False, y: int = 696) -> dict[str, Any]:
    return hstack(
        "GlassSmartCaptureBar",
        [
            hstack("CapturePrompt", [icon("pen", size=16, color=v("accent/primary")), txt(placeholder, size=14, color=v("text/secondary"))], gap=8, hug_h=True),
            hstack(
                "CaptureActions",
                [
                    icon("scan", size=18, color=v("text/secondary")),
                    icon("mic", size=18, color=v("text/secondary")),
                    hstack("NumpadTrigger", [icon("plus", size=16, color=v("seal/onPrimary"), stroke_weight=2.0)], main_align="center", fill=v("seal/primary"), radius=16, width=32, height=32),
                ],
                gap=12,
                hug_h=True,
            ),
        ],
        pad=[8, 12, 8, 16],
        main_align="spaceBetween",
        cross_align="center",
        fill=v("glass/fill"),
        stroke=v("glass/stroke"),
        radius=28,
        width=358,
        height=56,
        x=16,
        y=y,
        effects=glass_effects(dark),
        clip=True,
    )


def floating_glass_nav_dock(active: str = "home", *, dark: bool = False, y: int = 764) -> dict[str, Any]:
    tabs = [
        ("home", "Home", "home"),
        ("tx", "Transaksi", "tx"),
        ("analytics", "Analitik", "chart"),
        ("chat", "Chat", "chat"),
    ]
    children = []
    for key, label, ic_key in tabs:
        is_act = key == active
        c = v("accent/primary") if is_act else v("text/muted")
        children.append(
            hstack(
                f"NavTab/{key}",
                [icon(ic_key, size=18, color=c)] + ([txt(label, size=13, weight=600, color=c)] if is_act else []),
                gap=8,
                pad=[0, 14, 0, 14],
                main_align="center",
                cross_align="center",
                fill=v("glass/pillActive") if is_act else "none",
                radius=20,
                height=44,
                hug_h=True,
            )
        )
    return hstack(
        "GlassNavDock",
        children,
        pad=8,
        main_align="spaceBetween",
        cross_align="center",
        fill=v("glass/fill"),
        stroke=v("glass/stroke"),
        radius=28,
        width=358,
        height=60,
        x=16,
        y=y,
        effects=glass_effects(dark),
        clip=True,
    )


def phone_shell(
    name: str,
    x: int,
    y: int,
    body_children: list[dict[str, Any]],
    overlays: list[dict[str, Any]] | None = None,
    *,
    bg_fill: Any = None,
) -> dict[str, Any]:
    body = vstack("ScrollBody", body_children, gap=16, pad=[48, 20, 152, 20], width=390, x=0, y=0)
    children = [body, status_bar()] + (overlays or [])
    return {
        "type": "frame",
        "name": name,
        "x": x,
        "y": y,
        "width": 390,
        "height": 844,
        "props": {
            "fill": bg_fill if bg_fill is not None else v("bg/canvas"),
            "cornerRadius": 36,
            "cornerSmoothing": 0.6,
            "stroke": v("border/strong"),
            "strokeWeight": 1,
            "strokeAlign": "inside",
            "clip": True,
        },
        "children": children,
    }


# ---------------------------------------------------------------------------
# Screen Builders
# ---------------------------------------------------------------------------
def build_onboarding_step1(x: int, y: int) -> dict[str, Any]:
    highlights = [
        ("100% lokal di perangkat", "Data keuangan tersimpan privat di SQLite tanpa akun cloud"),
        ("Catat bahasa Indonesia", "Ketik santai seperti kopi 28rb gopay atau pakai suara"),
        ("Dompet fisik dan digital", "Pantau kas tunai sekaligus sub-dompet e-wallet terpisah"),
    ]
    hl_cards = [
        vstack(
            f"HL/{t}",
            [txt(t, size=14, weight=600), txt(d, size=12, color=v("text/secondary"), width=318)],
            gap=4,
            pad=12,
            fill=v("bg/surface"),
            stroke=v("border/hairline"),
            radius=12,
            width=350,
        )
        for t, d in highlights
    ]
    return phone_shell(
        "01A Onboarding — Welcome",
        x,
        y,
        [
            hstack(
                "StepTop1",
                [
                    hstack("BrandMark", [monogram_badge("索", "#1A2B49", 32), txt("Sakuin", size=18, weight=600, font=FONT_DISPLAY)], gap=8, hug_h=True),
                    badge_pill("1 / 3", v("bg/subtle"), v("text/secondary")),
                ],
                main_align="spaceBetween",
                width=350,
            ),
            vstack(
                "HeroCopy1",
                [
                    txt("Buku kas harian yang cepat dan tenang", size=24, weight=600, font=FONT_DISPLAY, width=350, line_height=30),
                    txt("Siapkan profil singkat dalam kurang dari 45 detik.", size=14, color=v("text/secondary"), width=350),
                ],
                gap=8,
            ),
            vstack(
                "NameInputCard",
                [
                    txt("Nama panggilan (opsional)", size=12, weight=500, color=v("text/secondary")),
                    hstack("InputName", [txt("Naufal", size=15, weight=500)], pad=[0, 12, 0, 12], fill=v("bg/elevated"), stroke=v("border/strong"), radius=12, width=318, height=44),
                ],
                gap=8,
                pad=16,
                fill=v("bg/surface"),
                stroke=v("border/hairline"),
                radius=16,
                width=350,
            ),
            vstack("Highlights", hl_cards, gap=8, width=350),
            vstack("BottomCta1", [btn("Lanjut ke Dompet", "primary", fill_h=True, height=48), btn("Lewati Setup", "ghost", fill_h=True, height=44)], gap=8, width=350),
        ],
    )


def build_onboarding_step2(x: int, y: int) -> dict[str, Any]:
    return phone_shell(
        "01B Onboarding — Dual Wallet",
        x,
        y,
        [
            hstack("StepTop2", [txt("Atur dompet awal", size=20, weight=600, font=FONT_DISPLAY), badge_pill("2 / 3", v("bg/subtle"), v("text/secondary"))], main_align="spaceBetween", width=350),
            txt("Masukkan saldo saat ini agar neraca awal langsung akurat.", size=14, color=v("text/secondary"), width=350),
            vstack(
                "WalletBalancesCard",
                [
                    txt("Saldo Kas Fisik (Tunai)", size=12, weight=500, color=v("text/secondary")),
                    hstack("InputPhys", [money_row("Rp", "2.650.000", 20)], pad=[0, 12, 0, 12], fill=v("bg/elevated"), stroke=v("border/strong"), radius=12, width=318, height=48),
                    txt("Saldo Dompet Digital", size=12, weight=500, color=v("text/secondary")),
                    hstack("InputDig", [money_row("Rp", "12.200.000", 20)], pad=[0, 12, 0, 12], fill=v("bg/elevated"), stroke=v("border/hairline"), radius=12, width=318, height=48),
                ],
                gap=12,
                pad=16,
                fill=v("bg/surface"),
                stroke=v("border/hairline"),
                radius=16,
                width=350,
            ),
            vstack(
                "EwalletSuggestions",
                [
                    txt("Aktifkan sub-dompet cepat (1-tap)", size=13, weight=600),
                    hstack("EWRow1", [badge_pill("GP GoPay", v("accent/container"), v("accent/onContainer")), badge_pill("OV OVO", v("bg/subtle"), v("text/secondary")), badge_pill("DN DANA", v("accent/container"), v("accent/onContainer"))], gap=8),
                    hstack("EWRow2", [badge_pill("SP ShopeePay", v("bg/subtle"), v("text/secondary")), badge_pill("BC Bank BCA", v("accent/container"), v("accent/onContainer"))], gap=8),
                    btn("Buat Dompet Sendiri", "ghost", fill_h=True, height=40, ic="plus"),
                ],
                gap=12,
                pad=16,
                fill=v("bg/surface"),
                stroke=v("border/hairline"),
                radius=16,
                width=350,
            ),
            hstack("Step2Nav", [btn("Kembali", "secondary", width=116, height=48), btn("Lanjut ke Anggaran", "primary", width=222, height=48)], main_align="spaceBetween", width=350),
        ],
    )


def build_onboarding_custom_wallet(x: int, y: int) -> dict[str, Any]:
    swatches = ["#1A2B49", "#0D74C4", "#C83E24", "#5D3FD3", "#9A6B2F", "#157A4B"]
    swatch_nodes = [
        rect(f"Sw/{c}", 32, 32, c, radius=16, stroke=v("text/primary") if idx == 1 else None, stroke_w=2)
        for idx, c in enumerate(swatches)
    ]
    sheet = vstack(
        "CustomWalletSheet",
        [
            hstack("HandleCW", [rect("SheetHandleCW", 40, 4, v("border/strong"), radius=2)], main_align="center", width=350),
            hstack("CWHead", [txt("Buat dompet sendiri", size=18, weight=600, font=FONT_DISPLAY), icon("close", size=18, color=v("text/secondary"))], main_align="spaceBetween", fill_h=True),
            vstack(
                "CWNameGrp",
                [
                    txt("Nama dompet", size=12, weight=500, color=v("text/secondary")),
                    hstack("CWNameField", [txt("SeaBank", size=15, weight=500)], pad=[0, 12, 0, 12], fill=v("bg/elevated"), stroke=v("accent/primary"), stroke_w=1.5, radius=12, width=350, height=44),
                ],
                gap=8,
            ),
            hstack("CWTypeSeg", [badge_pill("Dompet Digital", v("accent/primary"), v("accent/onPrimary")), badge_pill("Kas Fisik", v("bg/subtle"), v("text/secondary"))], gap=8),
            vstack(
                "CWBalGrp",
                [
                    txt("Saldo awal", size=12, weight=500, color=v("text/secondary")),
                    hstack("CWBalField", [money_row("Rp", "1.500.000", 20)], pad=[0, 12, 0, 12], fill=v("bg/elevated"), stroke=v("border/hairline"), radius=12, width=350, height=44),
                ],
                gap=8,
            ),
            vstack(
                "CWBadgeGrp",
                [
                    txt("Monogram dan warna lencana", size=12, weight=500, color=v("text/secondary")),
                    hstack("CWBadgeRow", [monogram_badge("SB", "#0D74C4", 40), *swatch_nodes], gap=12, cross_align="center"),
                ],
                gap=8,
            ),
            btn("Tambahkan ke Dompet Saya", "primary", fill_h=True, height=48, ic="check"),
        ],
        gap=12,
        pad=[16, 20, 28, 20],
        fill=v("bg/surface"),
        stroke=v("glass/stroke"),
        radius=24,
        width=390,
        height=560,
        x=0,
        y=284,
        effects=glass_effects(False),
    )
    return phone_shell("01B-2 Onboarding — Buat Dompet Kustom", x, y, [screen_header("Atur dompet awal", "Langkah 2 dari 3")], overlays=[rect("CWScrim", 390, 844, "#14182073"), sheet])


def build_onboarding_step3(x: int, y: int) -> dict[str, Any]:
    return phone_shell(
        "01C Onboarding — Budget & Guard",
        x,
        y,
        [
            hstack("StepTop3", [txt("Target anggaran", size=20, weight=600, font=FONT_DISPLAY), badge_pill("3 / 3", v("bg/subtle"), v("text/secondary"))], main_align="spaceBetween", width=350),
            txt("Tentukan batas belanja bulanan dan perlindungan lokal.", size=14, color=v("text/secondary"), width=350),
            vstack(
                "BudgetGoalCard",
                [
                    txt("Batas pengeluaran bulanan", size=12, color=v("text/muted")),
                    money_row("Rp", "4.850.000", 32),
                    hstack("Presets", [badge_pill("Rp 2jt", v("bg/subtle"), v("text/secondary")), badge_pill("Rp 3jt", v("bg/subtle"), v("text/secondary")), badge_pill("Rp 5jt", v("accent/primary"), v("accent/onPrimary")), badge_pill("Kustom", v("bg/subtle"), v("text/secondary"))], gap=8),
                ],
                gap=12,
                pad=16,
                fill=v("bg/surface"),
                stroke=v("border/hairline"),
                radius=16,
                width=350,
            ),
            vstack(
                "SafetyToggles",
                [
                    hstack("AlertRow", [vstack("ATxt", [txt("Peringatan batas 80% & 100%", size=14, weight=500), txt("Notifikasi saat belanja mendekati batas", size=12, color=v("text/muted"))], gap=2), toggle_switch(True, "SwAlert")], main_align="spaceBetween", width=318),
                    rect("OBDiv", 318, 1, v("border/hairline")),
                    hstack("PinRow", [vstack("PTxt", [txt("Kunci PIN 6-digit", size=14, weight=500), txt("Dapat diatur nanti di Pengaturan", size=12, color=v("text/muted"))], gap=2), toggle_switch(False, "SwPin")], main_align="spaceBetween", width=318),
                ],
                gap=12,
                pad=16,
                fill=v("bg/surface"),
                stroke=v("border/hairline"),
                radius=16,
                width=350,
            ),
            hstack("Step3Nav", [btn("Kembali", "secondary", width=116, height=48), btn("Mulai Gunakan Sakuin", "primary", width=222, height=48, ic="check")], main_align="spaceBetween", width=350),
        ],
    )


def build_home(x: int, y: int, *, dark: bool = False) -> dict[str, Any]:
    suffix = " (Dark)" if dark else ""
    wallets = [("Kas Fisik", "Rp 2,65jt", v("text/primary")), ("GoPay", "Rp 2,45jt", v("cat/food")), ("DANA", "Rp 5,95jt", v("cat/trans"))]
    wallet_strip = hstack(
        "WalletStrip",
        [
            vstack(f"W/{wn}", [txt(wn, size=12, weight=500, color=v("text/muted")), txt(wb, size=16, weight=600, color=wc, font=FONT_DISPLAY, tnum=True)], gap=4, pad=[12, 14, 12, 14], fill=v("bg/surface"), stroke=v("border/hairline"), radius=14, width=112)
            for wn, wb, wc in wallets
        ],
        gap=8,
        width=350,
    )
    quick_chips = hstack(
        "QuickModules",
        [
            badge_pill("Target", v("bg/subtle"), v("text/secondary")),
            badge_pill("Tagihan", v("bg/subtle"), v("text/secondary")),
            badge_pill("Utang", v("bg/subtle"), v("text/secondary")),
            badge_pill("Kategori", v("bg/subtle"), v("text/secondary")),
        ],
        gap=8,
        width=350,
    )
    tx_open = vstack(
        "RecentOpen",
        [
            hstack("RH", [txt("Transaksi terbaru", size=16, weight=600), txt("Lihat semua", size=13, weight=600, color=v("accent/primary"))], main_align="spaceBetween", width=350),
            tx_row("Kopi Kenangan", "GoPay · 09:15", "-Rp 28.000", kind="expense", ic_key="coffee", cat_token="food"),
            rect("D1", 350, 1, v("border/hairline")),
            tx_row("Gaji Proyek UI", "DANA · Kemarin", "+Rp 4.500.000", kind="income", ic_key="wallet"),
            rect("D2", 350, 1, v("border/hairline")),
            tx_row("GoRide Stasiun", "GoPay · Kemarin", "-Rp 24.000", kind="expense", ic_key="car", cat_token="trans"),
            rect("D3", 350, 1, v("border/hairline")),
            tx_row("Token Listrik", "OVO · 3 Des", "-Rp 202.500", kind="expense", ic_key="bolt", cat_token="util"),
        ],
        gap=4,
        width=350,
    )
    return phone_shell(
        f"02 Home{suffix}",
        x,
        y,
        [
            screen_header("Sakuin", "3 mutasi menunggu", right_icons=["inbox", "eye", "settings"]),
            colored_hero_card(hidden=False),
            wallet_strip,
            quick_chips,
            budget_strip_open(64, "normal"),
            tx_open,
        ],
        overlays=[floating_glass_capture_bar(dark=dark, y=696), floating_glass_nav_dock("home", dark=dark, y=764)],
    )


def build_transactions(x: int, y: int, *, dark: bool = False) -> dict[str, Any]:
    suffix = " (Dark)" if dark else ""
    totals = hstack(
        "RunningTotals",
        [
            vstack("In", [txt("Masuk", size=11, color=v("text/muted")), txt("+Rp 8,4jt", size=15, weight=600, color=v("semantic/income"), tnum=True)], gap=2),
            vstack("Out", [txt("Keluar", size=11, color=v("text/muted")), txt("-Rp 3,1jt", size=15, weight=600, color=v("semantic/expense"), tnum=True)], gap=2),
            vstack("Net", [txt("Bersih", size=11, color=v("text/muted")), txt("+Rp 5,3jt", size=15, weight=600, tnum=True)], gap=2),
        ],
        main_align="spaceBetween",
        pad=[8, 0, 8, 0],
        width=350,
    )
    list_open = vstack(
        "TxOpenList",
        [
            txt("Hari ini, 5 Des", size=13, weight=600, color=v("text/secondary")),
            tx_row("Kopi Kenangan", "GoPay · Makanan", "-Rp 28.000", kind="expense", ic_key="coffee", cat_token="food"),
            rect("TD1", 350, 1, v("border/hairline")),
            tx_row("Isi Saldo GoPay", "Kas Fisik -> GoPay", "Rp 200.000", kind="transfer", ic_key="debt"),
            rect("TD2", 350, 1, v("border/hairline")),
            tx_row("Makan Siang Warteg", "Kas Fisik · Makanan", "-Rp 22.000", kind="expense", ic_key="coffee", cat_token="food"),
            txt("Kemarin, 4 Des", size=13, weight=600, color=v("text/secondary")),
            tx_row("Gaji Proyek UI", "DANA · Pemasukan", "+Rp 4.500.000", kind="income", ic_key="wallet"),
            rect("TD3", 350, 1, v("border/hairline")),
            tx_row("Token Listrik", "OVO · Utilitas", "-Rp 202.500", kind="expense", ic_key="bolt", cat_token="util"),
        ],
        gap=4,
        width=350,
    )
    return phone_shell(
        f"03 Transactions{suffix}",
        x,
        y,
        [
            screen_header("Transaksi", "Desember 2026"),
            hstack("SearchBar", [icon("search", size=16, color=v("text/muted")), txt("Cari transaksi atau dompet", size=14, color=v("text/muted"))], gap=10, pad=[0, 14, 0, 14], fill=v("bg/surface"), stroke=v("border/hairline"), radius=12, width=350, height=44),
            hstack("FilterChips", [badge_pill("Semua", v("accent/primary"), v("accent/onPrimary")), badge_pill("Keluar", v("bg/subtle"), v("text/secondary")), badge_pill("Masuk", v("bg/subtle"), v("text/secondary")), badge_pill("Transfer", v("bg/subtle"), v("text/secondary"))], gap=8, width=350),
            totals,
            list_open,
        ],
        overlays=[floating_glass_nav_dock("tx", dark=dark, y=764)],
    )


def build_analytics(x: int, y: int, *, dark: bool = False) -> dict[str, Any]:
    suffix = " (Dark)" if dark else ""
    bars = [
        vstack(f"Bar/{m}", [hstack("Pair", [rect("Inc", 12, ih, v("accent/primary"), radius=4), rect("Exp", 12, eh, v("bg/subtle"), radius=4)], gap=4, cross_align="max", height=84), txt(m, size=12, color=v("text/muted"))], gap=6, cross_align="center")
        for m, eh, ih in [("Jul", 42, 68), ("Agu", 56, 72), ("Sep", 38, 60), ("Okt", 64, 78), ("Nov", 48, 82), ("Des", 36, 76)]
    ]
    cf_card = vstack(
        "CashflowChartCard",
        [
            hstack("ChartHead", [txt("Arus kas 6 bulan", size=15, weight=600), badge_pill("Tabungan 38%", v("semantic/incomeBg"), v("semantic/income"))], main_align="spaceBetween", fill_h=True),
            hstack(
                "KpiStrip",
                [
                    vstack("K1", [txt("Masuk", size=11, color=v("text/muted")), txt("+Rp 8,4jt", size=14, weight=600, color=v("semantic/income"), tnum=True)], gap=2),
                    vstack("K2", [txt("Keluar", size=11, color=v("text/muted")), txt("-Rp 3,1jt", size=14, weight=600, color=v("semantic/expense"), tnum=True)], gap=2),
                    vstack("K3", [txt("Bersih", size=11, color=v("text/muted")), txt("+Rp 5,3jt", size=14, weight=600, tnum=True)], gap=2),
                ],
                main_align="spaceBetween",
                width=318,
            ),
            hstack("BarPlot", bars, main_align="spaceBetween", cross_align="max", width=318, height=108),
        ],
        gap=12,
        pad=16,
        fill=v("bg/surface"),
        stroke=v("border/hairline"),
        radius=16,
        width=350,
    )
    health_open = vstack("HealthOpen", [txt("Skor kesehatan 84/100", size=15, weight=600), txt("Burn rate Rp 142.000/hari · Sisa aman 26 hari", size=12, color=v("text/muted"), tnum=True)], gap=2, width=350)
    return phone_shell(
        f"04 Analytics{suffix}",
        x,
        y,
        [screen_header("Analitik", "Jun – Des 2026"), health_open, donut_pie_card(), cf_card],
        overlays=[floating_glass_nav_dock("analytics", dark=dark, y=764)],
    )


def build_analytics_slice_detail(x: int, y: int, *, dark: bool = False) -> dict[str, Any]:
    suffix = " (Dark)" if dark else ""
    muted_slice = "#D8D3C8" if not dark else "#2C3038"
    mini_ring = {
        "type": "frame",
        "name": "MiniFocusRing",
        "width": 84,
        "height": 84,
        "props": {"fill": "none", "clip": False},
        "children": [
            {"type": "ellipse", "name": "MS1", "x": 0, "y": 0, "width": 84, "height": 84, "props": {"fill": v("cat/food"), "arcStart": -90, "arcSweep": 144, "arcInner": 0.64}},
            {"type": "ellipse", "name": "MS2", "x": 0, "y": 0, "width": 84, "height": 84, "props": {"fill": muted_slice, "arcStart": 58, "arcSweep": 208, "arcInner": 0.64}},
            vstack("MiniCenter", [txt("41%", size=14, weight=600, tnum=True)], main_align="center", cross_align="center", fill=v("bg/surface"), radius=24, width=48, height=48, x=18, y=18),
        ],
    }
    merchants = [("Superindo Kemang", "3 transaksi", "-Rp 410.000"), ("Warteg Bahari", "12 transaksi", "-Rp 264.000"), ("Kopi Kenangan", "6 transaksi", "-Rp 186.000")]
    m_rows = []
    for idx, (mn, mc, ma) in enumerate(merchants):
        m_rows.append(hstack(f"MR/{mn}", [vstack("MM", [txt(mn, size=14, weight=500), txt(mc, size=12, color=v("text/muted"))], gap=2), txt(ma, size=14, weight=600, color=v("semantic/expense"), tnum=True)], main_align="spaceBetween", width=318, height=44))
        if idx < len(merchants) - 1:
            m_rows.append(rect(f"MDiv{idx}", 318, 1, v("border/hairline")))

    sheet = vstack(
        "SliceDetailSheet",
        [
            hstack("HandleSD", [rect("SheetHandleSD", 40, 4, v("border/strong"), radius=2)], main_align="center", width=350),
            hstack("SDHead", [txt("Detail: Makanan & Warung", size=18, weight=600, font=FONT_DISPLAY), badge_pill("41% total", v("cat/foodBg"), v("cat/food"))], main_align="spaceBetween", fill_h=True),
            hstack(
                "SDFocusSummary",
                [
                    mini_ring,
                    vstack("SDSumTxt", [money_row("Rp", "1.280.000", 24, v("semantic/expense")), txt("+12% vs November 2026", size=12, color=v("semantic/warning")), txt("Batas kategori Rp 1.500.000 (85%)", size=12, color=v("text/muted"), tnum=True)], gap=4),
                ],
                gap=16,
                pad=12,
                fill=v("bg/elevated"),
                stroke=v("border/hairline"),
                radius=16,
                width=350,
            ),
            vstack("TopMerchants", [txt("Terbesar bulan ini", size=12, weight=600, color=v("text/secondary")), *m_rows], gap=4, pad=[12, 16, 12, 16], fill=v("bg/elevated"), stroke=v("border/hairline"), radius=16, width=350),
            btn("Lihat Semua Transaksi Makanan", "primary", fill_h=True, height=48),
        ],
        gap=12,
        pad=[16, 20, 28, 20],
        fill=v("bg/surface"),
        stroke=v("glass/stroke"),
        radius=24,
        width=390,
        height=590,
        x=0,
        y=254,
        effects=glass_effects(dark),
    )
    return phone_shell(f"04B Analytics — Slice Detail{suffix}", x, y, [screen_header("Analitik", "Jun – Des 2026")], overlays=[rect("SDScrim", 390, 844, "#0E111773"), sheet])


def build_chat(x: int, y: int, *, dark: bool = False) -> dict[str, Any]:
    suffix = " (Dark)" if dark else ""
    user_bubble = hstack(
        "UserQuery",
        [vstack("UBubble", [txt("Kenapa pengeluaran minggu ini naik?", size=14, color=v("hero/text"), width=230)], pad=[12, 16, 12, 16], fill=v("hero/surface"), radius=16, width=262)],
        main_align="max",
        width=350,
    )
    ai_bubble = vstack(
        "AssistantReply",
        [
            txt("Ada kenaikan Rp 385.000 dibanding rata-rata mingguan dari dua pos utama:", size=14, width=318, line_height=20, tnum=True),
            hstack("Row1", [txt("Makanan & Kopi (GoPay)", size=13, color=v("text/secondary")), txt("-Rp 210.000", size=13, weight=600, color=v("semantic/expense"), tnum=True)], main_align="spaceBetween", fill_h=True),
            rect("CD1", 318, 1, v("border/hairline")),
            hstack("Row2", [txt("Token Listrik (OVO)", size=13, color=v("text/secondary")), txt("-Rp 202.500", size=13, weight=600, color=v("semantic/expense"), tnum=True)], main_align="spaceBetween", fill_h=True),
            txt("Sisa anggaran Desember masih Rp 1.730.000 untuk 26 hari ke depan.", size=12, color=v("text/muted"), width=318, tnum=True),
        ],
        gap=10,
        pad=16,
        fill=v("bg/surface"),
        stroke=v("border/hairline"),
        radius=16,
        width=350,
    )
    quick_q = hstack("QuickPrompts", [badge_pill("Ringkasan bulan ini", v("bg/subtle"), v("text/secondary")), badge_pill("Dompet terboros", v("bg/subtle"), v("text/secondary"))], gap=8, width=350)
    glass_input = hstack(
        "GlassChatInput",
        [
            txt("Tanya kondisi keuanganmu", size=14, color=v("text/muted")),
            hstack("SendBtn", [icon("send", size=16, color=v("seal/onPrimary"))], main_align="center", fill=v("seal/primary"), radius=16, width=34, height=34),
        ],
        pad=[8, 12, 8, 16],
        main_align="spaceBetween",
        fill=v("glass/fill"),
        stroke=v("glass/stroke"),
        radius=28,
        width=358,
        height=52,
        x=16,
        y=698,
        effects=glass_effects(dark),
        clip=True,
    )
    return phone_shell(
        f"05 AI Chat{suffix}",
        x,
        y,
        [
            screen_header("Asisten Sakuin", "BYOK · Gemini 3.8 Flash", right_icons=["key"]),
            user_bubble,
            ai_bubble,
            quick_q,
        ],
        overlays=[glass_input, floating_glass_nav_dock("chat", dark=dark, y=764)],
    )


def build_smart_entry_ai(x: int, y: int, *, dark: bool = False) -> dict[str, Any]:
    suffix = " (Dark)" if dark else ""
    sheet = vstack(
        "SmartEntrySheet",
        [
            hstack("HandleWrap", [rect("SheetHandle", 40, 4, v("border/strong"), radius=2)], main_align="center", width=350),
            hstack("SheetTitleRow", [txt("Catat cepat", size=18, weight=600, font=FONT_DISPLAY), badge_pill("Ubah ke Numpad", v("bg/subtle"), v("text/secondary"))], main_align="spaceBetween", fill_h=True),
            hstack("PromptField", [icon("pen", size=16, color=v("accent/primary")), txt("beli kopi kenangan 28rb gopay", size=15, weight=500)], gap=10, pad=[0, 14, 0, 14], fill=v("bg/elevated"), stroke=v("accent/primary"), stroke_w=1.5, radius=12, width=350, height=48),
            vstack(
                "LiveParsedCard",
                [
                    hstack("ParsedTop", [txt("Hasil pembacaan lokal", size=12, weight=500, color=v("text/muted")), badge_pill("Pengeluaran", v("semantic/expenseBg"), v("semantic/expense"))], main_align="spaceBetween", fill_h=True),
                    money_row("-Rp", "28.000", 28, v("semantic/expense"), prefix_color=v("semantic/expense")),
                    hstack("ParsedTags", [badge_pill("Kopi Kenangan", v("bg/subtle"), v("text/primary")), badge_pill("Makanan & Minuman", v("cat/foodBg"), v("cat/food")), badge_pill("GoPay", v("bg/subtle"), v("text/primary"))], gap=6, width=318),
                ],
                gap=10,
                pad=16,
                fill=v("bg/elevated"),
                stroke=v("border/hairline"),
                radius=16,
                width=350,
            ),
            txt("Pilih dompet", size=12, weight=500, color=v("text/secondary")),
            hstack("WalletPills", [badge_pill("GoPay", v("accent/primary"), v("accent/onPrimary")), badge_pill("Kas Fisik", v("bg/subtle"), v("text/secondary")), badge_pill("OVO", v("bg/subtle"), v("text/secondary")), badge_pill("DANA", v("bg/subtle"), v("text/secondary"))], gap=8, width=350),
            btn("Simpan Transaksi", "primary", fill_h=True, height=48, ic="check"),
        ],
        gap=12,
        pad=[16, 20, 32, 20],
        fill=v("bg/surface"),
        stroke=v("glass/stroke"),
        radius=24,
        width=390,
        height=614,
        x=0,
        y=230,
        effects=glass_effects(dark),
    )
    return phone_shell(f"06 Smart Entry AI{suffix}", x, y, [screen_header("Sakuin", "Desember 2026"), colored_hero_card()], overlays=[rect("BackdropScrim", 390, 844, "#0E111773"), sheet])


def build_smart_entry_numpad(x: int, y: int) -> dict[str, Any]:
    ops = ["+", "−", "×", "÷", "="]
    op_row = hstack(
        "CalcOps",
        [hstack(f"Op/{op}", [txt(op, size=18, weight=600, color=v("accent/onPrimary") if op == "=" else v("accent/primary"))], main_align="center", fill=v("accent/primary") if op == "=" else v("accent/container"), radius=12, width=64, height=40) for op in ops],
        main_align="spaceBetween",
        width=350,
    )
    pad_rows = [op_row]
    for r in [["1", "2", "3"], ["4", "5", "6"], ["7", "8", "9"], ["000", "0", "⌫"]]:
        pad_rows.append(hstack(f"PadRow/{r[0]}", [hstack(f"Key/{k}", [txt(k, size=20, weight=600, tnum=True)], main_align="center", fill=v("bg/surface"), stroke=v("border/hairline"), radius=12, width=112, height=48) for k in r], main_align="spaceBetween", width=350))

    return phone_shell(
        "07 Smart Entry Numpad",
        x,
        y,
        [
            screen_header("Input manual", "Numpad setinggi keyboard", show_back=True),
            hstack("TypeSegmented", [badge_pill("Keluar", v("semantic/expense"), "#FFFFFF"), badge_pill("Masuk", v("bg/subtle"), v("text/secondary")), badge_pill("Transfer", v("bg/subtle"), v("text/secondary"))], gap=8, width=350),
            vstack(
                "AmountBox",
                [
                    txt("Nominal pengeluaran", size=12, color=v("text/muted")),
                    money_row("Rp", "28.000", 32, v("semantic/expense"), prefix_color=v("semantic/expense")),
                    hstack("MetaChips", [badge_pill("Makanan & Minuman", v("cat/foodBg"), v("cat/food")), badge_pill("GoPay", v("bg/subtle"), v("text/primary"))], gap=8),
                ],
                gap=8,
                pad=16,
                fill=v("bg/surface"),
                stroke=v("border/hairline"),
                radius=16,
                width=350,
            ),
            vstack("Keypad", pad_rows, gap=8, width=350),
            btn("Simpan Transaksi", "primary", fill_h=True, height=48, ic="check"),
        ],
    )


def build_voice_and_ocr(x: int, y: int) -> dict[str, Any]:
    wave_bars = [rect(f"W{i}", 6, h, v("accent/primary"), radius=3) for i, h in enumerate([14, 26, 38, 20, 44, 30, 18, 34, 22, 14])]
    return phone_shell(
        "08 Voice & Scan Struk",
        x,
        y,
        [
            screen_header("Suara & Pindai Struk", "Ekstraksi lokal", show_back=True),
            vstack(
                "VoiceCard",
                [
                    hstack("VTop", [txt("Input suara", size=15, weight=600), badge_pill("Mendengarkan", v("accent/container"), v("accent/onContainer"))], main_align="spaceBetween", fill_h=True),
                    hstack("Wave", wave_bars, gap=8, main_align="center", width=318, height=52),
                    txt("“Kopi susu dua puluh delapan ribu gopay”", size=14, weight=500, width=318),
                ],
                gap=12,
                pad=16,
                fill=v("bg/surface"),
                stroke=v("border/hairline"),
                radius=16,
                width=350,
            ),
            vstack(
                "OcrCard",
                [
                    hstack("OTop", [txt("Pindai struk belanja (OCR)", size=15, weight=600), icon("scan", size=18, color=v("accent/primary"))], main_align="spaceBetween", fill_h=True),
                    vstack(
                        "ReceiptPreview",
                        [
                            txt("Alfamart Kemang Selatan", size=13, weight=600),
                            hstack("R1", [txt("Air Mineral 600ml", size=12, color=v("text/secondary")), txt("-Rp 4.500", size=12, color=v("semantic/expense"), tnum=True)], main_align="spaceBetween", fill_h=True),
                            hstack("R2", [txt("Roti Gandum", size=12, color=v("text/secondary")), txt("-Rp 18.000", size=12, color=v("semantic/expense"), tnum=True)], main_align="spaceBetween", fill_h=True),
                            rect("RDiv", 286, 1, v("border/hairline")),
                            hstack("RTot", [txt("Total terbaca", size=13, weight=600), txt("-Rp 22.500", size=14, weight=600, color=v("semantic/expense"), tnum=True)], main_align="spaceBetween", fill_h=True),
                        ],
                        gap=8,
                        pad=14,
                        fill=v("bg/elevated"),
                        stroke=v("border/strong"),
                        radius=12,
                        width=318,
                    ),
                    btn("Gunakan Hasil Struk", "primary", fill_h=True, height=44, ic="check"),
                ],
                gap=12,
                pad=16,
                fill=v("bg/surface"),
                stroke=v("border/hairline"),
                radius=16,
                width=350,
            ),
        ],
    )


def build_wallets(x: int, y: int, *, dark: bool = False) -> dict[str, Any]:
    suffix = " (Dark)" if dark else ""
    ewallets = [("GP", "GoPay", "#007688", "Rp 2.450.000"), ("OV", "OVO", "#5D3FD3", "Rp 1.800.000"), ("DN", "DANA", "#0D74C4", "Rp 5.950.000"), ("SP", "ShopeePay", "#C2410C", "Rp 2.000.000")]
    sub_rows = []
    for idx, (code, name, color_hex, bal) in enumerate(ewallets):
        sub_rows.append(hstack(f"SubWallet/{name}", [hstack("WLeft", [monogram_badge(code, color_hex, 36), vstack("WName", [txt(name, size=14, weight=600), txt("Sub-dompet digital", size=12, color=v("text/muted"))], gap=2)], gap=12, hug_h=True), txt(bal, size=14, weight=600, tnum=True)], main_align="spaceBetween", width=318, height=52))
        if idx < len(ewallets) - 1:
            sub_rows.append(rect(f"WDiv{idx}", 318, 1, v("border/hairline")))

    return phone_shell(
        f"09 Wallets{suffix}",
        x,
        y,
        [
            screen_header("Dompet saya", "Hierarki ganda", show_back=True),
            vstack("PhysicalRoot", [hstack("PhysTop", [hstack("PLeft", [monogram_badge("KF", "#1A2B49", 36), txt("Kas Fisik", size=15, weight=600)], gap=12, hug_h=True), txt("Rp 2.650.000", size=16, weight=600, tnum=True)], main_align="spaceBetween", fill_h=True), txt("Uang tunai di tangan · Root wallet fisik", size=12, color=v("text/muted"))], gap=8, pad=16, fill=v("bg/surface"), stroke=v("border/hairline"), radius=16, width=350),
            vstack("DigitalRoot", [hstack("DigHead", [txt("Dompet digital (4)", size=15, weight=600), txt("Rp 12.200.000", size=15, weight=600, color=v("accent/primary"), tnum=True)], main_align="spaceBetween", fill_h=True), *sub_rows], gap=6, pad=16, fill=v("bg/surface"), stroke=v("border/hairline"), radius=16, width=350),
            hstack("WalletActions", [btn("Transfer", "secondary", width=169, height=44, ic="debt"), btn("Tambah Dompet", "primary", width=169, height=44, ic="plus")], main_align="spaceBetween", width=350),
        ],
    )


def build_wallet_detail(x: int, y: int) -> dict[str, Any]:
    return phone_shell(
        "10 Wallet Detail",
        x,
        y,
        [
            screen_header("GoPay", "Sub-dompet digital", show_back=True),
            vstack(
                "WalletHero",
                [
                    hstack("WH", [monogram_badge("GP", "#007688", 40), txt("Saldo GoPay", size=14, color=v("text/secondary"))], gap=12, hug_h=True),
                    money_row("Rp", "2.450.000", 30),
                    hstack("WBtns", [btn("Sesuaikan Saldo", "secondary", width=153, height=44), btn("Transfer", "primary", width=153, height=44, ic="debt")], main_align="spaceBetween", width=318),
                ],
                gap=12,
                pad=16,
                fill=v("bg/surface"),
                stroke=v("border/hairline"),
                radius=16,
                width=350,
            ),
            vstack(
                "WalletTx",
                [
                    txt("Mutasi GoPay", size=15, weight=600),
                    tx_row("Kopi Kenangan", "Hari ini · 09:15", "-Rp 28.000", kind="expense", ic_key="coffee", cat_token="food", width=318),
                    rect("WD1", 318, 1, v("border/hairline")),
                    tx_row("Isi Saldo dari Kas Fisik", "Hari ini · 08:00", "+Rp 200.000", kind="income", ic_key="debt", width=318),
                    rect("WD2", 318, 1, v("border/hairline")),
                    tx_row("GoRide Stasiun", "Kemarin · 18:10", "-Rp 24.000", kind="expense", ic_key="car", cat_token="trans", width=318),
                ],
                gap=4,
                pad=16,
                fill=v("bg/surface"),
                stroke=v("border/hairline"),
                radius=16,
                width=350,
            ),
        ],
    )


def build_mutation_inbox(x: int, y: int) -> dict[str, Any]:
    def mut_card(src: str, title: str, amt: str, time_lbl: str, kind: str) -> dict[str, Any]:
        clr = v("semantic/income") if kind == "income" else v("semantic/expense")
        return vstack(
            f"Mut/{src}",
            [
                hstack("MTop", [badge_pill(src, v("bg/subtle"), v("text/secondary")), txt(time_lbl, size=12, color=v("text/muted"))], main_align="spaceBetween", fill_h=True),
                hstack("MMid", [txt(title, size=14, weight=600), txt(amt, size=15, weight=600, color=clr, tnum=True)], main_align="spaceBetween", fill_h=True),
                hstack("MActions", [btn("Catat", "primary", width=116, height=40, ic="check"), btn("Edit", "secondary", width=96, height=40), btn("Abaikan", "ghost", width=92, height=40)], main_align="spaceBetween", width=318),
            ],
            gap=10,
            pad=16,
            fill=v("bg/surface"),
            stroke=v("border/hairline"),
            radius=16,
            width=350,
        )

    return phone_shell(
        "11 Mutation Inbox",
        x,
        y,
        [
            screen_header("Inbox mutasi", "3 notifikasi tertunda", show_back=True),
            mut_card("BCA Mobile", "Transfer QRIS Kopi Tuku", "-Rp 32.000", "09:12", "expense"),
            mut_card("GoPay", "Cashback Promo Pagi", "+Rp 10.000", "08:40", "income"),
            mut_card("OVO", "Pembayaran Parkir Mall", "-Rp 15.000", "Kemarin", "expense"),
            btn("Abaikan Semua", "secondary", fill_h=True, height=44),
        ],
    )


def build_goals(x: int, y: int) -> dict[str, Any]:
    def goal_card(title: str, cur: str, target: str, pct: int, due: str) -> dict[str, Any]:
        fill_w = max(20, int(318 * pct / 100))
        return vstack(
            f"Goal/{title}",
            [
                hstack("GTop", [txt(title, size=15, weight=600), badge_pill(f"{pct}%", v("accent/container"), v("accent/onContainer"))], main_align="spaceBetween", fill_h=True),
                hstack("GTrack", [rect("GFill", fill_w, 8, v("accent/primary"), radius=4)], fill=v("bg/subtle"), radius=4, width=318, height=8, clip=True),
                hstack("GMeta", [txt(f"{cur} / {target}", size=13, weight=500, tnum=True), txt(due, size=12, color=v("text/muted"))], main_align="spaceBetween", fill_h=True),
                btn("Tambah Dana", "secondary", fill_h=True, height=40, ic="plus"),
            ],
            gap=10,
            pad=16,
            fill=v("bg/surface"),
            stroke=v("border/hairline"),
            radius=16,
            width=350,
        )

    return phone_shell("12 Goals & Tabungan", x, y, [screen_header("Target tabungan", "2 target aktif", show_back=True), goal_card("Dana Darurat 6 Bulan", "Rp 18.000.000", "Rp 25.000.000", 72, "Target Mar 2027"), goal_card("Laptop Kerja", "Rp 6.750.000", "Rp 15.000.000", 45, "Target Agu 2027"), btn("Buat Target Baru", "primary", fill_h=True, height=48, ic="plus")])


def build_debts(x: int, y: int) -> dict[str, Any]:
    return phone_shell(
        "13 Debts & Receivables",
        x,
        y,
        [
            screen_header("Utang & piutang", "Catatan cicilan", show_back=True),
            hstack("DebtTabs", [badge_pill("Utang Saya", v("accent/primary"), v("accent/onPrimary")), badge_pill("Piutang", v("bg/surface"), v("text/secondary"))], gap=8, width=350),
            vstack(
                "DebtCard1",
                [
                    hstack("DTop", [hstack("DPerson", [monogram_badge("RA", "#1A2B49", 36), vstack("DN", [txt("Raka Pratama", size=14, weight=600), txt("Talangan Tiket Kereta", size=12, color=v("text/muted"))], gap=2)], gap=12, hug_h=True), badge_pill("Jatuh tempo besok", v("semantic/warningBg"), v("semantic/warning"))], main_align="spaceBetween", fill_h=True),
                    hstack("DAmt", [txt("Sisa tagihan", size=12, color=v("text/secondary")), txt("-Rp 350.000", size=16, weight=600, color=v("semantic/expense"), tnum=True)], main_align="spaceBetween", fill_h=True),
                    btn("Catat Cicilan", "primary", fill_h=True, height=42, ic="check"),
                ],
                gap=12,
                pad=16,
                fill=v("bg/surface"),
                stroke=v("border/hairline"),
                radius=16,
                width=350,
            ),
        ],
    )


def build_subscriptions(x: int, y: int) -> dict[str, Any]:
    def sub_row(name: str, due: str, amt: str) -> dict[str, Any]:
        return vstack(
            f"Sub/{name}",
            [
                hstack("STop", [vstack("SMeta", [txt(name, size=14, weight=600), txt(due, size=12, color=v("text/muted"))], gap=2), txt(amt, size=14, weight=600, color=v("semantic/expense"), tnum=True)], main_align="spaceBetween", fill_h=True),
                btn("Catat Dibayar", "secondary", fill_h=True, height=40, ic="check"),
            ],
            gap=10,
            pad=16,
            fill=v("bg/surface"),
            stroke=v("border/hairline"),
            radius=16,
            width=350,
        )

    return phone_shell("14 Subscriptions", x, y, [screen_header("Tagihan berulang", "Estimasi Rp 428.000/bln", show_back=True), sub_row("Internet Rumah Biznet", "Jatuh tempo 10 Des · DANA", "-Rp 325.000"), sub_row("Spotify Duo", "Jatuh tempo 14 Des · GoPay", "-Rp 64.900"), sub_row("iCloud+ 50GB", "Jatuh tempo 22 Des · OVO", "-Rp 38.100")])


def build_categories(x: int, y: int) -> dict[str, Any]:
    return phone_shell(
        "15 Categories & Budget",
        x,
        y,
        [
            screen_header("Kategori & batas", "Peringatan 80% dan 100%", show_back=True),
            budget_strip_open(84, "warning"),
            budget_strip_open(108, "over"),
            vstack(
                "CatList",
                [
                    tx_row("Makanan & Warung", "Batas Rp 1.500.000 · 84%", "-Rp 1.260.000", kind="expense", ic_key="coffee", cat_token="food", width=318),
                    rect("CDiv1", 318, 1, v("border/hairline")),
                    tx_row("Ojol & Transportasi", "Batas Rp 600.000 · 52%", "-Rp 312.000", kind="expense", ic_key="car", cat_token="trans", width=318),
                    rect("CDiv2", 318, 1, v("border/hairline")),
                    tx_row("Pulsa & Tagihan", "Batas Rp 500.000 · 108%", "-Rp 540.000", kind="expense", ic_key="bolt", cat_token="util", width=318),
                ],
                gap=4,
                pad=16,
                fill=v("bg/surface"),
                stroke=v("border/hairline"),
                radius=16,
                width=350,
            ),
        ],
    )


def build_smart_rules(x: int, y: int) -> dict[str, Any]:
    def rule_card(kw: str, cat: str, wal: str) -> dict[str, Any]:
        return vstack(f"Rule/{kw}", [txt(f"Kata kunci: {kw}", size=14, weight=600), hstack("RTargets", [badge_pill(cat, v("accent/container"), v("accent/onContainer")), badge_pill(wal, v("bg/subtle"), v("text/secondary"))], gap=8)], gap=8, pad=16, fill=v("bg/surface"), stroke=v("border/hairline"), radius=16, width=350)

    return phone_shell("16 Smart Rules", x, y, [screen_header("Aturan otomatis", "Pemetaan kata kunci", show_back=True), rule_card("kopi, kenangan, tuku", "Makanan & Minuman", "GoPay"), rule_card("goride, grab, transjakarta", "Transportasi", "GoPay"), rule_card("token, pln, biznet", "Utilitas", "OVO"), btn("Tambah Aturan Baru", "primary", fill_h=True, height=48, ic="plus")])


def build_pin_lock(x: int, y: int) -> dict[str, Any]:
    dots = hstack("PinDots", [rect(f"Dot{i}", 12, 12, "#F07256" if i < 3 else "#252C3A", radius=6) for i in range(6)], gap=14, main_align="center", width=350)
    pad_rows = []
    for r in [["1", "2", "3"], ["4", "5", "6"], ["7", "8", "9"], ["Bio", "0", "⌫"]]:
        keys = []
        for k in r:
            content = icon("fingerprint", size=24, color="#7AB8FF") if k == "Bio" else txt(k, size=22, weight=600, color="#EEF2F6", tnum=True)
            keys.append(hstack(f"PinKey/{k}", [content], main_align="center", fill="#171E2AA8", stroke="#EEF2F62E", radius=36, width=72, height=72, effects=glass_effects(dark=True)))
        pad_rows.append(hstack(f"PRow/{r[0]}", keys, gap=24, main_align="center", width=350))

    return phone_shell(
        "17 PIN Lock (Glass Keypad)",
        x,
        y,
        [
            vstack("LockTop", [hstack("LockIcon", [icon("lock", size=22, color="#7AB8FF")], main_align="center", fill="#1B283D", radius=16, width=52, height=52), txt("Masukkan PIN Sakuin", size=20, weight=600, font=FONT_DISPLAY, color="#EEF2F6"), txt("Terkunci otomatis setelah 5 detik", size=13, color="#8F99AB")], gap=10, cross_align="center", width=350),
            dots,
            vstack("PinGrid", pad_rows, gap=16, width=350),
        ],
        bg_fill="#0E1117",
    )


def build_settings(x: int, y: int, *, dark: bool = False) -> dict[str, Any]:
    suffix = " (Dark)" if dark else ""

    def set_row(label: str, right_node: dict[str, Any]) -> dict[str, Any]:
        return hstack(f"Set/{label}", [txt(label, size=14, weight=500), right_node], main_align="spaceBetween", width=350, height=48)

    profile_row = hstack(
        "ProfileOpen",
        [
            hstack("PLeft", [hstack("Av", [txt("N", size=16, weight=600, color=v("seal/onPrimary"))], main_align="center", fill=v("seal/primary"), radius=14, width=44, height=44), vstack("PMeta", [txt("Naufal", size=16, weight=600), txt("Batas bulanan Rp 4,85jt", size=12, color=v("text/muted"), tnum=True)], gap=2)], gap=12, hug_h=True),
            badge_pill("Ubah", v("bg/subtle"), v("text/primary")),
        ],
        main_align="spaceBetween",
        width=350,
    )

    t_seg = hstack(
        "ThemeSeg",
        [
            badge_pill("Sistem", v("bg/subtle"), v("text/secondary")),
            badge_pill("Terang", v("bg/subtle") if dark else v("seal/primary"), v("text/secondary") if dark else v("seal/onPrimary")),
            badge_pill("Gelap", v("seal/primary") if dark else v("bg/subtle"), v("seal/onPrimary") if dark else v("text/secondary")),
        ],
        gap=4,
        hug_h=True,
    )

    rows_open = vstack(
        "SettingsOpen",
        [
            txt("Tampilan dan bahasa", size=13, weight=600, color=v("text/secondary")),
            set_row("Tema", t_seg),
            rect("SD1", 350, 1, v("border/hairline")),
            set_row("Bahasa", badge_pill("Indonesia", v("bg/subtle"), v("text/primary"))),
            rect("SD2", 350, 1, v("border/hairline")),
            set_row("Sembunyikan saldo", toggle_switch(False, "SwPrivacy")),
            txt("Keamanan dan otomatisasi", size=13, weight=600, color=v("text/secondary")),
            set_row("Kunci PIN 6-digit", toggle_switch(True, "SwPinSet")),
            rect("SD3", 350, 1, v("border/hairline")),
            set_row("Deteksi mutasi notifikasi", toggle_switch(True, "SwMutSet")),
            rect("SD4", 350, 1, v("border/hairline")),
            set_row("Peringatan anggaran 80% & 100%", toggle_switch(True, "SwBudgetAlert")),
            txt("Mesin AI dan cadangan", size=13, weight=600, color=v("text/secondary")),
            set_row("Mode AI · BYOK Gemini", badge_pill("Atur / Pilih", v("accent/container"), v("accent/onContainer"))),
            rect("SD5", 350, 1, v("border/hairline")),
            set_row("Ekspor data JSON / CSV", txt("Cadangkan", size=13, weight=600, color=v("accent/primary"))),
        ],
        gap=4,
        width=350,
    )
    return phone_shell(f"18 Settings{suffix}", x, y, [screen_header("Pengaturan", "Penyimpanan lokal · v1.0.7", show_back=True), profile_row, rows_open])


def build_ai_byok_settings(x: int, y: int, *, dark: bool = False) -> dict[str, Any]:
    suffix = " (Dark)" if dark else ""
    mode_seg = hstack(
        "AiModeSeg",
        [
            badge_pill("BYOK (API Key)", v("seal/primary"), v("seal/onPrimary")),
            badge_pill("AI Lokal (Offline)", v("bg/subtle"), v("text/secondary")),
        ],
        gap=8,
        width=350,
    )
    providers = hstack(
        "ProviderChips",
        [
            badge_pill("Gemini", v("accent/primary"), v("accent/onPrimary")),
            badge_pill("OpenAI", v("bg/subtle"), v("text/secondary")),
            badge_pill("Claude", v("bg/subtle"), v("text/secondary")),
            badge_pill("OpenRouter", v("bg/subtle"), v("text/secondary")),
        ],
        gap=8,
        width=350,
    )

    def model_row(mid: str, desc: str, selected: bool) -> dict[str, Any]:
        dot = rect("SelDot", 16, 16, v("accent/primary") if selected else v("bg/subtle"), radius=8, stroke=None if selected else v("border/strong"))
        return hstack(
            f"Mod/{mid}",
            [
                hstack("ML", [dot, vstack("MT", [txt(mid, size=14, weight=600), txt(desc, size=12, color=v("text/muted"))], gap=2)], gap=12),
                badge_pill("Aktif", v("accent/container"), v("accent/onContainer")) if selected else txt("Pilih", size=12, weight=600, color=v("accent/primary")),
            ],
            main_align="spaceBetween",
            width=318,
            height=48,
        )

    models_card = vstack(
        "ModelsListCard",
        [
            hstack("MHead", [txt("Pilih model Gemini", size=14, weight=600), txt("Muat dari API", size=12, weight=600, color=v("accent/primary"))], main_align="spaceBetween", fill_h=True),
            model_row("gemini-3.8-flash", "Rekomendasi · Seimbang dan cepat", True),
            rect("MD1", 318, 1, v("border/hairline")),
            model_row("gemini-3.5-flash-lite", "Tercepat dan paling hemat kuota", False),
            rect("MD2", 318, 1, v("border/hairline")),
            model_row("gemini-4-argon", "Analisis anggaran mendalam", False),
        ],
        gap=4,
        pad=16,
        fill=v("bg/surface"),
        stroke=v("border/hairline"),
        radius=16,
        width=350,
    )

    key_card = vstack(
        "ApiKeyCard",
        [
            txt("API Key (Terenkripsi di Android Keystore)", size=12, weight=500, color=v("text/secondary")),
            hstack("KeyField", [icon("key", size=16, color=v("accent/primary")), txt("AIza••••••••••••••••••••8xQ", size=14, weight=500)], gap=10, pad=[0, 12, 0, 12], fill=v("bg/elevated"), stroke=v("border/strong"), radius=12, width=318, height=44),
            hstack("KeyBtns", [btn("Uji Koneksi", "secondary", width=130, height=42), btn("Simpan & Aktifkan", "primary", width=176, height=42, ic="check")], main_align="spaceBetween", width=318),
        ],
        gap=10,
        pad=16,
        fill=v("bg/surface"),
        stroke=v("border/hairline"),
        radius=16,
        width=350,
    )

    local_alt = vstack(
        "LocalAlt",
        [
            txt("Atau gunakan AI lokal (100% offline)", size=13, weight=600, color=v("text/secondary")),
            hstack("LocalChips", [badge_pill("Gemma 4 E2B (~2,4 GB)", v("bg/subtle"), v("text/primary")), badge_pill("Gemma 4 E4B (~3,6 GB)", v("bg/subtle"), v("text/secondary"))], gap=8),
        ],
        gap=8,
        width=350,
    )

    return phone_shell(f"18B AI & BYOK Config{suffix}", x, y, [screen_header("Mesin AI & Model", "Pakai BYOK tanpa unduh model lokal", show_back=True), mode_seg, providers, models_card, key_card, local_alt])


def build_states_audit(x: int, y: int) -> dict[str, Any]:
    empty_card = vstack("State/Empty", [badge_pill("Empty state", v("bg/subtle"), v("text/secondary")), txt("Belum ada transaksi bulan ini", size=15, weight=600), txt("Catat pengeluaran pertama lewat bilah pintar atau numpad.", size=13, color=v("text/secondary"), width=318), btn("Catat Transaksi Pertama", "primary", fill_h=True, height=42, ic="plus")], gap=10, pad=16, fill=v("bg/surface"), stroke=v("border/hairline"), radius=16, width=350)
    loading_card = vstack("State/Loading", [badge_pill("Loading shimmer", v("bg/subtle"), v("text/secondary")), rect("Sk1", 160, 14, v("bg/subtle"), radius=6), rect("Sk2", 318, 44, v("bg/subtle"), radius=12), rect("Sk3", 240, 14, v("bg/subtle"), radius=6)], gap=10, pad=16, fill=v("bg/surface"), stroke=v("border/hairline"), radius=16, width=350)
    error_card = vstack("State/Error", [badge_pill("Error state", v("semantic/expenseBg"), v("semantic/expense")), txt("Gagal memuat data dompet", size=15, weight=600), txt("Basis data lokal sedang sibuk. Muat ulang tampilan untuk mencoba lagi.", size=13, color=v("text/secondary"), width=318), btn("Coba Lagi", "danger", fill_h=True, height=42)], gap=10, pad=16, fill=v("bg/surface"), stroke=v("border/hairline"), radius=16, width=350)
    return phone_shell("19 UI States Audit", x, y, [screen_header("Audit state UI", "Empty, loading, dan error"), empty_card, loading_card, error_card])


# ---------------------------------------------------------------------------
# Design System Page Boards (Page 00)
# ---------------------------------------------------------------------------
def build_design_system_boards() -> list[dict[str, Any]]:
    swatches = [
        hstack(
            f"Tok/{name}",
            [
                txt(name, size=13, weight=500, font=FONT_MONO, width=180),
                hstack("SwL", [rect("SL", 24, 24, light_hex, radius=8, stroke="#14182026"), txt(light_hex, size=12, font=FONT_MONO)], gap=8, width=140),
                hstack("SwD", [rect("SD", 24, 24, dark_hex, radius=8, stroke="#EEF2F626"), txt(dark_hex, size=12, font=FONT_MONO)], gap=8, width=140),
            ],
            gap=16,
            pad=[8, 12, 8, 12],
            fill="#FFFFFF",
            stroke="#14182014",
            radius=12,
            width=520,
        )
        for name, light_hex, dark_hex in THEME_VARS[:18]
    ]

    board_tokens = vstack(
        "01 Color Tokens & Typography",
        [
            txt("Sakuin Design System — V2-B Indigo Ink & Vermilion Seal", size=24, weight=600, font=FONT_DISPLAY),
            txt("Variable Collection: Theme (Light / Dark) · Expense Merah · Poppins + Inter · WCAG AA Verified", size=14, color="#4D5564"),
            hstack(
                "Cols",
                [
                    vstack("ColorMatrix", swatches, gap=8, width=520),
                    vstack(
                        "TypeSpecimen",
                        [
                            txt("Tipografi & Format Rupiah (tnum)", size=18, weight=600, font=FONT_DISPLAY),
                            txt("Rp 14.850.000", size=32, weight=600, font=FONT_DISPLAY, tnum=True),
                            txt("-Rp 28.000 (Expense selalu merah)", size=20, weight=600, color="#B93228", tnum=True),
                            txt("+Rp 4.500.000 (Income hijau)", size=20, weight=600, color="#157A4B", tnum=True),
                            txt("Transaksi terbaru — Section title (16px / 600)", size=16, weight=600),
                            txt("Kopi Kenangan · GoPay — Body row (14px / 500)", size=14, weight=500),
                        ],
                        gap=14,
                        pad=24,
                        fill="#FFFFFF",
                        stroke="#14182014",
                        radius=16,
                        width=520,
                    ),
                ],
                gap=32,
                cross_align="min",
            ),
        ],
        gap=20,
        pad=32,
        fill="#F7F6F2",
        radius=24,
        x=0,
        y=0,
    )

    glass_lab_light = {
        "type": "frame",
        "name": "GlassLabLight",
        "width": 520,
        "height": 320,
        "props": {"fill": "#F7F6F2", "cornerRadius": 20, "stroke": "#14182014", "strokeWeight": 1, "clip": True},
        "children": [
            vstack(
                "BackdropContentL",
                [
                    tx_row("Kopi Kenangan", "GoPay · 09:15", "-Rp 28.000", kind="expense", ic_key="coffee", cat_token="food", width=460),
                    tx_row("Gaji Proyek UI", "DANA · Kemarin", "+Rp 4.500.000", kind="income", ic_key="wallet", width=460),
                    tx_row("Token Listrik", "OVO · Utilitas", "-Rp 202.500", kind="expense", ic_key="bolt", cat_token="util", width=460),
                ],
                gap=4,
                pad=24,
                x=0,
                y=40,
            ),
            floating_glass_capture_bar("Light Glass · r 0.65 · frost 10", dark=False, y=140),
            floating_glass_nav_dock("home", dark=False, y=220),
        ],
    }
    glass_lab_dark = {
        "type": "frame",
        "name": "GlassLabDark",
        "width": 520,
        "height": 320,
        "props": {"fill": "#0E1117", "cornerRadius": 20, "stroke": "#EEF2F614", "strokeWeight": 1, "clip": True},
        "children": [
            vstack(
                "BackdropContentD",
                [
                    hstack("DR1", [txt("Kopi Kenangan", size=14, weight=500, color="#EEF2F6"), txt("-Rp 28.000", size=14, weight=600, color="#EE6E67", tnum=True)], main_align="spaceBetween", width=460, height=48),
                    hstack("DR2", [txt("Gaji Proyek UI", size=14, weight=500, color="#EEF2F6"), txt("+Rp 4.500.000", size=14, weight=600, color="#56C291", tnum=True)], main_align="spaceBetween", width=460, height=48),
                    hstack("DR3", [txt("Token Listrik", size=14, weight=500, color="#EEF2F6"), txt("-Rp 202.500", size=14, weight=600, color="#EE6E67", tnum=True)], main_align="spaceBetween", width=460, height=48),
                ],
                gap=4,
                pad=24,
                x=0,
                y=50,
            ),
            hstack("DarkGlassSample", [icon("pen", size=16, color="#7AB8FF"), txt("Obsidian Glass · r 0.72 · frost 12", size=14, color="#A8B2C2")], gap=10, pad=[0, 16, 0, 16], fill="#171E2AA8", stroke="#EEF2F62E", radius=28, width=460, height=54, x=30, y=140, effects=glass_effects(dark=True), clip=True),
        ],
    }

    board_glass = vstack(
        "02 Liquid Glass Material Lab (Selective R-10)",
        [
            txt("Liquid Glass Material Lab — Membiaskan Warna Kategori & Ledger", size=22, weight=600, font=FONT_DISPLAY),
            txt("Dose Cap R-10: maksimal 1-2 kapsul kaca mengambang per layar; 4 tab bawah Home, Transaksi, Analitik, Chat.", size=14, color="#4D5564"),
            hstack("LabPair", [glass_lab_light, glass_lab_dark], gap=32),
        ],
        gap=20,
        pad=32,
        fill="#FFFFFF",
        stroke="#14182014",
        radius=24,
        x=1180,
        y=0,
    )
    return [board_tokens, board_glass]


# ---------------------------------------------------------------------------
# Runner (2-Phase Compile + Prototype + Dark Mode + Audit)
# ---------------------------------------------------------------------------
def run_cli(commands: list[dict[str, Any]], in_file: Path | None = None, out_file: Path | None = None, in_place: bool = False) -> list[dict[str, Any]]:
    with tempfile.NamedTemporaryFile("w", suffix=".json", delete=False, encoding="utf-8") as tf:
        json.dump(commands, tf, ensure_ascii=False)
        script_path = Path(tf.name)
    try:
        args = [FIGCRAFT_CLI, "run", str(script_path)]
        if in_file is not None:
            args.extend(["--in", str(in_file)])
        if out_file is not None:
            args.extend(["--out", str(out_file)])
        if in_place:
            args.append("--in-place")
        proc = subprocess.run(args, capture_output=True, text=True, encoding="utf-8")
        if proc.returncode != 0:
            print("FIGCRAFT ERROR:\n", proc.stdout, proc.stderr, file=sys.stderr)
            raise RuntimeError(f"figcraft-cli exited with {proc.returncode}")
        return [json.loads(line.strip()) for line in proc.stdout.splitlines() if line.strip().startswith("{")]
    finally:
        script_path.unlink(missing_ok=True)


def main() -> None:
    OUT_PATH.parent.mkdir(parents=True, exist_ok=True)
    if OUT_PATH.exists():
        OUT_PATH.unlink()

    cmds: list[dict[str, Any]] = []
    tags: dict[int, str] = {}

    def add(cmd: str, params: dict[str, Any], tag: str | None = None) -> None:
        idx = len(cmds)
        cmds.append({"command": cmd, "params": params})
        if tag:
            tags[idx] = tag

    # Variables
    add("variable.createCollection", {"name": "Theme", "modes": ["Light", "Dark"]}, "col:Theme")
    for vname, lhex, dhex in THEME_VARS:
        add("variable.create", {"collection": "Theme", "name": vname, "type": "color", "values": {"Light": lhex, "Dark": dhex}})

    # Page 0: Design System
    add("page.rename", {"name": "00 Design System — V2-B Indigo & Vermilion"}, "page:00")
    add("page.setBackground", {"color": "#E6E4DC"})
    for board in build_design_system_boards():
        add("node.create", board)

    # Page 1: Core Flows — Light (Opening Page)
    gap_x = 460
    add("page.add", {"name": "01 Core Flows — Light"}, "page:01")
    add("page.setBackground", {"color": "#E4E1D8"})
    add("page.setOpening", {})
    add("node.create", build_onboarding_step1(0, 0), "frame:ob1")
    add("node.create", build_onboarding_step2(gap_x * 1, 0), "frame:ob2")
    add("node.create", build_onboarding_custom_wallet(gap_x * 2, 0), "frame:ob2_custom")
    add("node.create", build_onboarding_step3(gap_x * 3, 0), "frame:ob3")
    add("node.create", build_home(gap_x * 4, 0, dark=False), "frame:home")
    add("node.create", build_transactions(gap_x * 5, 0, dark=False), "frame:tx")
    add("node.create", build_analytics(gap_x * 6, 0, dark=False), "frame:analytics")
    add("node.create", build_analytics_slice_detail(gap_x * 7, 0, dark=False), "frame:analytics_detail")
    add("node.create", build_chat(gap_x * 8, 0, dark=False), "frame:chat")
    add("node.create", build_smart_entry_ai(gap_x * 9, 0, dark=False), "frame:entry_ai")
    add("node.create", build_smart_entry_numpad(gap_x * 10, 0), "frame:entry_numpad")
    add("node.create", build_voice_and_ocr(gap_x * 11, 0), "frame:voice_ocr")

    # Page 2: Core Flows — Dark
    add("page.add", {"name": "02 Core Flows — Dark"}, "page:02")
    add("page.setBackground", {"color": "#07090D"})
    add("node.create", build_home(0, 0, dark=True), "frame:home_dark")
    add("node.create", build_transactions(gap_x * 1, 0, dark=True), "frame:tx_dark")
    add("node.create", build_analytics(gap_x * 2, 0, dark=True), "frame:analytics_dark")
    add("node.create", build_analytics_slice_detail(gap_x * 3, 0, dark=True), "frame:analytics_detail_dark")
    add("node.create", build_chat(gap_x * 4, 0, dark=True), "frame:chat_dark")
    add("node.create", build_smart_entry_ai(gap_x * 5, 0, dark=True), "frame:entry_ai_dark")
    add("node.create", build_wallets(gap_x * 6, 0, dark=True), "frame:wallets_dark")
    add("node.create", build_settings(gap_x * 7, 0, dark=True), "frame:settings_dark")
    add("node.create", build_ai_byok_settings(gap_x * 8, 0, dark=True), "frame:byok_dark")

    # Page 3: Wallets, Inbox & Finance Modules
    add("page.add", {"name": "03 Wallets, Inbox & Finance Modules"}, "page:03")
    add("page.setBackground", {"color": "#E4E1D8"})
    add("node.create", build_wallets(0, 0, dark=False), "frame:wallets")
    add("node.create", build_wallet_detail(gap_x * 1, 0), "frame:wallet_detail")
    add("node.create", build_mutation_inbox(gap_x * 2, 0), "frame:inbox")
    add("node.create", build_goals(gap_x * 3, 0), "frame:goals")
    add("node.create", build_debts(gap_x * 4, 0), "frame:debts")
    add("node.create", build_subscriptions(gap_x * 5, 0), "frame:subs")

    # Page 4: System, Settings, BYOK & States
    add("page.add", {"name": "04 System, Settings, BYOK & States"}, "page:04")
    add("page.setBackground", {"color": "#E4E1D8"})
    add("node.create", build_categories(0, 0), "frame:categories")
    add("node.create", build_smart_rules(gap_x * 1, 0), "frame:rules")
    add("node.create", build_pin_lock(gap_x * 2, 0), "frame:pin")
    add("node.create", build_settings(gap_x * 3, 0, dark=False), "frame:settings")
    add("node.create", build_ai_byok_settings(gap_x * 4, 0, dark=False), "frame:byok")
    add("node.create", build_states_audit(gap_x * 5, 0), "frame:states")

    print("Running Phase 1: Building unified V2-B document...")
    res1 = run_cli(cmds, out_file=OUT_PATH)
    id_map = {tags[r["step"]]: r["result"]["id"] for r in res1 if r.get("step") in tags and isinstance(r.get("result"), dict) and "id" in r["result"]}

    cmds2: list[dict[str, Any]] = [
        {"command": "page.select", "params": {"id": id_map["page:02"]}},
        {
            "command": "variable.setMode",
            "params": {
                "ids": [
                    id_map["frame:home_dark"],
                    id_map["frame:tx_dark"],
                    id_map["frame:analytics_dark"],
                    id_map["frame:analytics_detail_dark"],
                    id_map["frame:chat_dark"],
                    id_map["frame:entry_ai_dark"],
                    id_map["frame:wallets_dark"],
                    id_map["frame:settings_dark"],
                    id_map["frame:byok_dark"],
                ],
                "collection": "Theme",
                "mode": "Dark",
            },
        },
        {"command": "page.select", "params": {"id": id_map["page:04"]}},
        {"command": "variable.setMode", "params": {"ids": [id_map["frame:pin"]], "collection": "Theme", "mode": "Dark"}},
        {"command": "page.select", "params": {"id": id_map["page:01"]}},
        {"command": "proto.settings", "params": {"width": 390, "height": 844}},
        {"command": "proto.flow.add", "params": {"start": id_map["frame:home"], "name": "Sakuin Core Light Flow"}},
        {"command": "proto.interaction.add", "params": {"id": id_map["frame:ob1"], "dest": id_map["frame:ob2"], "transition": {"type": "smartAnimate"}, "durationMs": 240}},
        {"command": "proto.interaction.add", "params": {"id": id_map["frame:ob2"], "dest": id_map["frame:ob2_custom"], "transition": {"type": "moveIn", "direction": "bottom"}, "durationMs": 240}},
        {"command": "proto.interaction.add", "params": {"id": id_map["frame:ob2_custom"], "dest": id_map["frame:ob3"], "transition": {"type": "smartAnimate"}, "durationMs": 240}},
        {"command": "proto.interaction.add", "params": {"id": id_map["frame:ob3"], "dest": id_map["frame:home"], "transition": {"type": "smartAnimate"}, "durationMs": 260}},
        {"command": "proto.interaction.add", "params": {"id": id_map["frame:home"], "dest": id_map["frame:tx"], "transition": {"type": "instant"}}},
        {"command": "proto.interaction.add", "params": {"id": id_map["frame:tx"], "dest": id_map["frame:analytics"], "transition": {"type": "instant"}}},
        {"command": "proto.interaction.add", "params": {"id": id_map["frame:analytics"], "dest": id_map["frame:analytics_detail"], "transition": {"type": "moveIn", "direction": "bottom"}, "durationMs": 240}},
        {"command": "proto.interaction.add", "params": {"id": id_map["frame:analytics_detail"], "dest": id_map["frame:chat"], "transition": {"type": "instant"}}},
        {"command": "proto.interaction.add", "params": {"id": id_map["frame:chat"], "dest": id_map["frame:entry_ai"], "transition": {"type": "moveIn", "direction": "bottom"}, "durationMs": 240}},
        {"command": "proto.interaction.add", "params": {"id": id_map["frame:entry_ai"], "dest": id_map["frame:entry_numpad"], "transition": {"type": "smartAnimate"}, "durationMs": 220}},
        {"command": "proto.interaction.add", "params": {"id": id_map["frame:entry_numpad"], "dest": id_map["frame:home"], "transition": {"type": "dissolve"}, "durationMs": 200}},
        {"command": "page.select", "params": {"id": id_map["page:02"]}},
        {"command": "proto.settings", "params": {"width": 390, "height": 844}},
        {"command": "proto.flow.add", "params": {"start": id_map["frame:home_dark"], "name": "Sakuin Dark Mode Flow"}},
        {"command": "proto.interaction.add", "params": {"id": id_map["frame:home_dark"], "dest": id_map["frame:tx_dark"], "transition": {"type": "instant"}}},
        {"command": "proto.interaction.add", "params": {"id": id_map["frame:tx_dark"], "dest": id_map["frame:analytics_dark"], "transition": {"type": "instant"}}},
        {"command": "proto.interaction.add", "params": {"id": id_map["frame:analytics_dark"], "dest": id_map["frame:analytics_detail_dark"], "transition": {"type": "moveIn", "direction": "bottom"}, "durationMs": 240}},
        {"command": "proto.interaction.add", "params": {"id": id_map["frame:analytics_detail_dark"], "dest": id_map["frame:chat_dark"], "transition": {"type": "instant"}}},
        {"command": "proto.interaction.add", "params": {"id": id_map["frame:settings_dark"], "dest": id_map["frame:byok_dark"], "transition": {"type": "slideIn", "direction": "right"}, "durationMs": 240}},
        {"command": "page.select", "params": {"id": id_map["page:01"]}},
        {"command": "design.audit", "params": {"scope": "document"}},
    ]

    print("Running Phase 2: Binding Dark Mode, Prototype Flows & Running Audit...")
    res2 = run_cli(cmds2, in_file=OUT_PATH, out_file=OUT_PATH, in_place=True)
    for row in res2:
        if row.get("command") == "design.audit":
            print("AUDIT RESULT:", json.dumps(row["result"], indent=2))

    info_proc = subprocess.run([FIGCRAFT_CLI, "info", str(OUT_PATH)], capture_output=True, text=True, encoding="utf-8")
    print("FILE INFO:\n", info_proc.stdout)


if __name__ == "__main__":
    main()
