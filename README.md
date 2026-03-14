# .claude Folder Setup — Health Insurance Apps
# Complete Claude Code configuration for ASPX/VB.NET · .NET 8 · .NET MVC

---

## What's in This Package

```
.claude/
  settings.json              ← Permissions: what Claude can/cannot do
  commands/
    analyse-cr.md            ← /analyse-cr   — Stage 01  (Opus 4)
    create-plan.md           ← /create-plan  — Stage 02  (Opus 4)
    implement.md             ← /implement    — Stage 03  (Sonnet 4.6)
    run-tests.md             ← /run-tests    — Stage 04  (Sonnet + Haiku)
    review-code.md           ← /review-code  — Stage 05  (Opus 4)
    document.md              ← /document     — Stage 06  (Haiku 4.5)
    hotfix.md                ← /hotfix       — Emergency production fix
    new-feature.md           ← /new-feature  — Scaffold a new module
    db-migrate.md            ← /db-migrate   — Generate migration scripts
    status.md                ← /status       — Check current session state

  agents/
    analyse-agent.md         ← Persona config for analysis agent
    plan-agent.md            ← Persona config for planning agent
    implement-agent.md       ← Persona config for implementation agent
    test-agent.md            ← Persona config for test writing + execution agents
    review-agent.md          ← Persona config for code review agent
    document-agent.md        ← Persona config for documentation agent

CLAUDE.md                    ← Generic template (fill in your project details)
CLAUDE.aspx-vb.md            ← Ready-to-use for ASPX/VB.NET projects
CLAUDE.dotnet8.md            ← Ready-to-use for .NET 8 API projects
CLAUDE.mvc.md                ← Ready-to-use for .NET MVC projects
ARCHITECTURE.md              ← System map template (fill in your file paths)
CHANGES.md                   ← Change log (auto-appended by /document)
```

---

## Setup Instructions Per Project

### Step 1 — Copy Files

For each of your health insurance applications:

```bash
# Copy the .claude folder and root files into your project
cp -r .claude/         /path/to/your-project/.claude/
cp ARCHITECTURE.md     /path/to/your-project/ARCHITECTURE.md
cp CHANGES.md          /path/to/your-project/CHANGES.md

# Copy the right CLAUDE.md for your stack:
# For ASPX/VB.NET:
cp CLAUDE.aspx-vb.md   /path/to/your-project/CLAUDE.md

# For .NET 8 API:
cp CLAUDE.dotnet8.md   /path/to/your-project/CLAUDE.md

# For .NET MVC:
cp CLAUDE.mvc.md       /path/to/your-project/CLAUDE.md
```

### Step 2 — Fill in CLAUDE.md

Open CLAUDE.md in your project and fill in every `[BRACKETED]` section:
- Project name
- Framework version
- Database version
- Deployment platform
- File paths for your specific module folders

### Step 3 — Fill in ARCHITECTURE.md

Open ARCHITECTURE.md and fill in every file path.
This is the most important investment — spend 1-2 hours getting it right.
A complete architecture map = Claude reads the right 10 files instead of guessing across 200.

### Step 4 — Update settings.json

Open `.claude/settings.json` and verify:
- Build command paths match your project
- Git operations match your workflow
- Deny list includes any commands you never want Claude to run

### Step 5 — First Run

```bash
cd /path/to/your-project

# Always start in plan mode for the first run of a new project
claude --permission-mode plan

# Inside the session:
/model claude-opus-4-5
/status          # Check Claude can read your files correctly
```

---

## Daily Usage — Per Change Request

```bash
# 1. Create branch
git checkout -b feature/CR-[ID]-[description]

# 2. Start Claude
cd /path/to/project
claude --permission-mode plan

# 3. Inside session — follow the pipeline:
/model claude-opus-4-5
/analyse-cr        ← paste CR → review analysis.md

/create-plan       ← review and annotate plan.md

# Exit plan mode (Ctrl+C), restart
claude

/model claude-sonnet-4-5
/implement         ← watch task confirmations

/run-tests         ← verify build + tests green

/model claude-opus-4-5
/review-code       ← check for any FAIL in review.md

/model claude-haiku-4-5-20251001
/document          ← CHANGES.md + commit-message.txt ready

# 4. Human commits
git commit -F commit-message.txt
git push origin feature/CR-[ID]-[description]
# Open PR for peer review
```

---

## Model Quick Reference

| Stage | Command | Model | Why |
|-------|---------|-------|-----|
| Analyse | /analyse-cr | claude-opus-4-5 | Deep reasoning on CR scope and HIPAA |
| Plan | /create-plan | claude-opus-4-5 | Architecture decisions and task ordering |
| Implement | /implement | claude-sonnet-4-5 | Fast, accurate code generation |
| Write Tests | /run-tests (Part A) | claude-sonnet-4-5 | Structured test authoring |
| Run Tests | /run-tests (Part B) | claude-haiku-4-5-20251001 | CLI tool loop, fast feedback |
| Review | /review-code | claude-opus-4-5 | Security and HIPAA audit |
| Document | /document | claude-haiku-4-5-20251001 | Template-driven doc generation |
| Hotfix | /hotfix | opus → sonnet → opus → haiku | Multi-phase emergency fix |
| New Module | /new-feature | opus → sonnet | Design then scaffold |
| DB Migration | /db-migrate | claude-opus-4-5 | Safe migration with rollback |
| Status Check | /status | claude-haiku-4-5-20251001 | Quick session state check |

---

## Tips for Best Results

1. **Invest in CLAUDE.md and ARCHITECTURE.md** — every hour spent on these files
   saves 10x in corrections during implementation sessions.

2. **Always start with /status on a new session** — Claude has no memory between
   sessions. /status reconstructs where you are based on files.

3. **Use /compact proactively** — run it before switching stages in a long session.
   Don't wait until Claude runs out of context.

4. **Review every output file before saying "proceed"** — the human checkpoints
   (analysis.md, plan.md, review.md) are the entire value of this workflow.
   Don't skip them.

5. **One CR per session** — don't try to do two unrelated CRs in one session.
   Session files (analysis.md, plan.md) are for one CR at a time.

6. **Keep ARCHITECTURE.md updated** — whenever a new file is created, add it.
   After /new-feature or a large CR, run:
   "Update ARCHITECTURE.md to include the new files created in this session."

7. **The deny list in settings.json is your safety net** — it prevents git commit,
   git push, and destructive commands even if Claude tries to run them.
