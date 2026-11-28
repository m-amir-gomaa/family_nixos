{
  lib,
  pkgs,
  writeShellScriptBin,
  python3,
  glib,
  gobject-introspection,
  chromium,
  firefox,
}:

let
  py = python3.withPackages (ps: [
    ps.pygobject3
    ps.pillow
  ]);
  typelibPath = lib.makeSearchPath "lib/girepository-1.0" [
    glib.out
    gobject-introspection
  ];
in
writeShellScriptBin "take-screenshot" ''
  set -euo pipefail

  uid="$(id -u)"
  export XDG_RUNTIME_DIR="''${XDG_RUNTIME_DIR:-/run/user/$uid}"
  export DBUS_SESSION_BUS_ADDRESS="''${DBUS_SESSION_BUS_ADDRESS:-unix:path=$XDG_RUNTIME_DIR/bus}"
  export WAYLAND_DISPLAY="''${WAYLAND_DISPLAY:-wayland-0}"
  export DISPLAY="''${DISPLAY:-:0}"
  export GI_TYPELIB_PATH="${typelibPath}''${GI_TYPELIB_PATH:+:$GI_TYPELIB_PATH}"

  exec "${py}/bin/python3" - "$@" <<'PYEOF'
import argparse
import os
import shutil
import subprocess
import sys
import tempfile
import time
import urllib.parse

from PIL import Image

parser = argparse.ArgumentParser(
    prog="take-screenshot",
    description="Capture silent GNOME Wayland desktop screenshots or headless browser renders for visual verification.",
)
parser.add_argument(
    "output",
    nargs="?",
    default=None,
    help="Destination PNG file path (default: /tmp/screenshot-<timestamp>.png)",
)
parser.add_argument(
    "--delay",
    type=float,
    default=0.0,
    help="Seconds to wait before capturing",
)
parser.add_argument(
    "--crop",
    nargs=4,
    type=int,
    metavar=("X", "Y", "W", "H"),
    help="Optional crop rectangle (X Y W H in pixels)",
)
parser.add_argument(
    "--url",
    default=None,
    help="Optional URL or local HTML path to render offscreen via headless browser instead of capturing the live desktop",
)
parser.add_argument(
    "--browser",
    choices=["chromium", "firefox"],
    default="chromium",
    help="Browser engine to use with --url (default: chromium)",
)
parser.add_argument(
    "--size",
    default="1440x960",
    help="Viewport WxH when using --url (default: 1440x960)",
)
args = parser.parse_args()

if args.delay > 0:
    time.sleep(args.delay)

out_path = os.path.abspath(
    args.output or f"/tmp/screenshot-{time.strftime('%Y%m%d-%H%M%S')}.png"
)
os.makedirs(os.path.dirname(out_path), exist_ok=True)


def finalize_image(path: str) -> None:
    if args.crop:
        x, y, w, h = args.crop
        with Image.open(path) as im:
            cropped = im.crop((x, y, x + w, y + h))
            cropped.save(out_path)
        if os.path.abspath(path) != out_path and os.path.exists(path):
            os.remove(path)
    elif os.path.abspath(path) != out_path:
        shutil.move(path, out_path)

    with Image.open(out_path) as im:
        width, height = im.size
    print(f"{out_path} ({width}x{height})")


if args.url:
    target = args.url
    if os.path.exists(target):
        target = "file://" + os.path.abspath(target)
    w_str, h_str = args.size.lower().split("x", 1)
    width, height = int(w_str), int(h_str)

    with tempfile.TemporaryDirectory(prefix="shot-browser-") as profile_dir:
        tmp_png = os.path.join(profile_dir, "render.png")
        if args.browser == "chromium":
            cmd = [
                "${chromium}/bin/chromium",
                "--headless=new",
                "--disable-gpu",
                "--no-first-run",
                "--no-default-browser-check",
                "--hide-scrollbars",
                "--force-device-scale-factor=2",
                f"--user-data-dir={profile_dir}/profile",
                f"--window-size={width},{height}",
                "--virtual-time-budget=3000",
                f"--screenshot={tmp_png}",
                target,
            ]
        else:
            cmd = [
                "${firefox}/bin/firefox",
                "--headless",
                "--profile",
                profile_dir,
                f"--window-size={width},{height}",
                f"--screenshot={tmp_png}",
                target,
            ]
        subprocess.run(cmd, check=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
        if not os.path.exists(tmp_png):
            sys.exit(f"Browser screenshot failed to create {tmp_png}")
        finalize_image(tmp_png)
    sys.exit(0)

# Live GNOME Wayland Desktop capture via XDG Desktop Portal + PermissionStore
import gi
gi.require_version("Gio", "2.0")
gi.require_version("GLib", "2.0")
from gi.repository import Gio, GLib

bus = Gio.bus_get_sync(Gio.BusType.SESSION, None)

# Ensure host CLI callers have non-interactive screenshot permission
try:
    bus.call_sync(
        "org.freedesktop.impl.portal.PermissionStore",
        "/org/freedesktop/impl/portal/PermissionStore",
        "org.freedesktop.impl.portal.PermissionStore",
        "SetPermission",
        GLib.Variant("(sbsas)", ("screenshot", True, "screenshot", "", ["yes"])),
        None,
        Gio.DBusCallFlags.NONE,
        2000,
        None,
    )
except Exception:
    pass

loop = GLib.MainLoop()
token = f"shot_{os.getpid()}_{int(time.time() * 1000)}"
sender = bus.get_unique_name()[1:].replace(".", "_")
req_path = f"/org/freedesktop/portal/desktop/request/{sender}/{token}"
captured = {"uri": None, "code": -1}


def on_response(conn, sender_name, obj_path, iface_name, sig_name, params, user_data):
    code, results = params.unpack()
    captured["code"] = code
    if code == 0 and "uri" in results:
        captured["uri"] = results["uri"]
    loop.quit()


sub_id = bus.signal_subscribe(
    "org.freedesktop.portal.Desktop",
    "org.freedesktop.portal.Request",
    "Response",
    req_path,
    None,
    Gio.DBusSignalFlags.NONE,
    on_response,
    None,
)

opts = {
    "handle_token": GLib.Variant("s", token),
    "interactive": GLib.Variant("b", False),
    "modal": GLib.Variant("b", False),
}
bus.call_sync(
    "org.freedesktop.portal.Desktop",
    "/org/freedesktop/portal/desktop",
    "org.freedesktop.portal.Screenshot",
    "Screenshot",
    GLib.Variant("(sa{sv})", ("", opts)),
    GLib.VariantType("(o)"),
    Gio.DBusCallFlags.NONE,
    5000,
    None,
)

GLib.timeout_add_seconds(6, loop.quit)
loop.run()
bus.signal_unsubscribe(sub_id)

if captured["code"] != 0 or not captured["uri"]:
    sys.exit(f"Desktop screenshot failed (portal response code={captured['code']})")

src_file = urllib.parse.unquote(urllib.parse.urlparse(captured["uri"]).path)
finalize_image(src_file)
PYEOF
''
