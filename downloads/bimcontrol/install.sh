#!/bin/sh
# BIMControl installer for macOS and Linux.
#
#   curl -fsSL https://bimigrations.com/downloads/bimcontrol/install.sh | sh
#
# Finds Python 3.11 or newer (or installs one for you, with no administrator rights), installs
# BIMControl into a private environment, and starts it. Run it again any time: it updates to the
# latest version. Everything is kept in ~/.bimcontrol (the downloads' caches too) except the BIMControl app (in ~/Applications unless
# BIMCONTROL_APPS_DIR says otherwise), the app's log (~/Library/Logs/BIMControl) and the key BIMDash gives it when paired (the keychain).
# One more line outside it, only when you say yes to the question it asks (or BIMCONTROL_ADD_TO_PATH=yes): two lines in your shell's startup file
# (~/.zshrc, ~/.bashrc or ~/.bash_profile) that put the folder of the `bimcontrol` command on the PATH. It names the file; it never edits one without asking.
#
# Run as a file it can also install without the website:
#   sh install.sh             from the folder a zip unpacks to (beside latest.txt and its wheel):
#                             installs that wheel and fetches nothing from bimigrations.com
#   sh packaging/install.sh   from a checkout of the repository: installs that checkout
# Under `curl | sh` there is no file beside it, so customers never take either path.
#
# Settings (all optional, mostly for testing and support):
#   BIMCONTROL_SOURCE         install from this checkout (found on its own when run from one)
#   BIMCONTROL_BASE           where latest.txt and the wheel are downloaded from
#   BIMCONTROL_HOME           install folder (default ~/.bimcontrol; the same folder holds the app's data: the command and the
#                             Mac app this installer writes start BIMControl with BIMCONTROL_HOME set to it). A folder that holds other
#                             files and no install of ours is not written into; an update of a Mac app installed with a folder must name it again
#   BIMCONTROL_CHECK=1        install, run the self-test (`ui --check`), do not open the app
#   BIMCONTROL_FORCE_UV=1     ignore any Python already on the machine
#   BIMCONTROL_UV_INSTALLER   where the Python installer (uv) is fetched from if one is needed
#   BIMCONTROL_NO_LAUNCH=1    install only
#   BIMCONTROL_APPS_DIR       macOS: where "BIMControl.app" is created (default ~/Applications)
#   BIMCONTROL_NO_APP=1       macOS: skip creating the app
#   BIMCONTROL_ADD_TO_PATH    yes: add the command's folder to the PATH in your shell's startup file without asking; no: never (and do not ask).
#                             Not set: asked on the terminal, when there is one (a no is kept, and an update does not ask again; no answer at all, Ctrl-D or two typos, is asked again next run);
#                             with none, the line to add is printed

# Everything lives in main() so a truncated download runs nothing at all.
main() {
  set -eu
  BASE="${BIMCONTROL_BASE:-https://bimigrations.com/downloads/bimcontrol}"
  HOME_DIR="${BIMCONTROL_HOME:-$HOME/.bimcontrol}"
  APPS_DIR="${BIMCONTROL_APPS_DIR:-$HOME/Applications}"
  UV_INSTALLER="${BIMCONTROL_UV_INSTALLER:-https://astral.sh/uv/install.sh}"
  EXTRAS="ui,powerbi,domo,warehouse,export"   # what packaging/start.py installs too
  OS="$(uname -s)"
  TMP="$(mktemp -d)"
  mkdir -p "$HOME_DIR"
  HOME_DIR="$(CDPATH= cd -- "$HOME_DIR" && pwd)"   # absolute: the command written below must work from any folder (CDPATH would print the folder twice)
  VENV="$HOME_DIR/venv"
  # pip and uv keep what they download in the user's own cache folders (~/Library/Caches, ~/.cache) unless told: here it goes
  # into the folder of this install, so "delete .bimcontrol" removes it too. A customer's own PIP_CACHE_DIR / UV_CACHE_DIR in the environment is kept
  # (a `cache-dir` in a pip.conf or uv.toml is not: the variable wins over the file).
  export PIP_CACHE_DIR="${PIP_CACHE_DIR:-$HOME_DIR/cache/pip}" UV_CACHE_DIR="${UV_CACHE_DIR:-$HOME_DIR/cache/uv}"
  LOG="$HOME_DIR/install.log"   # everything the steps print, kept for support; the last run only (made below, once the folder is known to be ours to write in)

  say() { printf '%s\n' "$*"; }
  step() { printf '\n== %s\n' "$*"; }
  have() { command -v "$1" >/dev/null 2>&1; }
  q() { printf "'%s'" "$(printf '%s' "$1" | sed "s/'/'\\\\''/g")"; }   # $1 as one word for a shell: a folder with a space or a quote in its name is pasted whole
  cleanup() { rm -rf "$TMP"; }
  trap cleanup EXIT
  die() { printf '\nBIMControl cannot be installed: %s\n\n' "$*" >&2; exit 1; }
  # run "what is happening" command args...   Output goes to the log; on failure its tail is shown.
  run() {
    msg="$1"; shift
    say "   ... $msg"
    printf '\n>>> %s\n' "$msg" >>"$LOG"
    if "$@" </dev/null >>"$LOG" 2>&1; then return 0; fi
    printf '\n--- last lines of %s ---\n' "$LOG" >&2
    tail -n 15 "$LOG" >&2
    return 1
  }

  # What this installer, or the app, made is recognised by what it left, never by a name alone: a file `-f` finds may be a link to anything.
  regular() { [ -f "$1" ] && [ ! -L "$1" ]; }
  VENV_MARK="environment made by the BIMControl installer"
  marked() { regular "$1" && [ "$(head -n 1 "$1" 2>/dev/null)" = "$VENV_MARK" ]; }
  # The environment is ours when the installer marked it, or an install of ours stamped it (this installer: "<version>|<extras>"; start.py: the wheel's file name).
  made_here() {
    marked "$VENV/.bimcontrol-venv" \
      || { regular "$VENV/.installed-version" && grep -q '|' "$VENV/.installed-version"; } \
      || { regular "$VENV/.installed-wheel" && grep -q '\.whl' "$VENV/.installed-wheel"; }
  }
  LOG_HEAD="BIMControl installer log"
  made_here_home() {  # a folder with an install of ours (even one that stopped early: its log is the first thing written), or BIMControl's own data (the app made it)
    made_here || marked_log || regular "$HOME_DIR/control.db" || { regular "$HOME_DIR/bin/bimcontrol" && grep -q '^# Starts BIMControl' "$HOME_DIR/bin/bimcontrol"; }
  }
  marked_log() { regular "$LOG" && [ "$(head -n 1 "$LOG" 2>/dev/null)" = "$LOG_HEAD" ]; }
  has_files() { [ -n "$(ls -A "$1" 2>/dev/null)" ]; }

  # A folder the customer chose that holds something else (a project, say) is not written into: the launcher, the log and the environment go through names that may already be theirs.
  if [ -n "${BIMCONTROL_HOME:-}" ] && has_files "$HOME_DIR" && ! made_here_home; then
    die "$HOME_DIR already holds other files and no install of BIMControl, so nothing was written there. Choose a new or empty folder with BIMCONTROL_HOME."
  fi
  # An update must not move the Mac app to another data folder: its launcher carries the folder it was installed with, and a re-run that does not name one would rebuild it without.
  if [ "$OS" = "Darwin" ] && [ "${BIMCONTROL_NO_APP:-}" != "1" ] && [ -z "${BIMCONTROL_HOME:-}" ]; then
    OLD_HOME="$(sed -n 's/^export BIMCONTROL_HOME=//p' "$APPS_DIR/BIMControl.app/Contents/MacOS/launch" 2>/dev/null | head -n 1 || true)"
    if [ -n "$OLD_HOME" ]; then
      die "the BIMControl app in $APPS_DIR was installed with the data folder $OLD_HOME, and this run names none. To update it, run again with BIMCONTROL_HOME=$OLD_HOME; to move the app to the default folder, run with BIMCONTROL_HOME=$(q "$HOME/.bimcontrol")."
    fi
  fi
  rm -f "$LOG"; printf '%s\n' "$LOG_HEAD" >"$LOG"

  say ""
  say "BIMControl  (BI Migrations)"
  say "Migrates dashboards, data and logic to Power BI / Fabric, and checks the numbers match."
  have curl || die "curl is needed and was not found."

  # --- where the app comes from ----------------------------------------------------
  # A checkout: `sh packaging/install.sh` finds the repository around itself ($0 is `sh` under
  # `curl | sh`, so that never matches); BIMCONTROL_SOURCE names one explicitly.
  SRC="${BIMCONTROL_SOURCE:-}"
  FOLDER=""
  case "$0" in
    *install.sh)
      d="$(CDPATH= cd -- "$(dirname "$0")" 2>/dev/null && pwd || true)"
      if [ -z "$SRC" ] && [ -n "$d" ] && [ -f "$d/start.py" ] && [ -f "$d/../pyproject.toml" ] && [ -d "$d/../src/bimcontrol" ]; then SRC="$d/.."; fi
      # A folder: the zip a customer is sent unpacks to install.sh beside latest.txt and its wheel.
      if [ -z "$SRC" ] && [ -n "$d" ] && [ -f "$d/latest.txt" ]; then
        w="$(sed -n 's/^wheel=//p' "$d/latest.txt" | head -n 1)"
        if [ -n "$w" ] && [ -f "$d/$w" ]; then FOLDER="$d"; fi
      fi ;;
  esac
  if [ -n "$SRC" ]; then
    { [ -f "$SRC/pyproject.toml" ] && [ -d "$SRC/src/bimcontrol" ]; } || die "BIMCONTROL_SOURCE is not a checkout of BIMControl: $SRC"
    SRC="$(CDPATH= cd -- "$SRC" && pwd)"
  fi

  field() { sed -n "s/^$1=//p" "$TMP/latest.txt" | tr -d '\r' | head -n 1; }
  WHEEL=""; SHA=""
  if [ -n "$SRC" ]; then
    VERSION="$(sed -n 's/^version *= *"\([^"]*\)".*/\1/p' "$SRC/pyproject.toml" | head -n 1)"
    say "Installing from the checkout $SRC"
  elif [ -n "$FOLDER" ]; then
    cp "$FOLDER/latest.txt" "$TMP/latest.txt"
    VERSION="$(field version)"; WHEEL="$(field wheel)"; SHA="$(field sha256)"
    [ -n "$VERSION" ] && [ -n "$SHA" ] || die "The version information in $FOLDER/latest.txt is incomplete."
    say "Installing from the folder $FOLDER (version ${VERSION%%+*})"
  else
    curl -fsSL "$BASE/latest.txt" -o "$TMP/latest.txt" || die "Could not reach $BASE/latest.txt. Check your internet connection."
    VERSION="$(field version)"; WHEEL="$(field wheel)"; SHA="$(field sha256)"
    [ -n "$VERSION" ] && [ -n "$WHEEL" ] && [ -n "$SHA" ] || die "The version information at $BASE/latest.txt is incomplete."
    say "Latest version: ${VERSION%%+*}"
  fi

  # --- Python 3.11 or newer --------------------------------------------------------
  step "Python"
  usable() {  # $1 = interpreter: new enough, and can make a venv with pip
    "$1" -c 'import sys, venv, ensurepip; sys.exit(0 if sys.version_info >= (3, 11) else 1)' >/dev/null 2>&1
  }
  pyver() { "$1" -c 'import sys; print("%d.%d.%d" % sys.version_info[:3])'; }
  PY=""
  if [ "${BIMCONTROL_FORCE_UV:-}" != "1" ]; then
    for name in python3.14 python3.13 python3.12 python3.11 python3; do
      p="$(command -v "$name" 2>/dev/null || true)"
      [ -n "$p" ] || continue
      # macOS's /usr/bin/python3 is a stub that pops up the developer tools installer.
      [ "$OS" = "Darwin" ] && [ "$p" = "/usr/bin/python3" ] && continue
      if usable "$p"; then PY="$p"; break; fi
    done
  fi
  if [ -n "$PY" ]; then
    say "   Python $(pyver "$PY") found at $PY"
  else
    say "   There is no Python 3.11 or newer here, so one is being set up inside $HOME_DIR."
    say "   Nothing else on this computer is changed."
    get_python() {
      # uv puts the Python in UV_PYTHON_INSTALL_DIR and, unless told not to, a link to it in ~/.local/bin (UV_PYTHON_INSTALL_BIN=0; UV_PYTHON_BIN_DIR is the same
      # for a uv that does not know that): a link nobody removes, to a Python that "delete .bimcontrol" deletes.
      export UV_PYTHON_INSTALL_DIR="$HOME_DIR/python" UV_PYTHON_INSTALL_BIN=0 UV_PYTHON_BIN_DIR="$HOME_DIR/uv/bin"
      # A re-run on a computer that has no Python of its own: the one the first run set up still works, so nothing is fetched (this works offline).
      if [ -x "$HOME_DIR/uv/uv" ] && "$HOME_DIR/uv/uv" python find 3.12 >"$TMP/py" 2>/dev/null && usable "$(cat "$TMP/py")"; then return 0; fi
      curl -fsSL "$UV_INSTALLER" -o "$TMP/uv-install.sh" || return 1
      UV_UNMANAGED_INSTALL="$HOME_DIR/uv" sh "$TMP/uv-install.sh" || return 1
      "$HOME_DIR/uv/uv" python install 3.12 || return 1
      "$HOME_DIR/uv/uv" python find 3.12 >"$TMP/py"
    }
    run "Installing Python 3.12 (a few minutes, no administrator rights needed)" get_python || die "Could not install Python 3.12. The details are in $LOG."
    PY="$(cat "$TMP/py")"
    usable "$PY" || die "The Python that was installed ($PY) does not work."
    say "   Python $(pyver "$PY") installed in $HOME_DIR/python"
  fi

  # --- BIMControl itself -----------------------------------------------------------
  step "BIMControl"
  # An environment an interrupted run left (no pip, a Python that no longer runs or is too old) is made again, not trusted: `usable` alone passes a venv made without pip,
  # because `venv` and `ensurepip` are modules of the standard library whether or not the venv has pip.
  venv_works() { [ -x "$VENV/bin/python" ] && usable "$VENV/bin/python" && "$VENV/bin/python" -m pip --version >/dev/null 2>&1; }
  # A `venv` that is there and is not ours, working or not (a customer's own, made by `uv venv` or with packages they need), is left exactly as it is: nothing is installed into it,
  # deleted from it or made in it. An empty folder is ours to fill; an environment of ours that does not work is made again.
  if { [ -e "$VENV" ] || [ -L "$VENV" ]; } && { [ -L "$VENV" ] || has_files "$VENV" || [ ! -d "$VENV" ]; }; then
    { [ ! -L "$VENV" ] && made_here; } || die "$VENV exists and was not made by this installer, so it was left alone. Move it, or choose another folder with BIMCONTROL_HOME."
    venv_works || rm -rf "$VENV"
  fi
  if [ ! -x "$VENV/bin/python" ]; then
    # The marker goes in before the environment is made: a run interrupted while it is made is then recognised as ours and repaired by the next one.
    if [ ! -e "$VENV" ] || ! has_files "$VENV"; then mkdir -p "$VENV" && printf '%s\n' "$VENV_MARK" >"$VENV/.bimcontrol-venv"; fi
    run "Creating a private environment in $VENV" "$PY" -m venv "$VENV" || die "Could not create a Python environment in $VENV. The details are in $LOG."
  fi
  # start.py writes .installed-wheel (the wheel's file name); this installer writes .installed-version.
  # Running one after the other is harmless: the other's stamp simply does not match and pip reinstalls.
  STAMP="$VERSION|$EXTRAS"
  stamp() { rm -f "$VENV/.installed-version"; printf '%s\n' "$1" >"$VENV/.installed-version"; }   # (removed first: written through a link, the file it points at would hold the stamp)
  if [ -n "$SRC" ]; then
    # A checkout changes without its version changing, so it is always reinstalled.
    run "Installing BIMControl from the checkout (a few minutes the first time)" \
      "$VENV/bin/python" -m pip install --quiet --disable-pip-version-check --upgrade "$SRC[$EXTRAS]" \
      || die "Installing from the checkout failed. The details are in $LOG."
    stamp "checkout|$EXTRAS"
  elif [ "$(cat "$VENV/.installed-version" 2>/dev/null || true)" != "$STAMP" ]; then
    if [ -n "$FOLDER" ]; then
      cp "$FOLDER/$WHEEL" "$TMP/$WHEEL" || die "Could not read $FOLDER/$WHEEL."
    else
      run "Downloading BIMControl ${VERSION%%+*}" curl -fsSL "$BASE/$WHEEL" -o "$TMP/$WHEEL" || die "Could not download $BASE/$WHEEL."
    fi
    if have sha256sum; then GOT="$(sha256sum "$TMP/$WHEEL" | cut -d' ' -f1)"; else GOT="$(shasum -a 256 "$TMP/$WHEEL" | cut -d' ' -f1)"; fi
    [ "$GOT" = "$SHA" ] || die "The file is corrupt (checksum mismatch). Download it again."
    say "   The download matches its checksum (this catches a damaged file; it does not say who published it)"
    run "Installing BIMControl ${VERSION%%+*} and its libraries (a few minutes the first time)" \
      "$VENV/bin/python" -m pip install --quiet --disable-pip-version-check --upgrade "$TMP/$WHEEL[$EXTRAS]" \
      || die "Installing the app's libraries failed. The details are in $LOG."
    stamp "$STAMP"
  else
    say "   BIMControl ${VERSION%%+*} is already installed"
  fi

  # A folder chosen now is not the one an earlier install without a choice kept its migrations in: say where the old ones are.
  if [ -n "${BIMCONTROL_HOME:-}" ] && [ "$HOME_DIR" != "$HOME/.bimcontrol" ] && [ -f "$HOME/.bimcontrol/control.db" ]; then
    say "   Note: an earlier BIMControl on this computer kept its migrations in $HOME/.bimcontrol. This one keeps them in $HOME_DIR (empty at first); copy the old folder's contents over to carry the earlier migrations on."
  fi

  # A command for next time.
  # A folder chosen with BIMCONTROL_HOME goes into it: the app keeps its data where that variable says (~/.bimcontrol otherwise), so without it
  # the app would start in the default folder while this installer said "Your migrations are kept in <the folder you chose>".
  mkdir -p "$HOME_DIR/bin"
  rm -f "$HOME_DIR/bin/bimcontrol"   # (written through a link, the file it points at would be the launcher)
  {
    printf '%s\n' '#!/bin/sh' '# Starts BIMControl. Re-run the installer to update it.'
    [ -z "${BIMCONTROL_HOME:-}" ] || printf 'BIMCONTROL_HOME=%s; export BIMCONTROL_HOME\n' "$(q "$HOME_DIR")"
    printf '%s\n' 'if [ $# -eq 0 ]; then set -- ui; fi'
    printf 'exec %s -m bimcontrol "$@"\n' "$(q "$VENV/bin/python")"
  } >"$HOME_DIR/bin/bimcontrol"
  chmod +x "$HOME_DIR/bin/bimcontrol"

  if [ "$OS" = "Darwin" ] && [ "${BIMCONTROL_NO_APP:-}" != "1" ]; then
    # Created here from the Python just installed, never downloaded: a file a browser fetches carries
    # macOS's quarantine flag and, being unsigned, is then refused, whereas one assembled by this script
    # is an ordinary local file. A thin view over the environment above; see src/bimcontrol/macos_app.py.
    set -- mac-app --dest "$APPS_DIR"
    [ -z "${BIMCONTROL_HOME:-}" ] || set -- "$@" --home "$HOME_DIR"          # (the app's launcher carries a chosen folder as the command above does)
    if run "Adding the BIMControl app to $APPS_DIR" "$VENV/bin/python" -m bimcontrol "$@"; then
      say "   BIMControl app added in $APPS_DIR (its own Dock icon and name)"
    else
      say "   The BIMControl app could not be created. It still starts with $(q "$HOME_DIR/bin/bimcontrol")"
    fi
  fi

  # --- the command on the PATH -----------------------------------------------------
  # `bimcontrol` is typed in a terminal by the steps the docs and the messages name (warehouse, domo --login, resume), so it has to be a command. The folder goes onto the PATH
  # in the customer's own shell startup file, never without asking and never without saying which file: a question on the terminal (not on stdin, which under `curl | sh` is
  # this script), asked until it is answered yes or no (a no is kept); no terminal, or a shell this installer does not know, and the line to add is printed instead. BIMCONTROL_ADD_TO_PATH=yes|no answers for a script.
  BIN_DIR="$HOME_DIR/bin"
  PATH_MARK="# BIMControl: the command that starts it (put here by its installer; delete these two lines to undo)"
  PATH_LINE="export PATH=$(q "$BIN_DIR"):\"\$PATH\""
  profile_for() {  # the startup file of the shell the customer runs ($SHELL), or nothing for a shell whose syntax is not known here
    case "${SHELL:-}" in
      */zsh|zsh)
        ZD="${ZDOTDIR:-}"
        if [ -z "$ZD" ]; then   # (zsh may set ZDOTDIR in ~/.zshenv without exporting it, which no child sees: ask zsh, which reads that file for every command it runs)
          ZD="$("$SHELL" -c 'print -r -- ${ZDOTDIR:-$HOME}' 2>/dev/null </dev/null | tail -n 1)" || ZD=""
          [ -d "$ZD" ] || ZD="$HOME"
        fi
        printf '%s\n' "$ZD/.zshrc" ;;
      */bash|bash)
        if [ "$OS" != "Darwin" ]; then printf '%s\n' "$HOME/.bashrc"; return 0; fi
        for f in .bash_profile .bash_login .profile; do   # (Terminal on a Mac starts a login shell, which reads the first of these that exists)
          if [ -e "$HOME/$f" ]; then printf '%s\n' "$HOME/$f"; return 0; fi
        done
        printf '%s\n' "$HOME/.bash_profile" ;;
    esac
  }
  PATH_STATE=""   # on = typing it works now; profile = it will in a new terminal window; none = the customer was told what to add
  case ":$PATH:" in
    *":$BIN_DIR:"*) PATH_STATE=on ;;
    *)
      PROFILE="$(profile_for)"
      if [ -n "$PROFILE" ] && [ -f "$PROFILE" ] && grep -qxF -- "$PATH_LINE" "$PROFILE" 2>/dev/null; then   # (the whole line: a copy of it commented out is not the command on the PATH)
        PATH_STATE=profile
        say "   $PROFILE already puts the BIMControl command on the PATH."
      else
        ANSWER="$(printf '%s' "${BIMCONTROL_ADD_TO_PATH:-}" | tr 'A-Z' 'a-z')"
        case "$ANSWER" in
          ""|yes|no) ;;
          y|true|1|on) ANSWER=yes ;;
          n|false|0|off) ANSWER=no ;;
          *) say "   BIMCONTROL_ADD_TO_PATH=${BIMCONTROL_ADD_TO_PATH} is not yes or no, so it is ignored."; ANSWER="" ;;
        esac
        if [ -z "$ANSWER" ] && [ -n "$PROFILE" ] && [ ! -e "$HOME_DIR/.path-declined" ] && ( : </dev/tty ) 2>/dev/null; then
          TRIES=0
          while [ -z "$ANSWER" ] && [ "$TRIES" -lt 2 ]; do
            TRIES=$((TRIES + 1))
            printf '\nTo start BIMControl by typing  bimcontrol  in a terminal, two lines are added to %s\n(the file your shell reads when it starts). Add them? [Y/n] ' "$PROFILE" >/dev/tty
            REPLY=""
            if ! read -r REPLY </dev/tty; then ANSWER=later; break; fi   # (the end of the input, Ctrl-D: not an answer)
            case "$REPLY" in
              ""|[Yy]|[Yy][Ee][Ss]) ANSWER=yes ;;
              [Nn]|[Nn][Oo]) ANSWER=no; : >"$HOME_DIR/.path-declined" ;;   # (a no is asked once: an update does not ask again)
              *) if [ "$TRIES" -lt 2 ]; then printf 'Please answer yes or no.\n' >/dev/tty; fi ;;
            esac
          done
          if [ -z "$ANSWER" ] || [ "$ANSWER" = "later" ]; then
            ANSWER=later
            say "   Not changed: there was no answer. The installer asks again next time."
          fi
        fi
        if [ "$ANSWER" = "yes" ] && [ -n "$PROFILE" ]; then
          if { printf '\n%s\n%s\n' "$PATH_MARK" "$PATH_LINE" >>"$PROFILE"; } 2>/dev/null; then   # (the group: a shell reports a redirection it cannot open before a `2>` on the same command takes effect)
            PATH_STATE=profile
            rm -f "$HOME_DIR/.path-declined"
            say "   Added two lines to $PROFILE so that a new terminal window finds  bimcontrol (to undo it, delete those two lines)"
            if [ "$OS" != "Darwin" ]; then   # (a login shell, ssh or WSL, reads the first of these that exists, not .bashrc: unless it names .bashrc the command is not there)
              case "${SHELL:-}" in
                */bash|bash)
                  for f in .bash_profile .bash_login .profile; do
                    [ -e "$HOME/$f" ] || continue
                    grep -q 'bashrc' "$HOME/$f" 2>/dev/null || say "   Note: a login shell (ssh, WSL) reads ~/$f and not .bashrc, and ~/$f does not mention .bashrc: add the same line to ~/$f to have the command there too."
                    break
                  done ;;
              esac
            fi
          else
            say "   $PROFILE could not be written to."
          fi
        fi
      fi ;;
  esac

  if [ "$PATH_STATE" = "on" ]; then
    printf '\nAll set. Next time, run  bimcontrol\n'
  elif [ "$PATH_STATE" = "profile" ]; then
    printf '\nAll set. Next time, open a new terminal window and run  bimcontrol\n(In this window: %s)\n' "$(q "$BIN_DIR/bimcontrol")"
  else
    printf '\nAll set. Next time, run  %s\n' "$(q "$BIN_DIR/bimcontrol")"
    case "${SHELL:-}" in
      */fish|fish) say "To type just  bimcontrol  in a terminal, run once:  fish_add_path $(q "$BIN_DIR")" ;;
      ""|*/zsh|*/bash|*/sh|*/dash|*/ash|*/ksh|*/mksh|zsh|bash|sh|dash|ash|ksh|mksh)
        say "To type just  bimcontrol  in a terminal, add this line to ${PROFILE:-the file your shell reads when it starts} and open a new terminal window:"
        say "  $PATH_LINE" ;;
      *) say "To type just  bimcontrol  in a terminal, put this folder on your PATH the way your shell does it, and open a new terminal window:  $(q "$BIN_DIR")" ;;
    esac
  fi
  say "Your migrations are kept in $HOME_DIR, on this computer."
  say "Installing downloaded Python packages from PyPI (and Python from astral.sh if you had none)."
  say "Running BIMControl contacts your BI platforms, your warehouse, the converter service and bimigrations.com (a check for a newer version, and BIMDash for the pairing and your journeys)."
  say "BIMControl reads the scan EstateScanner made (~/.estate-scanner/estate.db)."

  [ "${BIMCONTROL_NO_LAUNCH:-}" = "1" ] && exit 0
  if [ "${BIMCONTROL_CHECK:-}" = "1" ]; then
    printf '\nRunning the self-test ...\n\n'
    cleanup; trap - EXIT
    exec "$VENV/bin/python" -m bimcontrol ui --check
  fi
  printf '\nStarting BIMControl ...\n\n'
  cleanup; trap - EXIT
  exec "$VENV/bin/python" -m bimcontrol ui
}

main "$@"
