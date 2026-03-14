#!/bin/bash
# ═══════════════════════════════════════════════════════════════════════════
# start-cr.sh — Health Insurance Development Bootstrap
# 
# Usage:
#   ./start-cr.sh                    ← interactive portal + CR selection
#   ./start-cr.sh 1 4521 add-claims  ← non-interactive (portal CR desc)
#   ./start-cr.sh --hotfix           ← start in hotfix mode
#
# What it does:
#   1. Shows portal selection menu (or accepts args)
#   2. Asks for Azure DevOps CR ID
#   3. Clones the right repo (or pulls latest if already cloned)
#   4. Creates feature branch: feature/CR-[ID]-[description]
#   5. Opens VS Code in the project folder
#   6. Launches Claude Code in plan mode, ready for /analyse-cr
# ═══════════════════════════════════════════════════════════════════════════

set -e  # Exit on any error

# ── Colours ────────────────────────────────────────────────────────────────
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
CYAN='\033[0;36m'
BOLD='\033[1m'
DIM='\033[2m'
RESET='\033[0m'

# ── Portal Registry ─────────────────────────────────────────────────────────
# ⚠ Fill in your actual GitHub repo URLs below ⚠

PORTAL_1_NAME="Core Application"
PORTAL_1_STACK="ASPX / VB.NET / .NET Framework 4.8"
PORTAL_1_REPO="https://github.com/YOUR_ORG/core-application.git"
PORTAL_1_FOLDER="$HOME/projects/core-application"
PORTAL_1_BRANCH="develop"
PORTAL_1_AZURE_PROJECT="CoreApplication"

PORTAL_2_NAME="Broker Portal"
PORTAL_2_STACK="ASP.NET Core MVC / .NET 8"
PORTAL_2_REPO="https://github.com/YOUR_ORG/broker-portal.git"
PORTAL_2_FOLDER="$HOME/projects/broker-portal"
PORTAL_2_BRANCH="develop"
PORTAL_2_AZURE_PROJECT="BrokerPortal"

PORTAL_3_NAME="Provider Portal"
PORTAL_3_STACK="ASP.NET Core Web API / .NET 8"
PORTAL_3_REPO="https://github.com/YOUR_ORG/provider-portal.git"
PORTAL_3_FOLDER="$HOME/projects/provider-portal"
PORTAL_3_BRANCH="develop"
PORTAL_3_AZURE_PROJECT="ProviderPortal"

AZURE_ORG_URL="https://dev.azure.com/YOUR_ORG"
HOTFIX_MODE=false

# ── Parse flags ─────────────────────────────────────────────────────────────
if [[ "$1" == "--hotfix" ]]; then
  HOTFIX_MODE=true
  shift
fi

# ── Helper functions ─────────────────────────────────────────────────────────
print_header() {
  echo ""
  echo -e "${BOLD}${BLUE}═══════════════════════════════════════════════════════════${RESET}"
  echo -e "${BOLD}${BLUE}  HEALTH INSURANCE — DEVELOPMENT BOOTSTRAP${RESET}"
  echo -e "${BOLD}${BLUE}═══════════════════════════════════════════════════════════${RESET}"
  echo ""
}

print_step() {
  echo -e "\n${BOLD}${CYAN}── $1 ──────────────────────────────────────────${RESET}"
}

print_success() {
  echo -e "${GREEN}✓ $1${RESET}"
}

print_error() {
  echo -e "${RED}✗ ERROR: $1${RESET}"
}

print_warn() {
  echo -e "${YELLOW}⚠ $1${RESET}"
}

run_cmd() {
  echo -e "${DIM}  $ $1${RESET}"
  if eval "$1"; then
    print_success "$2"
  else
    print_error "$3"
    exit 1
  fi
}

# ── STEP 1: Portal Selection ─────────────────────────────────────────────────
print_header

if [[ -n "$1" ]] && [[ "$1" =~ ^[1-3]$ ]]; then
  PORTAL_CHOICE="$1"
  echo -e "${DIM}Portal pre-selected via argument: $1${RESET}"
else
  print_step "STEP 1 OF 4 — Select Portal"
  echo ""
  echo -e "  ${BOLD}[1]${RESET}  ${BOLD}$PORTAL_1_NAME${RESET}"
  echo -e "       ${DIM}Stack: $PORTAL_1_STACK${RESET}"
  echo -e "       ${DIM}Repo:  $PORTAL_1_REPO${RESET}"
  echo ""
  echo -e "  ${BOLD}[2]${RESET}  ${BOLD}$PORTAL_2_NAME${RESET}"
  echo -e "       ${DIM}Stack: $PORTAL_2_STACK${RESET}"
  echo -e "       ${DIM}Repo:  $PORTAL_2_REPO${RESET}"
  echo ""
  echo -e "  ${BOLD}[3]${RESET}  ${BOLD}$PORTAL_3_NAME${RESET}"
  echo -e "       ${DIM}Stack: $PORTAL_3_STACK${RESET}"
  echo -e "       ${DIM}Repo:  $PORTAL_3_REPO${RESET}"
  echo ""

  while true; do
    read -r -p "  Enter portal number (1-3): " PORTAL_CHOICE
    if [[ "$PORTAL_CHOICE" =~ ^[1-3]$ ]]; then
      break
    else
      print_warn "Invalid input. Please enter 1, 2, or 3."
    fi
  done
fi

# Set portal variables based on choice
case "$PORTAL_CHOICE" in
  1) PORTAL_NAME="$PORTAL_1_NAME"; PORTAL_REPO="$PORTAL_1_REPO"; PORTAL_FOLDER="$PORTAL_1_FOLDER"; PORTAL_BRANCH="$PORTAL_1_BRANCH"; PORTAL_AZURE="$PORTAL_1_AZURE_PROJECT" ;;
  2) PORTAL_NAME="$PORTAL_2_NAME"; PORTAL_REPO="$PORTAL_2_REPO"; PORTAL_FOLDER="$PORTAL_2_FOLDER"; PORTAL_BRANCH="$PORTAL_2_BRANCH"; PORTAL_AZURE="$PORTAL_2_AZURE_PROJECT" ;;
  3) PORTAL_NAME="$PORTAL_3_NAME"; PORTAL_REPO="$PORTAL_3_REPO"; PORTAL_FOLDER="$PORTAL_3_FOLDER"; PORTAL_BRANCH="$PORTAL_3_BRANCH"; PORTAL_AZURE="$PORTAL_3_AZURE_PROJECT" ;;
esac

echo ""
print_success "Selected: $PORTAL_NAME"

# ── STEP 2: Azure CR ID ──────────────────────────────────────────────────────
print_step "STEP 2 OF 4 — Azure DevOps CR ID"

if [[ -n "$2" ]] && [[ "$2" =~ ^(AB#)?[0-9]+$ ]]; then
  RAW_CR_ID="$2"
  echo -e "${DIM}CR ID pre-supplied via argument: $2${RESET}"
else
  echo ""
  echo -e "  Enter your ${BOLD}Azure DevOps Work Item ID${RESET}."
  echo -e "  ${DIM}(e.g.  4521  or  AB#4521 — both accepted)${RESET}"
  echo ""

  while true; do
    read -r -p "  Azure CR ID: " RAW_CR_ID
    RAW_CR_ID="${RAW_CR_ID#AB#}"  # Strip AB# prefix if present
    if [[ "$RAW_CR_ID" =~ ^[0-9]+$ ]] && [[ "$RAW_CR_ID" -gt 0 ]]; then
      break
    else
      print_warn "Invalid CR ID. Please enter a numeric work item ID (e.g. 4521)."
    fi
  done
fi

# Strip AB# prefix if included
CR_ID="${RAW_CR_ID#AB#}"
print_success "Azure CR ID: $CR_ID"

# ── STEP 3: Branch Description ───────────────────────────────────────────────
if [[ -n "$3" ]]; then
  CR_DESC="$3"
  echo -e "${DIM}Description pre-supplied: $3${RESET}"
else
  echo ""
  echo -e "  Enter a ${BOLD}short description${RESET} for this CR (2-5 words)."
  echo -e "  ${DIM}Use hyphens or spaces — will be auto-formatted.${RESET}"
  echo -e "  ${DIM}Examples: add-prior-auth-check  |  fix billing calculation${RESET}"
  echo ""
  read -r -p "  Description: " CR_DESC_RAW
  CR_DESC=$(echo "$CR_DESC_RAW" | tr '[:upper:]' '[:lower:]' | tr ' ' '-' | tr -cd '[:alnum:]-' | cut -c1-50)
fi

# Build branch name
if [[ "$HOTFIX_MODE" == true ]]; then
  BRANCH_PREFIX="hotfix"
else
  BRANCH_PREFIX="feature"
fi

BRANCH_NAME="${BRANCH_PREFIX}/CR-${CR_ID}-${CR_DESC}"

# ── STEP 4: Confirm ──────────────────────────────────────────────────────────
print_step "STEP 3 OF 4 — Confirm"
echo ""
echo -e "  ${BOLD}Portal:${RESET}      $PORTAL_NAME"
echo -e "  ${BOLD}Repository:${RESET}  $PORTAL_REPO"
echo -e "  ${BOLD}Base branch:${RESET} $PORTAL_BRANCH"
echo -e "  ${BOLD}New branch:${RESET}  ${GREEN}$BRANCH_NAME${RESET}"
echo -e "  ${BOLD}Local path:${RESET}  $PORTAL_FOLDER"
echo -e "  ${BOLD}Azure CR:${RESET}    $AZURE_ORG_URL/$PORTAL_AZURE/_workitems/edit/$CR_ID"
echo ""
echo -e "  ${DIM}Commands to run:${RESET}"

if [[ -d "$PORTAL_FOLDER/.git" ]]; then
  echo -e "  ${DIM}  cd $PORTAL_FOLDER${RESET}"
  echo -e "  ${DIM}  git fetch origin${RESET}"
  echo -e "  ${DIM}  git checkout $PORTAL_BRANCH${RESET}"
  echo -e "  ${DIM}  git pull origin $PORTAL_BRANCH${RESET}"
  echo -e "  ${DIM}  git checkout -b $BRANCH_NAME${RESET}"
  echo -e "  ${DIM}  git push --set-upstream origin $BRANCH_NAME${RESET}"
else
  echo -e "  ${DIM}  git clone $PORTAL_REPO $PORTAL_FOLDER${RESET}"
  echo -e "  ${DIM}  cd $PORTAL_FOLDER${RESET}"
  echo -e "  ${DIM}  git checkout $PORTAL_BRANCH${RESET}"
  echo -e "  ${DIM}  git pull origin $PORTAL_BRANCH${RESET}"
  echo -e "  ${DIM}  git checkout -b $BRANCH_NAME${RESET}"
  echo -e "  ${DIM}  git push --set-upstream origin $BRANCH_NAME${RESET}"
fi

echo ""
read -r -p "  Confirm and run? (yes/no): " CONFIRM

if [[ ! "$CONFIRM" =~ ^[Yy](es)?$ ]]; then
  echo ""
  print_warn "Setup cancelled. Run ./start-cr.sh to start again."
  exit 0
fi

# ── STEP 5: Execute ──────────────────────────────────────────────────────────
print_step "STEP 4 OF 4 — Setting Up Repository"
echo ""

mkdir -p "$HOME/projects"

if [[ -d "$PORTAL_FOLDER/.git" ]]; then
  print_warn "Repository already cloned. Using existing folder."
  run_cmd "cd \"$PORTAL_FOLDER\" && git fetch origin" \
    "Fetched latest from remote" \
    "Failed to fetch from remote — check network/credentials"
else
  run_cmd "git clone \"$PORTAL_REPO\" \"$PORTAL_FOLDER\"" \
    "Repository cloned to $PORTAL_FOLDER" \
    "Clone failed — check repo URL and credentials (try: gh auth login)"
fi

run_cmd "cd \"$PORTAL_FOLDER\" && git checkout $PORTAL_BRANCH" \
  "Switched to $PORTAL_BRANCH" \
  "Could not switch to $PORTAL_BRANCH — branch may be 'main' instead"

run_cmd "cd \"$PORTAL_FOLDER\" && git pull origin $PORTAL_BRANCH" \
  "Pulled latest from origin/$PORTAL_BRANCH" \
  "Pull failed — check network connection"

# Create branch (handle if it already exists)
if cd "$PORTAL_FOLDER" && git show-ref --quiet refs/heads/"$BRANCH_NAME" 2>/dev/null; then
  print_warn "Branch $BRANCH_NAME already exists. Switching to it."
  run_cmd "cd \"$PORTAL_FOLDER\" && git checkout \"$BRANCH_NAME\"" \
    "Switched to existing branch $BRANCH_NAME" \
    "Failed to switch to existing branch"
else
  run_cmd "cd \"$PORTAL_FOLDER\" && git checkout -b \"$BRANCH_NAME\"" \
    "Created branch: $BRANCH_NAME" \
    "Failed to create branch"

  run_cmd "cd \"$PORTAL_FOLDER\" && git push --set-upstream origin \"$BRANCH_NAME\"" \
    "Branch pushed to GitHub — tracking set" \
    "Push failed — check GitHub permissions (try: gh auth status)"
fi

# ── STEP 6: Open VS Code ──────────────────────────────────────────────────────
echo ""
if command -v code &>/dev/null; then
  echo -e "${DIM}  Opening VS Code...${RESET}"
  code "$PORTAL_FOLDER"
  print_success "VS Code opened"
else
  print_warn "VS Code not found in PATH. Open manually: code $PORTAL_FOLDER"
fi

# ── Final Summary ─────────────────────────────────────────────────────────────
echo ""
echo -e "${BOLD}${GREEN}═══════════════════════════════════════════════════════════${RESET}"
echo -e "${BOLD}${GREEN}  ✅ SETUP COMPLETE${RESET}"
echo -e "${BOLD}${GREEN}═══════════════════════════════════════════════════════════${RESET}"
echo ""
echo -e "  ${BOLD}Portal:${RESET}    $PORTAL_NAME"
echo -e "  ${BOLD}Branch:${RESET}    ${GREEN}$BRANCH_NAME${RESET}"
echo -e "  ${BOLD}Path:${RESET}      $PORTAL_FOLDER"
echo -e "  ${BOLD}Azure CR:${RESET}  $AZURE_ORG_URL/$PORTAL_AZURE/_workitems/edit/$CR_ID"
echo ""
echo -e "${BOLD}  NEXT STEPS:${RESET}"
echo ""
echo -e "  ${CYAN}1.${RESET} Start Claude Code:"
echo -e "     ${DIM}cd $PORTAL_FOLDER${RESET}"
echo -e "     ${DIM}claude --permission-mode plan${RESET}"
echo ""
echo -e "  ${CYAN}2.${RESET} Inside Claude Code:"
echo -e "     ${DIM}/model claude-opus-4-5${RESET}"
echo -e "     ${DIM}/analyse-cr${RESET}"
echo -e "     ${DIM}[paste your Azure DevOps CR description]${RESET}"
echo ""
echo -e "  ${CYAN}3.${RESET} Follow the full pipeline:"
echo -e "     ${DIM}analyse-cr → create-plan → implement → run-tests → review-code → document${RESET}"
echo ""
echo -e "${BOLD}${GREEN}═══════════════════════════════════════════════════════════${RESET}"
echo ""
