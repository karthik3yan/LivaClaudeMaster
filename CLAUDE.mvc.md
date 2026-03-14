# CLAUDE.md — Health Insurance Member Portal (.NET MVC)
# Stack: ASP.NET Core MVC · C# · .NET 8 · Razor Views · Bootstrap · SQL Server

## Project Identity
- **App Name:** [Fill in — e.g. Member Portal / Provider Portal]
- **Framework:** ASP.NET Core MVC / .NET 8
- **Language:** C#
- **View Engine:** Razor
- **CSS Framework:** Bootstrap [version]
- **Database:** SQL Server via EF Core
- **Auth:** Cookie-based authentication (ASP.NET Core Identity)
- **Deployment:** [Azure App Service / IIS]
- **Repository:** [git remote URL]

---

## Architecture Map

### Entry Points
- Application startup:   /Program.cs
- Route config:          /Program.cs → app.MapControllerRoute(...)
- Config:                /appsettings.json, /appsettings.Development.json
- Layout:                /Views/Shared/_Layout.cshtml
- Error page:            /Views/Shared/Error.cshtml

### MVC Structure
```
Controllers/                  → Thin controllers. Call services. Return ViewResult/RedirectResult.
  ClaimsController.cs         → GET/POST for claims pages
  EnrollmentController.cs
  BillingController.cs
  MembersController.cs
  AccountController.cs        → Login, logout, profile

Models/
  ViewModels/                 → One ViewModel per View — NEVER use entities in Views
    Claims/
      ClaimListViewModel.cs
      ClaimDetailViewModel.cs
      SubmitClaimViewModel.cs
    Enrollment/
      [etc.]
  Entities/                   → EF Core entities (stay in data layer)

Views/
  Claims/                     → Folder per controller
    Index.cshtml              → List view
    Detail.cshtml             → Read-only detail
    Submit.cshtml             → Create form
    Edit.cshtml               → Edit form
    _ClaimSummary.cshtml      → Partial — reusable card
  Shared/
    _Layout.cshtml
    _Navbar.cshtml
    _ValidationSummary.cshtml → Shared error display partial
    Error.cshtml

Services/                     → Business logic (same as .NET 8 pattern)
  IClaimsService.cs
  ClaimsService.cs

Repositories/                 → Data access (same as .NET 8 pattern)
  IClaimsRepository.cs
  ClaimsRepository.cs

Data/
  AppDbContext.cs
  Migrations/

wwwroot/                      → Static assets only
  css/site.css
  js/site.js
  lib/bootstrap/

Tests/
  Controllers/
  Services/
```

### Shared Components (always read before changing)
| File | Purpose |
|------|---------|
| /Services/IAuditService.cs | PHI audit logging |
| /Services/ICurrentUserService.cs | Gets member/user from cookie auth |
| /Middleware/ErrorHandlerMiddleware.cs | Strips PHI from error responses |
| /Views/Shared/_Layout.cshtml | Base layout — changes affect every page |
| /Views/Shared/_ValidationSummary.cshtml | Shared form error display |

---

## Build & Run Commands

```bash
# Build
dotnet build

# Run locally
dotnet run --launch-profile Development
# Access: https://localhost:5001

# Run tests
dotnet test /p:CollectCoverage=true /p:CoverletOutputFormat=opencover /p:CoverletOutput=./TestResults/

# Watch mode (auto-restart on save)
dotnet watch run --project HealthInsurance.Portal

# EF migrations
dotnet ef migrations add [Name] --project HealthInsurance.Portal
dotnet ef database update --project HealthInsurance.Portal

# Publish
dotnet publish -c Release -o ./publish
```

---

## C# / MVC Coding Standards

### Controller Rules — Thin Controllers
```csharp
[Authorize]
public class ClaimsController : Controller
{
    private readonly IClaimsService _claimsService;

    public ClaimsController(IClaimsService claimsService)
        => _claimsService = claimsService;

    // GET: /Claims
    public async Task<IActionResult> Index()
    {
        var memberId = _currentUser.MemberId;
        var claims = await _claimsService.GetClaimsForMemberAsync(memberId);
        var viewModel = new ClaimListViewModel { Claims = claims };
        return View(viewModel);  // ← always returns ViewModel, never entity
    }

    // POST: /Claims/Submit
    [HttpPost]
    [ValidateAntiForgeryToken]  // ← REQUIRED on every POST
    public async Task<IActionResult> Submit(SubmitClaimViewModel model)
    {
        if (!ModelState.IsValid)
            return View(model);  // re-show form with errors

        await _claimsService.SubmitClaimAsync(model.ToDto());
        TempData["Success"] = "Claim submitted successfully.";
        return RedirectToAction(nameof(Index));  // PRG pattern
    }
}
```

### ViewModel Rules
```csharp
// One ViewModel per View — include ONLY what the view needs
public class ClaimListViewModel
{
    public IReadOnlyList<ClaimSummaryDto> Claims { get; init; } = [];
    public string? FilterStatus { get; set; }
    public int TotalCount { get; init; }
    // DataAnnotations for form validation
    [Required][StringLength(20)]
    public string SearchTerm { get; set; } = string.Empty;
}
```

### View Rules (Razor)
```razor
@* Always use @Html.Encode or Razor auto-encoding — never @Html.Raw with user data *@
@* Use tag helpers, not HTML helpers where possible *@

@* ✅ CORRECT — auto-encoded *@
<td>@Model.MemberName</td>

@* ❌ WRONG — raw output could XSS *@
<td>@Html.Raw(Model.MemberName)</td>

@* ✅ CORRECT — form with CSRF token *@
<form asp-action="Submit" method="post">
    @Html.AntiForgeryToken()
    <input asp-for="ClaimAmount" class="form-control" />
    <span asp-validation-for="ClaimAmount" class="text-danger"></span>
    <button type="submit" class="btn btn-primary">Submit</button>
</form>
```

### Partial Views
- Create a partial for any UI fragment used in more than one place
- Name: _PascalCase.cshtml (underscore prefix = partial)
- Pass strongly-typed model to partials: `@await Html.PartialAsync("_ClaimCard", claim)`

### Error Handling in Controllers
```csharp
// Global handled by ErrorHandlerMiddleware — don't try/catch in controllers
// Only catch specific, expected business exceptions:
try
{
    await _claimsService.SubmitAsync(model);
}
catch (ClaimValidationException ex)
{
    ModelState.AddModelError(string.Empty, ex.Message);  // generic message, not ex details
    return View(model);
}
```

---

## HIPAA Compliance (MVC Specific)

### No PHI in ViewModels passed to Views
```csharp
// ❌ WRONG — full entity with SSN reaches Razor template
return View(memberEntity);

// ✅ CORRECT — ViewModel contains only display-safe fields
return View(new MemberDashboardViewModel
{
    DisplayName = member.FirstName + " " + member.LastName[0] + ".",
    PlanName = member.Plan.Name,
    MemberId = member.MemberId
    // No SSN, no DOB, no full address
});
```

### No PHI in TempData or Session
```csharp
// ❌ WRONG
TempData["MemberSSN"] = member.SSN;

// ✅ CORRECT
TempData["Success"] = "Your information has been updated.";
```

### No PHI in URL Route Parameters
```csharp
// ❌ WRONG — SSN visible in URL
return RedirectToAction("Detail", new { ssn = member.SSN });

// ✅ CORRECT — use opaque IDs only
return RedirectToAction("Detail", new { id = member.MemberId });
```

---

## Test Framework (MVC / xUnit)

```csharp
public class ClaimsControllerTests
{
    private readonly Mock<IClaimsService> _mockService;
    private readonly ClaimsController _sut;

    public ClaimsControllerTests()
    {
        _mockService = new Mock<IClaimsService>();
        _sut = new ClaimsController(_mockService.Object);
        // Set up fake HttpContext for User claims
        _sut.ControllerContext = new ControllerContext
        {
            HttpContext = new DefaultHttpContext
            {
                User = new ClaimsPrincipal(new ClaimsIdentity(
                    new[] { new Claim("MemberId", "1") }, "TestAuth"))
            }
        };
    }

    [Fact]
    public async Task Index_AuthenticatedMember_ReturnsViewWithViewModel()
    {
        _mockService.Setup(s => s.GetClaimsForMemberAsync(1))
            .ReturnsAsync([new ClaimSummaryDto { ClaimId = 1 }]);

        var result = await _sut.Index() as ViewResult;

        Assert.NotNull(result);
        var vm = Assert.IsType<ClaimListViewModel>(result.Model);
        Assert.Single(vm.Claims);
    }

    [Fact]
    public async Task Submit_InvalidModel_ReturnsViewWithErrors()
    {
        _sut.ModelState.AddModelError("Amount", "Required");
        var model = new SubmitClaimViewModel();

        var result = await _sut.Submit(model) as ViewResult;

        Assert.NotNull(result);
        Assert.False(_sut.ModelState.IsValid);
        _mockService.Verify(s => s.SubmitClaimAsync(It.IsAny<SubmitClaimDto>()), Times.Never);
    }
}
```

---

## Change Request Process
1. `/analyse-cr`  → writes analysis.md → HUMAN REVIEWS
2. `/create-plan` → writes plan.md    → HUMAN APPROVES
3. `/implement`   → codes changes     → confirms each task
4. `/run-tests`   → writes + runs tests → all must pass
5. `/review-code` → writes review.md  → HUMAN CHECKS
6. `/document`    → writes CHANGES.md + commit-message.txt

## Absolute Stops
- Changes to _Layout.cshtml that affect all pages → ask human (visual regression risk)
- New [AllowAnonymous] on any controller or action → ask human
- Changes to cookie auth configuration → ask human
- Any ViewModel that accidentally includes Entity with PHI fields → STOP
