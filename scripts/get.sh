#!/bin/sh
# Get the OG model skills on macOS or Linux with one line, in a terminal:
#
#   curl -fsSL https://raw.githubusercontent.com/EAPD-DRB/Model-tools/main/scripts/get.sh | sh
#
# It makes sure git is there (on macOS it opens Apple's installer for the developer tools and
# waits for you to click Install), puts Model-tools in your home folder (or updates it), copies
# the OG skills to where Codex and Claude Code read them, and makes a work folder (it asks where;
# Enter means ~/og-work) where the assistant installs and runs the country models. Pasting it
# again updates the skills.
set -u

REPO="${MODEL_TOOLS_REPO:-https://github.com/EAPD-DRB/Model-tools.git}"
BRANCH="${MODEL_TOOLS_BRANCH:-main}"
TARGET="$HOME/Model-tools"
SHOWN="~/Model-tools"
SKILLS="og-run og-country-calibration og-multi-industry-calibration og-scenario-report og-solver-diagnosis"
MARK="<!-- Written by Model-tools' getter, which refreshes this file while this line is here. -->"

DOTS="...................................................."
line() { printf '  %s %s ' "$1" "$(printf '%s' "$DOTS" | cut -c1-$((52 - ${#1})))"; }
fail() { printf 'FAILED\n\n  What went wrong: %s\n' "$1"; [ $# -gt 1 ] && printf '  %s\n' "$2"; exit 1; }
# Anything the person has to do shows like this, so it cannot be missed among the progress lines.
your_turn() {
    printf '\n  >>> YOUR TURN <<<\n'
    for msg in "$@"; do printf '  %s\n' "$msg"; done
    printf '\n'
}

echo
echo "  Getting the OG model skills"
echo

# -- 1. git ------------------------------------------------------------------------------
line "git"
case "$(uname -s)" in
    Darwin)
        # Apple's developer tools hold git. /usr/bin/git exists without them (it only offers to
        # install them), so ask whether a working git is there in one of the two places it lives.
        CLT=/Library/Developer/CommandLineTools
        git_ok() {
            if xcode-select -p >/dev/null 2>&1 && git --version >/dev/null 2>&1; then return 0; fi
            # The command line tools work on their own when the selected Xcode does not (moved,
            # deleted, or its licence never accepted): use them, no password needed.
            if [ -x "$CLT/usr/bin/git" ] && DEVELOPER_DIR="$CLT" "$CLT/usr/bin/git" --version >/dev/null 2>&1; then
                DEVELOPER_DIR="$CLT"; export DEVELOPER_DIR; return 0
            fi
            return 1
        }
        if git_ok; then
            echo "found"
        elif xcode-select -p >/dev/null 2>&1 && git --version 2>&1 | grep -qi "licen"; then
            # Only Xcode is here, and its licence was never accepted: one command, which needs
            # the Mac's administrator password.
            echo "needs you"
            your_turn "Xcode's licence has to be accepted once. Type your Mac password below and" \
                      "press Enter (nothing shows while you type)."
            sudo xcodebuild -license accept </dev/tty || {
                line "git"
                fail "the licence was not accepted (wrong password, or this account is not an administrator)." \
                     "Ask an administrator to run: sudo xcodebuild -license accept   then paste the same line again."
            }
            git_ok || { line "git"; fail "git still does not run after accepting the licence." \
                        "Install the command line tools with: xcode-select --install   then paste the same line again."; }
            line "git"
            echo "ready"
        else
            echo "needs you"
            if ! xcode-select --install >/dev/null 2>&1; then
                fail "macOS did not offer to install its developer tools (which include git)." \
                     "Get 'Command Line Tools for Xcode' from https://developer.apple.com/download/all/   then paste the same line again."
            fi
            your_turn "A macOS window has opened: \"Install Command Line Developer Tools\"." \
                      "Click Install, then Agree. It takes about 5 to 15 minutes; this carries on by itself."
            waited=0
            seen=no
            gone=0
            until git_ok; do
                sleep 5
                waited=$((waited + 5))
                # The window closed without installing (Cancel): say so instead of waiting. Only
                # once the window was seen, so a slow start is never taken for a cancel.
                if pgrep -f "Install Command Line Developer Tools" >/dev/null 2>&1; then seen=yes; gone=0
                else gone=$((gone + 5)); fi
                if [ "$seen" = yes ] && [ "$gone" -ge 15 ] && ! git_ok; then
                    line "git"
                    fail "the developer tools were not installed (the window was closed or cancelled)." \
                         "Paste the same line again and click Install in the window that opens."
                fi
                if [ "$waited" -ge 3600 ]; then
                    line "git"
                    fail "the developer tools were not installed within an hour." \
                         "Paste the same line again and click Install in the window that opens."
                fi
            done
            echo "  Thanks: the developer tools are installed. Carrying on."
            echo
            line "git"
            echo "installed"
        fi
        ;;
    *)
        if git --version >/dev/null 2>&1; then
            echo "found"
        else
            hint="sudo apt install git   (Debian, Ubuntu)   or   sudo dnf install git   (Fedora)"
            fail "git is not installed, and installing it needs your password." \
                 "Install it with: $hint   then paste the same line again."
        fi
        ;;
esac

# -- 2. Model-tools ----------------------------------------------------------------------
line "Model-tools"
if [ -d "$TARGET/.git" ]; then
    if git -C "$TARGET" pull --ff-only --quiet >/dev/null 2>&1; then
        echo "up to date ($SHOWN)"
    else
        if [ -n "$(git -C "$TARGET" status --porcelain --untracked-files=no 2>/dev/null)" ]; then
            why="has changes of its own"
        else
            why="could not be updated (no internet, or it was switched to another version)"
        fi
        echo "kept as it is"
        echo "       note: $SHOWN $why; the skills are copied from it as it is."
    fi
elif [ -e "$TARGET" ]; then
    fail "$TARGET already exists and is not a copy of Model-tools." "Move or rename it, then paste the same line again."
else
    git clone --quiet --branch "$BRANCH" "$REPO" "$TARGET" >/dev/null 2>&1 \
        || fail "could not download Model-tools from $REPO." "Check the internet connection, then paste the same line again."
    echo "downloaded ($SHOWN)"
fi

# -- 3. the skills, for Codex and for Claude Code ----------------------------------------
# Real copies in each assistant's own folder (Codex reads ~/.agents/skills, Claude Code
# ~/.claude/skills). An older copy is moved aside to <folder>-old/<date>/, never deleted.
line "OG skills for Codex and Claude Code"
STAMP=$(date +%Y%m%d-%H%M%S)
copied=0
for dir in "$HOME/.agents/skills" "$HOME/.claude/skills"; do
    mkdir -p "$dir" || fail "could not create $dir." "Check that your home folder is writable, then paste the same line again."
    for skill in $SKILLS; do
        src="$TARGET/skills/$skill"
        [ -d "$src" ] || fail "$SHOWN has no skill named $skill." "Paste the same line again; if it keeps failing, rename $SHOWN and retry."
        if [ -e "$dir/$skill" ]; then
            diff -rq "$src" "$dir/$skill" >/dev/null 2>&1 && continue      # already this version
            mkdir -p "$dir-old/$STAMP" && mv "$dir/$skill" "$dir-old/$STAMP/" \
                || fail "could not move the older $skill aside in $dir." "Close anything using it, then paste the same line again."
        fi
        cp -R "$src" "$dir/$skill" || fail "could not copy $skill into $dir." "Paste the same line again."
        copied=$((copied + 1))
    done
done
if [ "$copied" -eq 0 ]; then echo "up to date"; else echo "installed"; fi

# -- 4. the work folder ------------------------------------------------------------------
# Asked, with ~/og-work (or the folder chosen last time) as the Enter default. Under `curl | sh`
# this script's input is the download, so the question goes to the terminal itself; with no
# terminal (a scripted run) the default is used. $OG_WORK, when set, answers it.
REMEMBER="$TARGET/.og-work-location"
DEFAULT="$HOME/og-work"
[ -s "$REMEMBER" ] && DEFAULT=$(cat "$REMEMBER")
WORK="${OG_WORK:-}"
# In a subshell: a failed redirection on the built-in `:` ends a POSIX shell such as dash.
if [ -z "$WORK" ] && ( : >/dev/tty ) 2>/dev/null; then
    case "$DEFAULT" in "$HOME"/*) shown_default="~${DEFAULT#"$HOME"}" ;; *) shown_default="$DEFAULT" ;; esac
    your_turn "The country models and your scenarios go in one work folder (about 1 GB per model)." \
              "Press Enter for the suggested folder, or type another."
    printf '  Work folder? [%s] ' "$shown_default" > /dev/tty
    read -r WORK < /dev/tty || WORK=""
    echo
fi
[ -z "$WORK" ] && WORK="$DEFAULT"
case "$WORK" in
    "~") WORK="$HOME" ;;
    "~/"*) WORK="$HOME/${WORK#"~/"}" ;;
    /*) ;;
    *) WORK="$HOME/$WORK" ;;          # a bare name means a folder in your home folder
esac
case "$WORK" in "$HOME"/*) SHOWN_WORK="~${WORK#"$HOME"}" ;; *) SHOWN_WORK="$WORK" ;; esac
line "Work folder"
[ -e "$WORK" ] && [ ! -d "$WORK" ] && fail "$SHOWN_WORK exists and is a file, not a folder." "Paste the same line again and choose another folder."
mkdir -p "$WORK" || fail "could not create $SHOWN_WORK." "Check that you can write there, then paste the same line again and choose another folder."
printf '%s\n' "$WORK" > "$REMEMBER" 2>/dev/null || true
kept=""
write_if_ours() {   # file, content
    if [ -e "$1" ] && ! head -n 1 "$1" | grep -qF "$MARK"; then kept="$kept $(basename "$1")"; return; fi
    printf '%s\n' "$2" > "$1"
}
write_if_ours "$WORK/AGENTS.md" "$MARK
# OG model work folder

OG-Core country models (OG-PHL, OG-ETH and the others) are installed and run here with an AI
assistant and the OG skills: og-run, og-country-calibration, og-multi-industry-calibration,
og-scenario-report and og-solver-diagnosis.

- **Install** country models here with OG-Core's installer, as og-run describes: run it from
  this folder, so each model is cloned into its own folder (\`OG-PHL/\`, \`OG-ETH/\`). Say what will
  be installed and how long it takes first.
- **The model folders are the models:** the user does not edit them, so updating or reinstalling a
  model never touches anyone's work. The model's own example writes its results inside it.
- **Scenarios** go in \`runs/<OG-XXX>/<scenario>/\`: the scenario script, made from the country's
  example as og-run describes, with its results and \`run_info.json\` beside it. Running it again
  replaces that folder's results.
- **Before every run,** og-run's check; \`--strict\` only when testing code or reporting a bug.
  Say what will run and how long it should take, and run one solve at a time.
- **Run the models outside the sandbox,** if your commands run in one (Codex's do): they use several
  processes that talk to each other over local connections. Ask for permission when you start a run.
- **Results** are presented with og-scenario-report, in plain terms."
write_if_ours "$WORK/CLAUDE.md" "$MARK
@AGENTS.md"
echo "ready ($SHOWN_WORK)"
[ -n "$kept" ] && echo "       note:$kept already existed with your own text, so it was left as it is."

# -- done --------------------------------------------------------------------------------
echo
echo "  Ready. Open the Codex app, open this folder and start a chat there:"
echo
echo "      $WORK"
echo
echo "  Then ask in plain words, for example: \"Install OG-PHL and run its baseline.\""
echo "  (In a terminal instead: cd into that folder, then type codex or claude.)"
echo
