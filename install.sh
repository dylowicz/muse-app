#!/bin/bash
# Installs Muse on a Mac. Run it again to repair Muse or to get a newer version: your songs stay.
#
#   curl -fsSL https://github.com/dylowicz/muse-app/releases/latest/download/install.sh | bash
#
# It needs a Mac with an Apple chip, macOS 14 or later and 10 GB of free space. It asks for no
# password. It puts Muse in "Library/Application Support/Muse" in your home folder, and the
# Muse app in the Applications folder of your home folder. Your songs live in the folder Muse
# in your home folder. This script never changes that folder.
#
#   curl -fsSL https://github.com/dylowicz/muse-app/releases/latest/download/install.sh | bash -s uninstall
#
# removes Muse and what Muse downloaded. Your songs stay.
#
# It uses only programs that come with macOS, and bash 3.2. It downloads its own copies of Bun,
# uv and FFmpeg from their makers and checks each download's SHA-256. It never uses Homebrew.
#
# Nothing runs before the last line. A download of this script that was cut off half way
# therefore does nothing.
#
# A running Muse updates itself with this same script (task M7.7). It downloads the installer of
# the new version, checks it, and runs it with one word at a time:
#
#   fetch     puts this version beside the one in use, which goes on running
#   prepare   gets the stages of this version ready
#   switch    outlives the old Muse: it starts this version, and goes back if it does not answer
#   resume    finishes or undoes a switch that was cut off. Muse.app runs it before it starts Muse
#
# The words, the files they leave and what an older Muse expects of them are a promise to every
# copy that is out: server/update/contract.ts holds it. Read it before you change this file.

# An older Muse reads the next line to see what this installs (server/update/contract.ts).
MUSE_VERSION='0.4.0'
# Where the files of this version are, and the SHA-256 of its archive.
MUSE_BASE_URL='https://github.com/dylowicz/muse-app/releases/download/v0.4.0'
MUSE_ARCHIVE_SHA256='fbb4a7bede16b7fd75af2d6f0020e69ec95226d9dae3a32d49cf061c271323c5'

# The pinned programs. Each line: version, address, SHA-256 of the download.
BUN_VERSION='1.5.0'
BUN_URL='https://github.com/oven-sh/bun/releases/download/bun-v1.5.0/bun-darwin-aarch64.zip'
BUN_SHA256='f194c2c97c18cf3b1e55b5be86bcc6f31d8fb614e196da266986df44027e6e67'
UV_VERSION='0.11.8'
UV_URL='https://github.com/astral-sh/uv/releases/download/0.11.8/uv-aarch64-apple-darwin.tar.gz'
UV_SHA256='c729adb365114e844dd7f9316313a7ed6443b89bb5681d409eebac78b0bd06c8'
FFMPEG_VERSION='9.1'
FFMPEG_URL='https://ffmpeg.martin-riedl.de/download/macos/arm64/1795207104_9.1/ffmpeg.zip'
FFMPEG_SHA256='1f66e9a690a7f1c9e60b012379f8869c11818d1797f45b21dbb2f2564ba61ae1'
FFPROBE_URL='https://ffmpeg.martin-riedl.de/download/macos/arm64/1795207104_9.1/ffprobe.zip'
FFPROBE_SHA256='6ef2df5f575042923a28537ab37adf936f28bf3e7b85de23a1447ed447ec1dbd'

# How Muse names itself in Muse.app, and in the file that marks its install folder.
MUSE_ID='io.github.dylowicz.muse-app'
MARK='.muse-install'

say() {
  printf '%s\n' "$*"
}

# Ends the script: what went wrong, what to do, and that the songs are safe. In an update, the
# running Muse reads the words from the result file and shows them on its page.
fail() {
  printf '\n%s\n' "$NOT_DONE" >&2
  printf '%s\n' "$@" >&2
  printf '%s\n' "Your songs are safe: nothing in your Muse folder was changed." >&2
  [ -z "${UPDATING:-}" ] || [ -z "${UPDATE:-}" ] || write_result no "$*"
  exit 1
}

# write_result <yes or no> <words>. What the last update came to, for the Muse that runs next.
# One value on each line. The words are plain English, on one line.
write_result() {
  mkdir -p "$UPDATE" 2>/dev/null
  {
    printf 'to=%s\n' "${NEW:-$MUSE_VERSION}"
    printf 'ok=%s\n' "$1"
    printf 'words=%s\n' "$2"
  } >"$UPDATE/result.new" 2>/dev/null && mv -f "$UPDATE/result.new" "$UPDATE/result" 2>/dev/null
}

# True on a Mac with an Apple chip, also when this shell runs as an Intel program.
apple_chip() {
  if [ -n "${MUSE_TEST_CHIP:-}" ]; then
    [ "$MUSE_TEST_CHIP" = apple ]
    return
  fi
  [ "$(uname -m)" = arm64 ] || [ "$(sysctl -n hw.optional.arm64 2>/dev/null)" = 1 ]
}

# The first number of the macOS version: 14 for "14.5".
macos_major() {
  local version=${MUSE_TEST_MACOS:-$(sw_vers -productVersion 2>/dev/null)}
  printf '%s' "${version%%.*}"
}

# Whole gigabytes free on the disk of the home folder.
free_gb() {
  if [ -n "${MUSE_TEST_FREE_GB:-}" ]; then
    printf '%s' "$MUSE_TEST_FREE_GB"
    return
  fi
  df -k "$HOME" 2>/dev/null | awk 'NR == 2 { printf "%d", $4 / 1048576 }'
}

check_mac() {
  [ "$(uname -s)" = Darwin ] || fail "Muse runs only on a Mac."
  apple_chip || fail "Muse needs a Mac with an Apple chip (M1 or newer). This Mac has an Intel chip."
  local major
  major=$(macos_major)
  case "$major" in
    '' | *[!0-9]*) fail "This Mac did not say which macOS it has. Muse needs macOS 14 or later." ;;
  esac
  [ "$major" -ge 14 ] ||
    fail "Muse needs macOS 14 or later. This Mac has macOS $major." \
      "Update macOS in System Settings, under General, Software Update. Then $again."
  # A repair or an update needs far less room than the first install.
  local needed=10
  [ -d "$ROOT/current/" ] && needed=2
  local free
  free=$(free_gb)
  case "$free" in
    '' | *[!0-9]*) free=0 ;;
  esac
  [ "$free" -ge "$needed" ] ||
    fail "Muse needs $needed GB of free space. This Mac has $free GB free." \
      "Make room on the disk, then $again."
}

# True when the install folder is Muse's own: it holds the mark, or a version and the link to it.
# A link in the place of the folder is never Muse's own.
is_ours() {
  [ ! -L "$ROOT" ] && [ -d "$ROOT" ] || return 1
  [ "$(cat "$ROOT/$MARK" 2>/dev/null)" != "$MUSE_ID" ] || return 0
  [ -L "$ROOT/current" ] || return 1
  local main
  for main in "$ROOT"/versions/*/dist/main.js; do
    [ ! -f "$main" ] || return 0
  done
  return 1
}

# True when nothing is where the install folder goes, or an empty folder.
is_free() {
  [ ! -L "$ROOT" ] || return 1
  [ -e "$ROOT" ] || return 0
  [ -d "$ROOT" ] && [ -z "$(find "$ROOT" -mindepth 1 -maxdepth 1 ! -name .DS_Store 2>&1)" ]
}

# True when Muse.app is one that this script made.
is_our_app() {
  [ ! -L "$1" ] && grep -qF "<string>$MUSE_ID</string>" "$1/Contents/Info.plist" 2>/dev/null
}

# Makes the install folder and marks it. A folder or an app of someone else is left alone, so an
# uninstall can trust the mark.
claim_folder() {
  local app="$HOME/Applications/Muse.app"
  if [ -e "$app" ] || [ -L "$app" ]; then
    is_our_app "$app" ||
      fail "Another app named Muse is in the Applications folder of your home folder." \
        "Move that app to the Trash, then run the line again."
  fi
  is_free || is_ours ||
    fail "Another app keeps its files in the folder that Muse needs." \
      "Tell the person who gave you Muse."
  mkdir -p "$ROOT" && printf '%s\n' "$MUSE_ID" >"$ROOT/$MARK" ||
    fail "Could not write to your home folder."
}

# fetch <address> <file>. Only https, or a file on this Mac for a test of a release.
fetch() {
  case "$1" in
    https://*)
      curl -fL --proto '=https' --proto-redir '=https' --retry 3 --retry-delay 2 \
        --connect-timeout 30 "$CURL_SHOWS" -o "$2" "$1"
      ;;
    file://*) curl -fsS -o "$2" "$1" ;;
    *) return 1 ;;
  esac
}

sha_of() {
  shasum -a 256 "$1" 2>/dev/null | awk '{ print $1 }'
}

# download <what, in words> <address> <SHA-256> <file>. Ends the install when it fails.
download() {
  say "Downloading $1."
  rm -f "$4"
  fetch "$2" "$4" ||
    fail "Could not download $1." \
      "Check that this Mac is online, then $again."
  [ "$(sha_of "$4")" = "$3" ] || {
    rm -f "$4"
    fail "The download of $1 is not the file Muse expects, so none of it was used." \
      "$AGAIN. If this happens again, tell the person who gave you Muse."
  }
}

# True when the program answers when asked for its version.
tool_works() {
  case "$1" in
    ffmpeg | ffprobe) "$2" -version >/dev/null 2>&1 ;;
    *) "$2" --version >/dev/null 2>&1 ;;
  esac
}

# get_tool <name> <version> <address> <SHA-256> <the program's path inside the download> <words>
# Puts one pinned program in tools/<name>-<version>/<name>. A program that is there, came from
# the same download and still runs is kept.
get_tool() {
  local name=$1 version=$2 url=$3 sha=$4 inside=$5 words=$6
  local dir="$ROOT/tools/$name-$version"
  if [ "$(cat "$dir/.sha256" 2>/dev/null)" = "$sha" ] && tool_works "$name" "$dir/$name"; then
    return 0
  fi
  local work="$WORK/$name"
  rm -rf "$work"
  mkdir -p "$work/out" "$work/tool" || fail "Could not write to your home folder."
  download "$words" "$url" "$sha" "$work/download"
  case "$url" in
    *.zip) unzip -q "$work/download" -d "$work/out" ;;
    *) tar -xzf "$work/download" -C "$work/out" ;;
  esac || fail "Could not unpack $words." "$AGAIN."
  [ -f "$work/out/$inside" ] || fail "The download of $words holds no program." "$AGAIN."
  mv "$work/out/$inside" "$work/tool/$name" && chmod 755 "$work/tool/$name" &&
    printf '%s\n' "$sha" >"$work/tool/.sha256" || fail "Could not write to your home folder."
  tool_works "$name" "$work/tool/$name" ||
    fail "This Mac could not run $words." \
      "$AGAIN. If this happens again, tell the person who gave you Muse."
  rm -rf "$dir"
  mv "$work/tool" "$dir" || fail "Could not write to your home folder."
}

get_tools() {
  mkdir -p "$ROOT/tools" || fail "Could not write to your home folder."
  get_tool bun "$BUN_VERSION" "$BUN_URL" "$BUN_SHA256" bun-darwin-aarch64/bun "Bun (1 of 4)"
  get_tool uv "$UV_VERSION" "$UV_URL" "$UV_SHA256" uv-aarch64-apple-darwin/uv "uv (2 of 4)"
  get_tool ffmpeg "$FFMPEG_VERSION" "$FFMPEG_URL" "$FFMPEG_SHA256" ffmpeg "FFmpeg (3 of 4)"
  get_tool ffprobe "$FFMPEG_VERSION" "$FFPROBE_URL" "$FFPROBE_SHA256" ffprobe "FFprobe (4 of 4)"
}

# The environment of a Muse server and of its stages: its own port and library, and every
# download inside the install folder. Each version's launcher holds a copy of this function, and
# the prepare step of an update runs in the same environment.
muse_env() {
  export MUSE_PORT="$PORT"
  export MUSE_DATA_DIR="$LIBRARY"
  export MUSE_INSTALL_DIR="$ROOT"
  export UV_CACHE_DIR="$ROOT/cache/uv"
  export UV_PYTHON_INSTALL_DIR="$ROOT/python"
  export UV_PYTHON_PREFERENCE=only-managed
  export UV_NO_CONFIG=1
  export XDG_CACHE_HOME="$ROOT/cache"
  export HF_HOME="$ROOT/cache/huggingface"
  export TORCH_HOME="$ROOT/cache/torch"
  export MPLCONFIGDIR="$ROOT/cache/matplotlib"
  export DEMUCS_MLX_CACHE_DIR="$ROOT/cache/demucs-mlx"
  export SPEC_MLX_AUTOTUNE_CACHE_PATH="$ROOT/cache/mlx-spectro/autotune.json"
  unset VIRTUAL_ENV PYTHONPATH PYTHONHOME
}

# names_stay_inside <archive> <folder name>. True when every path in the archive lies in the one
# folder it is named for: no absolute path, no "..", nothing beside the folder. A second name for
# a file (a hard link) is refused too: it can name any file on the disk.
names_stay_inside() {
  local line
  tar -tzf "$1" >"$WORK/names" 2>/dev/null || return 1
  [ -s "$WORK/names" ] || return 1
  ! tar -tvzf "$1" 2>/dev/null | grep -q '^h' || return 1
  while IFS= read -r line; do
    case "$line" in
      "$2" | "$2/" | "$2/"*) ;;
      *) return 1 ;;
    esac
    case "/$line/" in
      */../*) return 1 ;;
    esac
  done <"$WORK/names"
}

# links_stay_inside <folder>. True when the unpacked folder holds only files, folders, and links
# that lead to a place inside it. A link that leads nowhere, a second name for a file, and a
# file of any other kind are refused.
links_stay_inside() {
  local top link target at
  top=$(cd "$1" 2>/dev/null && pwd -P) || return 1
  [ -z "$(find "$1" ! -type f ! -type d ! -type l -print 2>/dev/null | head -n 1)" ] || return 1
  [ -z "$(find "$1" -type f -links +1 -print 2>/dev/null | head -n 1)" ] || return 1
  find "$1" -type l -print0 2>/dev/null | while IFS= read -r -d '' link; do
    target=$(readlink "$link") || exit 1
    case "$target" in
      /*) exit 1 ;;
    esac
    [ -e "$link" ] || exit 1
    if [ -d "$link" ]; then
      at=$(cd "$link" 2>/dev/null && pwd -P) || exit 1
    else
      at=$(cd "$(dirname "$link")" 2>/dev/null && cd "$(dirname "$target")" 2>/dev/null && pwd -P) || exit 1
    fi
    case "$at/" in
      "$top/"*) ;;
      *) exit 1 ;;
    esac
  done
}

# Writes the launcher of this version: versions/<version>/launch.sh. It starts this version's
# server with no terminal and opens the browser. When Muse runs already, it only opens the
# browser. The folders and the port of this install are written into it. Muse.app runs the
# launcher of the version in use, so a new version brings its own.
make_launcher() {
  {
    printf '#!/bin/bash\n'
    printf '# Starts this version of Muse. The installer wrote this file: install Muse again to change it.\n'
    printf 'ROOT=%q\n' "$ROOT"
    printf 'HOME=%q\n' "$HOME"
    printf 'PORT=%q\n' "$PORT"
    printf 'LIBRARY=%q\n' "$LIBRARY"
    printf 'VERSION=%q\n' "$MUSE_VERSION"
    declare -f muse_env
    cat <<'LAUNCHER'
export HOME
HERE="$ROOT/versions/$VERSION"
# This version's own programs come first, then macOS's own. No Homebrew.
PATH="$HERE/bin:/usr/bin:/bin:/usr/sbin:/sbin"
export PATH
URL="http://127.0.0.1:$PORT"

# MUSE_NO_BROWSER=1 is for a script: it prints the address or the problem, and opens no window.
problem() {
  if [ -n "${MUSE_NO_BROWSER:-}" ]; then
    printf '%s %s\n' "$1" "$2" >&2
  else
    osascript -e 'on run argv' -e 'display alert (item 1 of argv) message (item 2 of argv)' \
      -e 'end run' "$1" "$2" >/dev/null 2>&1
  fi
  exit 1
}

show() {
  if [ -n "${MUSE_NO_BROWSER:-}" ]; then
    printf '%s\n' "$URL"
  else
    open "$URL"
  fi
  exit 0
}

# Something that listens on the port is Muse only when it runs from this install's folder. An
# app gets no language from macOS, and `ps` then changes each letter such as ë: so it is given one.
# Any other program there is not ours, and its page is never opened.
listener=$(lsof -nP -iTCP:"$PORT" -sTCP:LISTEN -t 2>/dev/null | head -n 1)
if [ -n "$listener" ]; then
  case "$(LC_ALL=en_US.UTF-8 ps -p "$listener" -o command= 2>/dev/null)" in
    "$ROOT/"*) show ;;
  esac
  problem "Muse cannot start." "Another program on this Mac uses the address that Muse needs (port $PORT). Close that program, or restart the Mac. Then open Muse again."
fi

[ -x "$HERE/bin/bun" ] && [ -f "$HERE/dist/main.js" ] ||
  problem "Muse needs a repair." "Some of its files are missing. Install Muse again, with the same line as the first time. Your songs stay."

mkdir -p "$ROOT/logs" "$ROOT/cache"
LOG="$ROOT/logs/muse.log"
# One older log is kept.
if [ -f "$LOG" ] && [ "$(wc -c <"$LOG")" -gt 5000000 ]; then
  mv -f "$LOG" "$LOG.1"
fi

muse_env
cd "$HERE/dist" || problem "Muse needs a repair." "Install Muse again, with the same line as the first time. Your songs stay."
# A process group of its own, so Muse stays when this small script ends.
set -m
nohup "$HERE/bin/bun" main.js >>"$LOG" 2>&1 </dev/null &
server=$!
disown "$server" 2>/dev/null
set +m

# A server that still runs is given its time: the first start after an update may have a large
# library to bring up to date. The update waits longer than a click on the icon does.
wait=${MUSE_START_WAIT:-60}
case "$wait" in
  '' | *[!0-9]*) wait=60 ;;
esac
tries=0
while [ "$tries" -lt $((wait * 2)) ]; do
  if curl -fs -m 2 -o /dev/null "$URL/api/health"; then
    show
  fi
  kill -0 "$server" 2>/dev/null || break
  sleep 0.5
  tries=$((tries + 1))
done
problem "Muse did not start." "Open Muse again. If it happens again, install Muse again, with the same line as the first time. Your songs stay."
LAUNCHER
  } >"$1" && chmod 755 "$1"
}

# Writes a program named install_name_tool that does nothing, to $1. uv runs one by that name for
# each Python it downloads, and goes on well without it. macOS only has a placeholder for it,
# which asks the person to install Apple's developer tools. Muse needs none of them.
make_no_tool() {
  printf '#!/bin/sh\n# Muse needs no developer tools. See make_no_tool in the installer.\nexit 1\n' >"$1" &&
    chmod 755 "$1"
}

# get_muse [beside]. Puts this version in versions/<version>. A version that is there gets every
# file anew, and keeps what Muse built inside it, so a repair does not download the models
# again. With `beside`, for an update, the Muse that runs is left alone.
get_muse() {
  local dir="$ROOT/versions/$MUSE_VERSION"
  local name="muse-$MUSE_VERSION"
  download "Muse $MUSE_VERSION" "$MUSE_BASE_URL/$name.tar.gz" "$MUSE_ARCHIVE_SHA256" "$WORK/$name.tar.gz"
  # An archive may only fill its own folder. One that reaches outside it is not unpacked at all.
  names_stay_inside "$WORK/$name.tar.gz" "$name" ||
    fail "The download of Muse $MUSE_VERSION is not made as Muse expects, so none of it was used." \
      "Tell the person who gave you Muse."
  rm -rf "$WORK/unpacked"
  mkdir -p "$WORK/unpacked" "$ROOT/versions" || fail "Could not write to your home folder."
  tar -xzf "$WORK/$name.tar.gz" -C "$WORK/unpacked" || fail "Could not unpack Muse." "$AGAIN."
  links_stay_inside "$WORK/unpacked/$name" ||
    fail "The download of Muse $MUSE_VERSION is not made as Muse expects, so none of it was used." \
      "Tell the person who gave you Muse."
  [ -f "$WORK/unpacked/$name/dist/main.js" ] || fail "The download of Muse holds no app." "$AGAIN."
  # Each version names its own programs, so an older version still finds the ones it came with.
  mkdir -p "$WORK/unpacked/$name/bin" &&
    ln -s "../../../tools/bun-$BUN_VERSION/bun" "$WORK/unpacked/$name/bin/bun" &&
    ln -s "../../../tools/uv-$UV_VERSION/uv" "$WORK/unpacked/$name/bin/uv" &&
    ln -s "../../../tools/ffmpeg-$FFMPEG_VERSION/ffmpeg" "$WORK/unpacked/$name/bin/ffmpeg" &&
    ln -s "../../../tools/ffprobe-$FFMPEG_VERSION/ffprobe" "$WORK/unpacked/$name/bin/ffprobe" &&
    make_no_tool "$WORK/unpacked/$name/bin/install_name_tool" &&
    make_launcher "$WORK/unpacked/$name/launch.sh" ||
    fail "Could not write to your home folder."
  if [ "${1:-}" != beside ]; then
    # Muse is closed before its files change. The app opens it again.
    stop_muse "Closing Muse for a moment."
  fi
  if [ -d "$dir" ]; then
    ditto "$WORK/unpacked/$name" "$dir" || fail "Could not write to your home folder."
  else
    mv "$WORK/unpacked/$name" "$dir" || fail "Could not write to your home folder."
  fi
}

# processes <server, launcher or all>. Prints the numbers of this person's processes whose
# program lies in this install's folder: the server alone, a launcher that still waits for its
# server, or every program. The folder says whose they are. Another Muse, from another folder or
# on another port, is never one of them.
processes() {
  local plain real pid command folder
  # The same folder may have been written in another way when Muse started.
  plain=$(cd "$ROOT" 2>/dev/null && pwd)
  real=$(cd "$ROOT" 2>/dev/null && pwd -P)
  LC_ALL=en_US.UTF-8 ps -x -ww -o pid=,command= 2>/dev/null | while read -r pid command; do
    for folder in "$ROOT" "$plain" "$real"; do
      [ -n "$folder" ] || continue
      case "$command" in
        "/bin/bash $folder/"*"/launch.sh"*) [ "$1" != launcher ] || printf '%s\n' "$pid" ;;
        "$folder/"*"/bin/bun main.js"*) [ "$1" = launcher ] || printf '%s\n' "$pid" ;;
        "$folder/"*) [ "$1" != all ] || printf '%s\n' "$pid" ;;
        *) continue ;;
      esac
      break
    done
  done
}

# wait_for_end <server or all> <half seconds>. False when one still runs after that time.
wait_for_end() {
  local tries=0
  while [ -n "$(processes "$1")" ]; do
    [ "$tries" -lt "$2" ] || return 1
    sleep 0.5
    tries=$((tries + 1))
  done
}

# stop_muse <what it says>. Stops this copy of Muse, as Ctrl-C would. A song it was working on
# goes on at the next start.
stop_muse() {
  local pid pids
  pids=$(processes server)
  [ -n "$pids" ] || return 0
  say "$1"
  for pid in $pids; do
    kill -TERM "$pid" 2>/dev/null
  done
  wait_for_end server 40 ||
    fail "Muse is open and did not close." "Restart the Mac, then $again."
}

# The app's picture, from the logo in the archive. Without it the app still works.
make_icon() {
  local logo="$ROOT/versions/$MUSE_VERSION/client/public/logos/halftone/icon-512.png"
  local set="$WORK/Muse.iconset"
  [ -f "$logo" ] || return 1
  rm -rf "$set"
  mkdir -p "$set" || return 1
  local size
  for size in 16 32 128 256 512; do
    sips -z "$size" "$size" "$logo" --out "$set/icon_${size}x${size}.png" >/dev/null 2>&1 || return 1
  done
  cp "$set/icon_32x32.png" "$set/icon_16x16@2x.png" &&
    cp "$set/icon_256x256.png" "$set/icon_128x128@2x.png" &&
    cp "$set/icon_512x512.png" "$set/icon_256x256@2x.png" || return 1
  iconutil -c icns -o "$1" "$set" >/dev/null 2>&1
}

# Makes Muse.app in the Applications folder of the home folder. Its program comes in the archive
# (muse-app.c), and only runs open.sh. That is a few lines: it runs the launcher of the version
# in use (make_launcher), so an update never has to change the app. The app's program is never a
# script itself: on a Mac with no Rosetta, macOS then asks for Rosetta and does not open the app.
# Before that, it lets the installer that began an update finish or undo a switch that was cut
# off, so Muse never starts with half an update.
make_app() {
  local app="$HOME/Applications/Muse.app"
  local new="$WORK/Muse.app"
  local program="$ROOT/versions/$MUSE_VERSION/app/Muse"
  [ -f "$program" ] || fail "The download of Muse holds no app." "$AGAIN."
  rm -rf "$new"
  mkdir -p "$new/Contents/MacOS" "$new/Contents/Resources" "$HOME/Applications" ||
    fail "Could not write to your home folder."
  cat >"$new/Contents/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>CFBundleName</key><string>Muse</string>
  <key>CFBundleDisplayName</key><string>Muse</string>
  <key>CFBundleIdentifier</key><string>$MUSE_ID</string>
  <key>CFBundleExecutable</key><string>Muse</string>
  <key>CFBundleIconFile</key><string>Muse</string>
  <key>CFBundlePackageType</key><string>APPL</string>
  <key>CFBundleInfoDictionaryVersion</key><string>6.0</string>
  <key>CFBundleShortVersionString</key><string>$MUSE_VERSION</string>
  <key>CFBundleVersion</key><string>$MUSE_VERSION</string>
  <key>LSMinimumSystemVersion</key><string>14.0</string>
  <key>LSUIElement</key><true/>
</dict>
</plist>
PLIST
  {
    printf '#!/bin/bash\n'
    printf '# Opens Muse. The installer wrote this file: install Muse again to change it.\n'
    printf 'ROOT=%q\n' "$ROOT"
    printf 'HOME=%q\n' "$HOME"
    cat <<'APP'
export HOME
PATH=/usr/bin:/bin:/usr/sbin:/sbin
export PATH

# An update that was cut off, by a power cut or a crash, is finished or undone first. The
# installer that began it knows how. While an update still runs, this waits for it.
if [ -e "$ROOT/update/pending" ] && [ -f "$ROOT/update/install.sh" ]; then
  mkdir -p "$ROOT/logs"
  /bin/bash "$ROOT/update/install.sh" resume >>"$ROOT/logs/update.log" 2>&1 </dev/null
fi

if [ ! -f "$ROOT/current/launch.sh" ]; then
  title="Muse needs a repair."
  words="Some of its files are missing. Install Muse again, with the same line as the first time. Your songs stay."
  # MUSE_NO_BROWSER=1 is for a script: it prints the problem, and opens no window.
  if [ -n "${MUSE_NO_BROWSER:-}" ]; then
    printf '%s %s\n' "$title" "$words" >&2
  else
    osascript -e 'on run argv' -e 'display alert (item 1 of argv) message (item 2 of argv)' \
      -e 'end run' "$title" "$words" >/dev/null 2>&1
  fi
  exit 1
fi
exec /bin/bash "$ROOT/current/launch.sh"
APP
  } >"$new/Contents/Resources/open.sh" || fail "Could not write to your home folder."
  cp "$program" "$new/Contents/MacOS/Muse" || fail "Could not write to your home folder."
  chmod 755 "$new/Contents/MacOS/Muse" || fail "Could not write to your home folder."
  make_icon "$new/Contents/Resources/Muse.icns" || rm -f "$new/Contents/Resources/Muse.icns"
  rm -rf "$app"
  mv "$new" "$app" || fail "Could not write to the Applications folder of your home folder."
  # Finder shows the new picture.
  touch "$app"
}

# True when the folder $1 is the folder $2 or lies inside it, whatever links lead there.
lies_in() {
  local at
  at=$(cd "$1" 2>/dev/null && pwd -P) || return 1
  while [ -n "$at" ]; do
    [ ! "$at" -ef "$2" ] || return 0
    at=${at%/*}
  done
  return 1
}

# Removes Muse.app and what the installer and Muse put in the install folder. It checks every
# target first, and removes nothing when one of them is not Muse's own. It removes the parts by
# name, never the whole folder, so a file that someone else put there stays.
uninstall() {
  local app="$HOME/Applications/Muse.app"
  local parts="versions current current.new tools python cache logs update .install"
  local part pid

  if is_free && [ ! -e "$app" ] && [ ! -L "$app" ]; then
    say "Muse is not installed on this Mac. Nothing was removed."
    return 0
  fi
  is_free || is_ours ||
    fail "The folder of the app is not as Muse made it, so nothing was removed." \
      "Tell the person who gave you Muse."
  if [ -e "$app" ] || [ -L "$app" ]; then
    is_our_app "$app" ||
      fail "The Muse app in the Applications folder of your home folder is not as Muse made it, so nothing was removed." \
        "Move that app to the Trash, then run the line again."
  fi
  for part in $parts; do
    [ -d "$ROOT/$part" ] && [ ! -L "$ROOT/$part" ] || continue
    if lies_in "$HOME/Muse" "$ROOT/$part" ||
      [ -n "$(find "$ROOT/$part" -iname muse.db -print 2>/dev/null | head -n 1)" ]; then
      fail "Songs are kept inside the folder of the app, so nothing was removed." \
        "Tell the person who gave you Muse."
    fi
  done

  # The switch of an update that still runs ends first, so it starts no Muse again.
  end_update ||
    fail "Muse is still putting your songs back after an update, so nothing was removed." \
      "Wait a few minutes, then run the line again."
  # A launcher that the switch had just run would start Muse after it was closed.
  for pid in $(processes launcher); do
    kill -KILL "$pid" 2>/dev/null
  done
  stop_muse "Closing Muse."
  # What Muse started ends with it. Give it a moment, then end what is left.
  wait_for_end all 10 || for pid in $(processes all); do
    kill -KILL "$pid" 2>/dev/null
  done
  # The note of the update goes with Muse. It alone knows that the library lies aside.
  settle_library ||
    fail "Muse could not put your songs back after an update, so nothing was removed." \
      "Tell the person who gave you Muse."

  say "Removing Muse."
  # The mark goes last, so a second run can finish what a first one began.
  rm -rf "$app" || LEFT=1
  for part in $parts; do
    rm -rf "${ROOT:?}/$part" || LEFT=1
  done
  [ -z "${LEFT:-}" ] ||
    fail "Some files of Muse could not be removed." "Restart the Mac, then run the line again."
  rm -f "$ROOT/.DS_Store"
  if [ -d "$ROOT" ] && [ -n "$(find "$ROOT" -mindepth 1 -maxdepth 1 ! -name "$MARK")" ]; then
    say "Some files that are not part of Muse were in its folder. They are still there."
  elif [ -d "$ROOT" ]; then
    rm -f "$ROOT/$MARK"
    rmdir "$ROOT"
  fi

  say ""
  say "Muse is removed, with all that it downloaded."
  if [ -d "$HOME/Muse" ]; then
    say "Your songs stay. They are in the folder named Muse, in your home folder."
  fi
  [ -z "$ASIDE" ] || say "An update had not worked. $(aside_words)"
}

# ---- The update (task M7.7) ----
#
# A running Muse downloads this script and runs it with `fetch`, then `prepare`, then `switch`.
# The first two change nothing that the Muse in use reads. `switch` runs on after that Muse has
# ended. It keeps a note of where it is in update/pending. After a power cut or a crash, the
# next start of Muse.app runs `resume`, which reads the note and finishes or undoes the switch.
#
# The move of the link `current` ends the switch. After it, nothing is ever taken back. Before
# it, what counts is whether the new version has served: from its first answer on, the friend may
# have worked in it. Its server then leaves its version in update/served
# (server/update/served.ts).
#
#   It has not served   Muse goes back: the old version, and the database as that one left it.
#   It has served       Muse goes forward: `resume` starts the new version again. Only when that
#                       fails twice in a row does Muse go back, so nobody is left with a version
#                       that does not start. The newer database is kept aside, and the words say so.
#
# The way back has a phase of its own in the note, `back`. Once it has begun it is finished, and
# never turned round, for the database may lie aside.
#
# What the next step relies on is forced to the disk first (`flush`): the copy of the database
# before the note that says it is there, and that note before the new version starts. A note that
# is empty or not whole says nothing. `resume` then looks at the library itself.

# The version that the app starts: the name the link `current` leads to.
version_in_use() {
  local to
  to=$(readlink "$ROOT/current" 2>/dev/null) || return 1
  case "$to" in
    versions/*/*) return 1 ;;
    versions/?*) printf '%s' "${to#versions/}" ;;
    *) return 1 ;;
  esac
}

# point_current <version>. Moves the link in one step, so there is never a moment without it.
point_current() {
  rm -f "$ROOT/current.new"
  ln -s "versions/$1" "$ROOT/current.new" || return 1
  mv -fh "$ROOT/current.new" "$ROOT/current" 2>/dev/null && return 0
  rm -f "$ROOT/current.new"
  ln -sfn "versions/$1" "$ROOT/current"
}

# True while another run of this script holds the update's lock. After a restart of the Mac,
# another program may have the number, so the program's name is checked too.
lock_held() {
  local pid
  pid=$(cat "$UPDATE/lock" 2>/dev/null)
  case "$pid" in
    '' | *[!0-9]*) return 1 ;;
  esac
  [ "$pid" != "$$" ] || return 1
  kill -0 "$pid" 2>/dev/null || return 1
  case "$(LC_ALL=en_US.UTF-8 ps -p "$pid" -o command= 2>/dev/null)" in
    *"/update/install.sh"*) return 0 ;;
  esac
  return 1
}

# One switch or one resume at a time. A lock that a dead script left is taken over.
take_lock() {
  mkdir -p "$UPDATE" || return 1
  if ! (set -C && printf '%s\n' "$$" >"$UPDATE/lock") 2>/dev/null; then
    ! lock_held || return 1
    rm -f "$UPDATE/lock"
    (set -C && printf '%s\n' "$$" >"$UPDATE/lock") 2>/dev/null || return 1
  fi
  LOCKED=1
}

drop_lock() {
  [ -z "${LOCKED:-}" ] || rm -f "$UPDATE/lock"
  LOCKED=''
}

# flush <files and folders>. Forces them to the disk, so a power cut cannot lose them. macOS has
# no program for it, so Perl makes the call (F_FULLFSYNC, 51). A disk that does not know the
# call, or a Mac without Perl, gets `sync`.
flush() {
  perl -e 'for (@ARGV) { open(my $f, "<", $_) or exit 1; fcntl($f, 51, 0) or exit 1 }' "$@" \
    2>/dev/null || sync
}

# journal <step>. Writes the note of the switch, whole or not at all, and forces it to the disk.
# The last line says that the note is whole.
journal() {
  {
    printf 'phase=%s\n' "$1"
    printf 'from=%s\n' "$OLD"
    printf 'to=%s\n' "$NEW"
    printf 'schema=%s\n' "$SCHEMA"
    printf 'port=%s\n' "$PORT"
    printf 'started=%s\n' "$STARTED"
    printf 'end=yes\n'
  } >"$UPDATE/pending.new" 2>/dev/null && flush "$UPDATE/pending.new" &&
    mv -f "$UPDATE/pending.new" "$UPDATE/pending" && flush "$UPDATE"
}

journal_value() {
  sed -n "s/^$1=//p" "$UPDATE/pending" 2>/dev/null | head -n 1
}

# The switch is over, one way or the other.
drop_journal() {
  rm -f "$UPDATE/pending" "$UPDATE/pending.new" "$UPDATE/served"
}

# Reads the note into PHASE, OLD, NEW, SCHEMA, STARTED, PORT and SNAP. False when the note is
# empty or not whole: PHASE is then `unknown`, and the rest is what this Mac itself still shows.
read_journal() {
  local port file
  PHASE=$(journal_value phase)
  OLD=$(journal_value from)
  NEW=$(journal_value to)
  SCHEMA=$(journal_value schema)
  STARTED=$(journal_value started)
  port=$(journal_value port)
  if [ "$(journal_value end)" = yes ] && [ -n "$OLD" ] && [ -n "$NEW" ] && [ -n "$STARTED" ]; then
    case "$port" in
      '' | *[!0-9]*) ;;
      *) PORT=$port ;;
    esac
    SNAP="$LIBRARY/backups/before-update-$OLD.db"
    case "$PHASE" in
      stop | backup | start | back) return 0 ;;
    esac
  fi
  PHASE=unknown
  # This script came with the new version, and the link still leads to the old one.
  OLD=$(version_in_use) || OLD=''
  NEW=$MUSE_VERSION
  STARTED=$(date -u +%Y-%m-%d-%H%M%S)
  port=$(sed -n 's/^PORT=//p' "$ROOT/current/launch.sh" 2>/dev/null | head -n 1)
  case "$port" in
    '' | *[!0-9]*) ;;
    *) PORT=$port ;;
  esac
  # There is one copy at most: each switch removes those before it. Its schema version is the
  # one that the old version reads.
  SNAP="$LIBRARY/backups/before-update-$OLD.db"
  for file in "$LIBRARY"/backups/before-update-*.db; do
    [ ! -f "$file" ] || SNAP=$file
  done
  SCHEMA=$(schema_of "$SNAP") || SCHEMA=''
  # With no database in its place, the newest one that lies aside is the one of this way back.
  # The name of its folder says which version left it, and when the switch began.
  if [ ! -f "$DB" ]; then
    file=$(newest_aside)
    case "$file" in
      ?*-????-??-??-??????)
        STARTED=${file:$((${#file} - 17))}
        NEW=${file%-"$STARTED"}
        ;;
    esac
  fi
  return 1
}

# The newest folder of a database that lies aside, as "<version>-<when>". Empty with none.
newest_aside() {
  local dir
  dir=$(ls -1td "$LIBRARY"/backups/after-update-*/ 2>/dev/null | head -n 1)
  dir=${dir%/}
  printf '%s' "${dir##*/after-update-}"
}

# For the tests: a power cut at one step. The script dies there, as it would. Or it stands still
# there for a moment.
cut() {
  [ "${MUSE_TEST_CUT:-}" != "$1" ] || kill -KILL $$
  [ "${MUSE_TEST_PAUSE:-}" != "$1" ] || sleep 3
}

# The schema version of a database, or nothing when it cannot be read. A file that is not there
# is not made.
schema_of() {
  local found
  [ -f "$1" ] || return 1
  found=$(sqlite3 "$1" 'PRAGMA user_version;' 2>/dev/null) || return 1
  case "$found" in
    '' | *[!0-9]*) return 1 ;;
  esac
  printf '%s' "$found"
}

# Copies the database before the new version opens it, with what its write-ahead log holds.
# The old Muse has ended, so nothing writes to it. The copy of the update before goes.
snapshot() {
  local quoted
  SCHEMA=''
  [ -f "$DB" ] || return 0
  SCHEMA=$(schema_of "$DB") || return 1
  mkdir -p "$LIBRARY/backups" || return 1
  rm -f "$LIBRARY"/backups/before-update-*.db "$LIBRARY"/backups/before-update-*.db.new
  quoted=$(printf '%s' "$SNAP.new" | sed "s/'/''/g")
  sqlite3 "$DB" "VACUUM INTO '$quoted';" >/dev/null 2>&1 || {
    rm -f "$SNAP.new"
    return 1
  }
  flush "$SNAP.new"
  mv -f "$SNAP.new" "$SNAP" && flush "$LIBRARY/backups"
}

# The backup that the new version made itself before its first migration (server/backup.ts):
# the newest one of the old schema version that was made after the switch began.
own_backup() {
  local file stamp found=''
  for file in "$LIBRARY"/backups/muse-"$SCHEMA"-*.db; do
    [ -f "$file" ] || continue
    stamp=${file##*/muse-"$SCHEMA"-}
    stamp=${stamp:0:17}
    [ "$stamp" \< "$STARTED" ] || found=$file
  done
  [ -n "$found" ] && printf '%s' "$found"
}

# Gives the old version a database it can read. One that the new version did not migrate stays
# as it is: the old version reads it, and no work is lost. One that it did migrate is moved to
# the backups folder, with its write-ahead log, and never deleted. The copy from before the
# switch takes its place. Every step can run again after a power cut. ASIDE is set when a newer
# database lies aside at the end.
restore_database() {
  local now aside file backup
  ASIDE=''
  [ -n "$SCHEMA" ] || return 0
  aside="$LIBRARY/backups/after-update-$NEW-$STARTED"
  if [ -f "$DB" ]; then
    # The new version has ended. This folds its write-ahead log into the one file.
    sqlite3 "$DB" 'PRAGMA wal_checkpoint(TRUNCATE);' >/dev/null 2>&1
    now=$(schema_of "$DB") || now=unknown
    if [ "$now" = "$SCHEMA" ]; then
      # Nothing to put back, or it was done before a cut.
      [ ! -f "$aside/muse.db" ] || ASIDE=1
      return 0
    fi
    # With nothing to put in its place, the newer database stays where it is.
    [ -f "$SNAP" ] || own_backup >/dev/null || return 1
    mkdir -p "$aside" || return 1
    for file in muse.db-wal muse.db-shm muse.db; do
      [ ! -e "$LIBRARY/$file" ] || mv -f "$LIBRARY/$file" "$aside/$file" || return 1
    done
    flush "$aside" "$LIBRARY/backups" "$LIBRARY"
    cut moved
  fi
  if [ -f "$SNAP" ]; then
    mv -f "$SNAP" "$DB"
  else
    backup=$(own_backup) && cp "$backup" "$DB.new" && flush "$DB.new" && mv -f "$DB.new" "$DB"
  fi
  if [ -f "$DB" ]; then
    flush "$LIBRARY"
    [ ! -f "$aside/muse.db" ] || ASIDE=1
    return 0
  fi
  # Nothing could take its place. The newer database goes back where it was, so that no start
  # of Muse finds the place empty and makes a new library there.
  for file in muse.db muse.db-wal muse.db-shm; do
    [ ! -e "$aside/$file" ] || mv -f "$aside/$file" "$LIBRARY/$file"
  done
  return 1
}

# Puts the newest database that lies aside back in its place. For a library that lost its
# database in a way back that nobody can finish: no copy is there, or the note is not whole.
# True when nothing lies aside.
reclaim_database() {
  local file dir
  dir=$(newest_aside)
  [ -n "$dir" ] || return 0
  dir="$LIBRARY/backups/after-update-$dir"
  for file in muse.db muse.db-wal muse.db-shm; do
    [ ! -e "$dir/$file" ] || mv -f "$dir/$file" "$LIBRARY/$file" || return 1
  done
  flush "$LIBRARY"
}

# The database part of a way back that was cut off, without the rest of it: for an uninstall or
# an install, which take the note away. No Muse runs. True when the library is in its place.
settle_library() {
  ASIDE=''
  [ -e "$UPDATE/pending" ] || return 0
  read_journal
  # Only a way back moves the database, so in any other phase it is where it belongs.
  [ "$PHASE" = back ] || [ ! -f "$DB" ] || return 0
  restore_database
  [ ! -f "$DB" ] || return 0
  reclaim_database
}

# What a friend must know when a newer database lies aside.
aside_words() {
  printf '%s' "Anything you did in Muse $NEW is not in them. It is kept on this Mac, and nothing was deleted. If you miss something, tell the person who gave you Muse."
}

# Ends another run of this script, for an uninstall. In the middle of a way back the library may
# lie aside, so that part is left to finish. The script is made to stand still before the look
# at its note, so it cannot begin the way back between the look and the kill. False when the
# way back does not end.
end_update() {
  local pid tries=0
  while lock_held; do
    pid=$(cat "$UPDATE/lock" 2>/dev/null)
    kill -STOP "$pid" 2>/dev/null
    if [ "$(journal_value phase)" != back ]; then
      kill -KILL "$pid" 2>/dev/null
      return 0
    fi
    kill -CONT "$pid" 2>/dev/null
    [ "$tries" -lt 600 ] || return 1
    sleep 0.5
    tries=$((tries + 1))
  done
}

# end_muse <half seconds>. Waits that long for this copy of Muse to end by itself. Then it ends
# it as Ctrl-C would, and at last for good.
end_muse() {
  local pid
  wait_for_end server "$1" && return 0
  for pid in $(processes server); do
    kill -TERM "$pid" 2>/dev/null
  done
  wait_for_end server 40 && return 0
  for pid in $(processes server); do
    kill -KILL "$pid" 2>/dev/null
  done
  wait_for_end server 20
}

# start_version <version> <seconds>. Starts a version with its own launcher, which waits until
# the server answers, for that long at most while the server still runs.
start_version() {
  [ -f "$ROOT/versions/$1/launch.sh" ] || return 1
  MUSE_NO_BROWSER=1 MUSE_START_WAIT="$2" /bin/bash "$ROOT/versions/$1/launch.sh" >/dev/null 2>&1
}

# True when the Muse that answers on the port is this install's, and runs version $1.
runs_now() {
  local listener
  listener=$(lsof -nP -iTCP:"$PORT" -sTCP:LISTEN -t 2>/dev/null | head -n 1)
  [ -n "$listener" ] || return 1
  processes server | grep -qx "$listener" || return 1
  case "$(LC_ALL=en_US.UTF-8 ps -p "$listener" -o command= 2>/dev/null)" in
    *"/versions/$1/bin/bun main.js"*) ;;
    *) return 1 ;;
  esac
  curl -fs -m 5 -o /dev/null "http://127.0.0.1:$PORT/api/health"
}

# True when the new version has served: the friend may have worked in it.
has_served() {
  [ -n "$NEW" ] && [ "$(cat "$UPDATE/served" 2>/dev/null)" = "$NEW" ]
}

# True when a program that is not this Muse has the port. No version can start then, and that
# says nothing about the version.
port_is_taken() {
  local listener
  listener=$(lsof -nP -iTCP:"$PORT" -sTCP:LISTEN -t 2>/dev/null | head -n 1)
  [ -n "$listener" ] && ! processes server | grep -qx "$listener"
}

# The new version is the one in use from now on. The link is on the disk before the note goes.
go_forward() {
  point_current "$NEW" || return 1
  flush "$ROOT"
  cut switched
  drop_journal
  write_result yes "Muse $NEW is installed."
}

# Goes back to the old version: the new one ends, the database is put back, and the old Muse
# starts. The page of the old Muse then shows the words.
roll_back() {
  local words went
  say "Going back to Muse $OLD."
  end_muse 0
  # From here on a cut is followed by the rest of the way back, never by the new version.
  journal back
  cut back
  went="The update to Muse $NEW did not work, so Muse went back to version $OLD."
  if ! restore_database; then
    words="The update to Muse $NEW did not work, and Muse could not go back by itself. Nothing was deleted. Tell the person who gave you Muse."
  elif [ -n "$ASIDE" ] && { has_served || [ -n "$RESUMED" ]; }; then
    words="$went Your songs are as they were before the update. $(aside_words)"
  elif has_served; then
    words="$went Your songs are here, with all that you did. You can try again later. If it fails again, tell the person who gave you Muse."
  else
    words="$went Your songs are as they were before the update. You can try again later. If it fails again, tell the person who gave you Muse."
  fi
  cut restored
  # A Muse that finds no database makes a new, empty library. With the database gone, none
  # starts, and the note stays.
  if [ -n "$SCHEMA" ] && [ ! -f "$DB" ]; then
    write_result no "$words"
    return 1
  fi
  point_current "$OLD"
  flush "$ROOT"
  # From here on the old version and its database are whole, so the note can go.
  drop_journal
  write_result no "$words"
  start_version "$OLD" 120
}

# give_up [words]. The switch has changed nothing yet. The old Muse asked for the switch and
# has closed, so it starts again.
give_up() {
  say "The switch did not start."
  end_muse 120
  drop_journal
  write_result no "${1:-The update to Muse $NEW could not start, and nothing was changed. You can try again later.}"
  [ -z "$OLD" ] || start_version "$OLD" 120
  exit 1
}

# Starts the new version, a second time when it ends or does not answer the first time.
start_new_again() {
  local tries
  for tries in 1 2; do
    end_muse 0
    start_version "$NEW" "${MUSE_TEST_START_WAIT:-120}" && runs_now "$NEW" && return 0
  done
  return 1
}

# Reads the note of a switch that was cut off, and finishes or undoes it. The lock is held.
# When it cannot tell yet, it leaves the note, and the next click asks again.
recover() {
  RESUMED=1
  read_journal
  case "$PHASE" in
    back)
      roll_back
      return
      ;;
    stop | backup)
      # It was cut off before the new version ever started.
      drop_journal
      write_result no "The update to Muse $NEW was cut off before it changed anything. You can try again."
      return 0
      ;;
  esac
  # A way back that has begun, whatever the note says: the database lies aside.
  if [ ! -f "$DB" ] && [ -f "$SNAP" ]; then
    roll_back
    return
  fi
  [ -f "$DB" ] || reclaim_database || return 1
  if [ "$(version_in_use)" = "$NEW" ]; then
    # The link had moved: the switch was done.
    drop_journal
    write_result yes "Muse $NEW is installed."
    return 0
  fi
  # A new version that runs and answers has shown that it works. Its work is never taken back.
  if runs_now "$NEW"; then
    go_forward
    return
  fi
  if [ "$PHASE" = unknown ] && ! has_served && old_reads_library; then
    drop_journal
    write_result no "The update to Muse $NEW was cut off, so Muse $OLD is still the one in use. Your songs are safe. You can try again."
    return 0
  fi
  if has_served || [ "$PHASE" = unknown ]; then
    ! port_is_taken || return 0
    if start_new_again; then
      go_forward
      return
    fi
    if [ -z "$OLD" ] || { [ "$PHASE" = unknown ] && [ -z "$SCHEMA" ]; }; then
      # No copy of the library is there, so there is nothing to go back to.
      end_muse 0
      write_result no "The update to Muse $NEW did not work, and Muse could not go back by itself. Nothing was deleted. Tell the person who gave you Muse."
      return 1
    fi
  fi
  roll_back
}

# For a note that says nothing: true when the old version reads the library as it is. The copy
# from before the switch tells its schema version. With no copy, the old version is asked: it
# refuses a newer library and changes nothing.
old_reads_library() {
  [ -n "$OLD" ] || return 1
  if [ -n "$SCHEMA" ]; then
    [ "$(schema_of "$DB")" = "$SCHEMA" ]
    return
  fi
  end_muse 0
  start_version "$OLD" 120 && runs_now "$OLD"
}

# `resume`: Muse.app runs it before it starts Muse, when a note of a switch is there. The script
# that began the switch, or a second click on the icon, may still be at work: this waits for it.
update_resume() {
  local tries=0
  while [ -e "$UPDATE/pending" ]; do
    if take_lock; then
      trap drop_lock EXIT
      [ ! -e "$UPDATE/pending" ] || recover
      drop_lock
      return 0
    fi
    [ "$tries" -lt 3600 ] || return 0
    sleep 0.5
    tries=$((tries + 1))
  done
}

# `switch`: from the old version to this one. The old Muse starts it and closes.
update_switch() {
  # Another switch has the say.
  take_lock || exit 1
  trap drop_lock EXIT
  # A note that an older switch left is dealt with first.
  if [ -e "$UPDATE/pending" ]; then
    recover
    [ ! -e "$UPDATE/pending" ] || exit 1
  fi
  RESUMED=''
  NEW=$MUSE_VERSION
  OLD=$(version_in_use) || OLD=''
  SCHEMA=''
  STARTED=$(date -u +%Y-%m-%d-%H%M%S)
  SNAP="$LIBRARY/backups/before-update-$OLD.db"
  [ -n "$OLD" ] && [ "$OLD" != "$NEW" ] && [ -f "$ROOT/versions/$OLD/launch.sh" ] &&
    [ -f "$ROOT/versions/$NEW/.ready" ] || give_up

  journal stop || give_up
  cut stop
  say "Waiting for Muse $OLD to close."
  end_muse 120 || give_up
  journal backup || give_up
  snapshot ||
    give_up "The update to Muse $NEW could not make a copy of your library first, so nothing was changed. Make room on the disk, then try again."
  cut backup
  # An older proof says nothing about this start. The note's flush takes it off the disk too.
  rm -f "$UPDATE/served"
  journal start || give_up
  cut start
  say "Starting Muse $NEW."
  start_version "$NEW" "${MUSE_TEST_START_WAIT:-900}"
  cut started
  if runs_now "$NEW" || { has_served && start_new_again; }; then
    cut answered
    # The friend may work in it from now on. When the link does not move, the new version runs
    # on, and the next click on Muse.app tries again.
    go_forward || exit 1
    say "Muse $NEW runs."
    exit 0
  fi
  roll_back
  exit 1
}

# Removes the versions that are neither in use nor this one. The version before the one in use
# has stayed on the disk until this update.
remove_old_versions() {
  local dir
  for dir in "$ROOT"/versions/*; do
    [ -d "$dir" ] && [ ! -L "$dir" ] || continue
    case "${dir##*/}" in
      "$1" | "$MUSE_VERSION") continue ;;
    esac
    [ ! "$dir" -ef "$ROOT/current" ] || continue
    rm -rf "$dir"
  done
}

# Removes the pinned programs that no version on the disk names any more.
remove_old_tools() {
  local dir name link used
  for dir in "$ROOT"/tools/*-*; do
    [ -d "$dir" ] && [ ! -L "$dir" ] || continue
    name=${dir##*/}
    name=${name%%-*}
    used=''
    for link in "$ROOT"/versions/*/bin/"$name"; do
      [ ! "$link" -ef "$dir/$name" ] || used=1
    done
    [ -n "$used" ] || rm -rf "$dir"
  done
}

# `fetch`: puts this version beside the one in use. The Muse that runs is not touched.
update_fetch() {
  local in_use
  is_ours && in_use=$(version_in_use) ||
    fail "Muse is not installed as this update expects." \
      "Install Muse again, with the same line as the first time. Your songs stay."
  [ "$in_use" != "$MUSE_VERSION" ] || fail "Muse $MUSE_VERSION is the version in use already."
  [ ! -e "$UPDATE/pending" ] && ! lock_held ||
    fail "Another update is still going on." "Wait a few minutes, then $again."
  check_mac
  rm -rf "$WORK"
  mkdir -p "$WORK" || fail "Could not write to your home folder."
  trap 'rm -rf "$WORK"' EXIT
  # The oldest version goes first, to make room.
  remove_old_versions "$in_use"
  rm -f "$ROOT/versions/$MUSE_VERSION/.ready"
  get_tools
  get_muse beside
  remove_old_tools
  say "Muse $MUSE_VERSION is on this Mac."
}

# `prepare`: gets the stages of this version ready, with this version's own programs, in the
# environment its launcher gives it. A part that fails stops the update, unless the version in
# use could not get that part ready either.
update_prepare() {
  local dir="$ROOT/versions/$MUSE_VERSION"
  local script="$dir/scripts/prepare-stages.sh"
  local in_use parts part total n=0
  [ -f "$dir/dist/main.js" ] && [ -f "$script" ] ||
    fail "The new version is not on this Mac yet." "$AGAIN."
  in_use=$(version_in_use) || in_use=''
  rm -f "$dir/.ready"
  mkdir -p "$ROOT/logs" "$ROOT/cache" || fail "Could not write to your home folder."
  muse_env
  PATH="$dir/bin:/usr/bin:/bin:/usr/sbin:/sbin"
  export PATH
  parts=$(sh "$script" --parts 2>/dev/null) && [ -n "$parts" ] ||
    fail "The new version could not get ready." "$AGAIN."
  total=$(printf '%s\n' "$parts" | wc -l | tr -d ' ')
  for part in $parts; do
    n=$((n + 1))
    say "Getting Muse $MUSE_VERSION ready: part $n of $total."
    sh "$script" "$part" >>"$ROOT/logs/update.log" 2>&1 && continue
    [ -f "$ROOT/versions/$in_use/analysis/$part/.venv/.muse-prepared" ] || continue
    fail "Muse $MUSE_VERSION could not get ready to listen to songs." \
      "Check that this Mac is online, then $again."
  done
  : >"$dir/.ready" || fail "Could not write to your home folder."
  say "Muse $MUSE_VERSION is ready."
}

# For an install over an update that was cut off. The installer that began the update ends it.
# When that one is gone or could not, the library at least is put in its place. A way back is
# told here, for the install that follows takes the result away.
end_cut_off_update() {
  local words
  rm -f "$UPDATE/result"
  if [ -f "$UPDATE/install.sh" ]; then
    /bin/bash "$UPDATE/install.sh" resume >/dev/null 2>&1 </dev/null
  fi
  if [ -e "$UPDATE/pending" ]; then
    ! lock_held || fail "An update of Muse is still going on." "Wait a few minutes, then $again."
    stop_muse "Closing Muse for a moment."
    settle_library ||
      fail "Muse could not put your songs back after an update." "Tell the person who gave you Muse."
    [ -z "$ASIDE" ] || say "An update had not worked. $(aside_words)"
    return 0
  fi
  words=$(sed -n 's/^words=//p' "$UPDATE/result" 2>/dev/null | head -n 1)
  [ "$(sed -n 's/^ok=//p' "$UPDATE/result" 2>/dev/null)" != no ] || say "$words"
}

main() {
  set -u
  PATH=/usr/bin:/bin:/usr/sbin:/sbin
  export PATH
  umask 022
  NOT_DONE="The install of Muse did not finish."
  # What a message tells the friend to do next, at the start of a sentence and inside one.
  AGAIN="Run the line again"
  again="run the line again"
  CURL_SHOWS=--progress-bar
  UPDATING=''
  PHASE='' OLD='' NEW='' SCHEMA='' STARTED='' SNAP='' ASIDE='' RESUMED=''
  case "${1:-}" in
    uninstall) NOT_DONE="Muse was not removed." ;;
    fetch | prepare | switch | resume)
      NOT_DONE="Muse was not updated."
      AGAIN="Press Update now again"
      again="press Update now again"
      CURL_SHOWS=-sS
      UPDATING=1
      ;;
  esac
  # Every path starts with the home folder. Without a real one, nothing is touched.
  local home=''
  case "${HOME:-}" in
    /*) home=$(cd "$HOME" 2>/dev/null && pwd -P) ;;
  esac
  case "$home" in
    '' | / | //) fail "This Mac did not say where your home folder is." ;;
  esac
  [ "$(id -u)" != 0 ] || fail "Run the line as yourself, without sudo. Muse needs no password."
  ROOT="$HOME/Library/Application Support/Muse"
  UPDATE="$ROOT/update"
  LIBRARY="$HOME/Muse"
  DB="$LIBRARY/muse.db"
  PORT=${MUSE_PORT:-6900}
  case "${1:-}" in
    '' | fetch | prepare | switch | resume) ;;
    uninstall)
      uninstall
      return
      ;;
    *) fail "This line is not whole. Copy it again from the page of Muse." ;;
  esac
  case "$PORT" in
    '' | *[!0-9]*) fail "The port \"$PORT\" is not a number." ;;
  esac
  # A test of a release reads its files from a folder on this Mac.
  MUSE_BASE_URL=${MUSE_INSTALL_URL:-$MUSE_BASE_URL}
  WORK="$UPDATE/work"
  case "${1:-}" in
    fetch)
      update_fetch
      return
      ;;
    prepare)
      update_prepare
      return
      ;;
    switch)
      update_switch
      return
      ;;
    resume)
      update_resume
      return
      ;;
  esac
  WORK="$ROOT/.install"

  say "Installing Muse $MUSE_VERSION."
  check_mac
  claim_folder
  # An update that was cut off is finished or undone first, by the installer that began it.
  if [ -e "$UPDATE/pending" ]; then
    end_cut_off_update
  fi
  drop_journal
  rm -rf "$WORK"
  mkdir -p "$WORK" || fail "Could not write to your home folder."
  trap 'rm -rf "$WORK"' EXIT

  get_tools
  get_muse
  make_app
  # The switch: from now on the app starts this version.
  point_current "$MUSE_VERSION" || fail "Could not write to your home folder."
  # What an update before this install came to is over.
  rm -f "$UPDATE/result"

  say ""
  say "Muse $MUSE_VERSION is installed."
  say "To open it: press Command and Space, type Muse, and press Return."
  say "At its first start Muse downloads what it needs to listen to songs. The page shows how far it is."
  if [ "${MUSE_INSTALL_OPEN:-1}" != 0 ]; then
    # macOS remembers what kind of app was there before. This makes it look again.
    /System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister \
      -f "$HOME/Applications/Muse.app" >/dev/null 2>&1
    open "$HOME/Applications/Muse.app" 2>/dev/null ||
      say "Muse did not open by itself. Open it as the lines above say."
  fi
}

main "$@"
