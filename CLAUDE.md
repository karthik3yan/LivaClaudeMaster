# CLAUDE.md — Health Insurance Application
# Copy this file to the root of each project and fill in the [BRACKETED] sections

## Project Identity
- **App Name:** [e.g. Claims Portal / Enrollment API / Member Portal]
- **Tech Stack:** [ASPX/VB.NET | .NET 8 API | .NET MVC]
- **Framework Version:** [e.g. .NET Framework 4.8 | .NET 8.0]
- **Database:** SQL Server [version]
- **Deployment:** [IIS / Azure App Service / Docker]
- **Repository:** [git remote URL]

---

## Architecture Map
# Point Claude to the right folders — never let it guess

### Entry Points
- Web root / startup:   [/App_Code/Global.asax | /Program.cs | /Startup.cs]
- Config:               [/Web.config | /appsettings.json]

### Module Folders
- Claims:       [/Pages/Claims/    | /Controllers/ClaimsController.cs]
- Enrollment:   [/Pages/Enrollment/| /Controllers/EnrollmentController.cs]
- Billing:      [/Pages/Billing/   | /Controllers/BillingController.cs]
- Members:      [/Pages/Members/   | /Controllers/MembersController.cs]
- Providers:    [/Pages/Providers/ | /Controllers/ProvidersController.cs]

### Shared / Cross-Cutting
- Business Logic: [/App_Code/Services/ | /Services/]
- Data Access:    [/App_Code/DAL/      | /Repositories/]
- Shared Utils:   [/App_Code/Shared/   | /Helpers/]
- Models / DTOs:  [/App_Code/Models/   | /Models/]
- Tests:          [/Tests/             | /[AppName].Tests/]

### Key Shared Files (Claude MUST read these before touching anything)
- AuditLogger:      [/App_Code/Shared/AuditLogger.vb    | /Services/AuditService.cs]
- MemberValidator:  [/App_Code/Shared/MemberValidator.vb | /Services/MemberService.cs]
- AuthHelper:       [/App_Code/Shared/AuthHelper.vb      | /Helpers/AuthHelper.cs]
- DBConnection:     [/App_Code/DAL/DBHelper.vb           | /Data/AppDbContext.cs]

---

## Domain Knowledge — Health Insurance
# Claude must understand these business concepts before coding

### Core Entities
| Entity      | Description                                      |
|-------------|--------------------------------------------------|
| Member      | Insured individual. Has MemberID, Plan, DOB, SSN |
| Dependent   | Family member covered under Member's plan        |
| Plan        | Insurance plan (HMO/PPO/EPO). Has benefits       |
| Claim       | Medical service billed to insurance              |
| ClaimLine   | Individual line item within a Claim              |
| Provider    | Doctor/Hospital. Has NPI number                  |
| Benefit     | Specific coverage rule (copay, deductible, OOP)  |
| EOB         | Explanation of Benefits document                 |
| PriorAuth   | Pre-approval required for certain procedures     |
| Formulary   | Approved drug list for pharmacy benefits         |

### Business Rules (Non-Negotiable)
- A Claim cannot be processed without verifying Member eligibility first
- PriorAuth must be checked before approving certain procedure codes
- Deductible must be applied before coinsurance
- Out-of-pocket maximum caps member's annual liability
- Claims beyond timely filing limit (365 days) are auto-denied
- Network status (in-network vs out-of-network) changes benefit amounts

---

## HIPAA Compliance Rules
# These are HARD rules. Any violation is a blocker — do not commit.

### PHI Fields (Never log, never expose in errors)
- MemberID, SSN, DOB, Name, Address, Phone, Email
- DiagnosisCode (ICD-10), ProcedureCode (CPT)
- ClaimAmount, PlanDetails, ProviderNPI

### Required Controls
1. Every read/write of PHI must call: `AuditLogger.Log(userId, action, entityId)`
2. PHI must NEVER appear in:
   - Application logs (log4net / Serilog / NLog)
   - Error messages returned to client
   - URL query strings
   - Browser local storage or session
3. All PHI database columns must be encrypted at rest
4. Use minimum-necessary principle: only SELECT columns you need
5. All PHI endpoints require authentication — no exceptions

---

## Build & Run Commands

### ASPX / VB.NET
```bash
# Build
msbuild [AppName].sln /p:Configuration=Debug /p:Platform="Any CPU"

# Run tests
vstest.console.exe Tests\bin\Debug\[AppName].Tests.dll /Logger:trx

# Publish
msbuild [AppName].sln /p:Configuration=Release /p:DeployOnBuild=true
```

### .NET 8 API
```bash
# Build
dotnet build --configuration Debug

# Run tests with coverage
dotnet test --logger trx --collect:"XPlat Code Coverage" --results-directory ./TestResults

# Run locally
dotnet run --project [AppName].Api

# Docker build
docker build -t [appname]-api .
```

### .NET MVC
```bash
# Build
dotnet build

# Run tests
dotnet test /p:CollectCoverage=true /p:CoverletOutputFormat=opencover

# Run locally
dotnet run --launch-profile Development
```

---

## Coding Standards

### Universal Rules (All 3 App Types)
- No magic numbers — use named constants or enums
- No methods longer than 50 lines — extract to private helpers
- All public methods must have XML doc comments
- All external calls (DB, HTTP, file) must be wrapped in try/catch
- Never swallow exceptions silently — always log before rethrowing
- Use parameterised queries ONLY — zero inline SQL with string concat
- Meaningful variable names — no `x`, `temp`, `data`, `obj`

### ASPX / VB.NET Specific
- Code-behind files contain ONLY UI logic (no business logic)
- All business logic lives in `/App_Code/Services/`
- All DB calls go through `/App_Code/DAL/` — never direct from code-behind
- Use `Using` blocks for all database connections
- VB.NET naming: PascalCase for everything public, _camelCase for private fields

### .NET 8 API Specific
- Follow Clean Architecture: Controller → Service → Repository
- All endpoints must have `[Authorize]` unless explicitly `[AllowAnonymous]`
- Return typed `ActionResult<T>` — never return raw `object`
- Use DTOs at API boundary — never expose EF entities directly
- All async methods must be truly async (no `.Result` or `.Wait()`)
- Update Swagger/OpenAPI docs for every new or changed endpoint

### .NET MVC Specific
- Controllers are thin — max 20 lines per action method
- Use ViewModels — never pass domain entities to Views
- All form inputs must have `[ValidateAntiForgeryToken]`
- Client-side validation via DataAnnotations + jQuery Validate
- Partial views for reusable UI components

---

## Git Workflow

### Branch Naming
```
feature/CR-[ID]-[short-description]
bugfix/CR-[ID]-[short-description]
hotfix/CR-[ID]-[short-description]
```

### Commit Message Format
```
feat(CR-[ID]): Short description of what changed

- Detail 1
- Detail 2
HIPAA-reviewed: yes
Tests: X added, Y total passing
```

### Rules
- Never commit directly to `main` or `develop`
- Never commit with failing tests
- Never commit with review.md showing FAIL status
- One logical change per commit
- Claude stages files — human reviews diff — human commits

---

## Change Request Process
# Claude follows this EXACT sequence for every CR

1. `/analyse-cr`  → writes analysis.md  → HUMAN REVIEWS before proceeding
2. `/create-plan` → writes plan.md      → HUMAN APPROVES before proceeding
3. `/implement`   → codes all tasks     → confirms each task completion
4. `/run-tests`   → writes tests + runs build → all must pass
5. `/review-code` → writes review.md    → HUMAN CHECKS for any FAIL
6. `/document`    → appends CHANGES.md + writes commit-message.txt

### Absolute Stops (Claude must halt and ask human)
- Any HIPAA compliance question not covered in this file
- Database schema changes affecting more than 2 tables
- Changes to authentication or authorisation logic
- Any change that could affect more than 500 members' data
- Performance concern on a table with > 100,000 rows
