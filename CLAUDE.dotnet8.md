# CLAUDE.md — Health Insurance API (.NET 8)
# Stack: ASP.NET Core Web API · C# · .NET 8 · Entity Framework Core · SQL Server · Docker/Azure

## Project Identity
- **App Name:** [Fill in — e.g. Claims API / Enrollment API]
- **Framework:** ASP.NET Core / .NET 8
- **Language:** C#
- **ORM:** Entity Framework Core [version]
- **Database:** SQL Server [version]
- **Auth:** JWT Bearer tokens (Azure AD / custom JWT)
- **Deployment:** [Docker / Azure App Service / Azure Container Apps]
- **Repository:** [git remote URL]

---

## Architecture Map

### Entry Points
- Application startup:    /Program.cs
- DI registration:        /Program.cs (all services registered here)
- Middleware pipeline:    /Program.cs (order matters — auth before endpoints)
- Config:                 /appsettings.json, /appsettings.Development.json

### Clean Architecture Layers (strict — no layer skipping)
```
Controllers/          → HTTP boundary only. Calls Services. Returns ActionResult<T>.
  ClaimsController.cs
  EnrollmentController.cs
  BillingController.cs
  MembersController.cs
  ProvidersController.cs

Services/             → Business logic. Calls Repositories. No HTTP, no EF directly.
  IClaimsService.cs   ← Interface always defined first
  ClaimsService.cs
  IEnrollmentService.cs
  EnrollmentService.cs
  [etc.]

Repositories/         → Data access only. Uses DbContext. No business logic.
  IClaimsRepository.cs
  ClaimsRepository.cs
  [etc.]

Models/               → Domain entities, DTOs, ViewModels
  Entities/           → EF Core entities (never sent to client directly)
  DTOs/               → What the API receives and returns
  Requests/           → Request body models
  Responses/          → Response body models

Data/                 → EF Core
  AppDbContext.cs     → Single DbContext for the app
  Migrations/         → EF migrations

Middleware/           → Custom middleware
  ErrorHandlerMiddleware.cs   → Global exception handling, strips PHI
  AuditMiddleware.cs          → Request-level audit logging

Services/Shared/      → Cross-cutting services
  IAuditService.cs / AuditService.cs
  IEmailService.cs / EmailService.cs
  ICacheService.cs / CacheService.cs

Tests/                → xUnit test project
  Controllers/
  Services/
  Repositories/
```

### Shared Services (inject, never new up directly)
| Interface | Implementation | Purpose |
|-----------|---------------|---------|
| IAuditService | AuditService | PHI access logging |
| IEmailService | EmailService | All outbound email |
| ICacheService | CacheService | Redis cache |
| ICurrentUserService | CurrentUserService | Gets userId from JWT claim |

---

## Build & Run Commands

```bash
# Build
dotnet build --configuration Debug

# Run locally
dotnet run --project HealthInsurance.Api --launch-profile Development

# Run tests
dotnet test --logger "trx;LogFileName=results.trx" --collect:"XPlat Code Coverage" --results-directory ./TestResults

# Coverage report (requires reportgenerator tool)
dotnet tool run reportgenerator -reports:"./TestResults/**/coverage.cobertura.xml" -targetdir:"./TestResults/CoverageReport" -reporttypes:TextSummary

# EF Core migrations
dotnet ef migrations add [MigrationName] --project HealthInsurance.Data --startup-project HealthInsurance.Api
dotnet ef database update --project HealthInsurance.Data --startup-project HealthInsurance.Api

# Docker build
docker build -t healthinsurance-api:dev .
docker run -p 5000:8080 healthinsurance-api:dev
```

---

## C# Coding Standards (.NET 8)

### Controller Rules
```csharp
[ApiController]
[Route("api/[controller]")]
[Authorize]  // ← on class — applies to ALL actions
public class ClaimsController : ControllerBase
{
    private readonly IClaimsService _claimsService;

    public ClaimsController(IClaimsService claimsService)
        => _claimsService = claimsService;

    /// <summary>Retrieves a claim by ID.</summary>
    /// <param name="id">The claim identifier.</param>
    /// <returns>The claim details.</returns>
    [HttpGet("{id:int}")]
    [ProducesResponseType(typeof(ClaimDto), StatusCodes.Status200OK)]
    [ProducesResponseType(StatusCodes.Status404NotFound)]
    [ProducesResponseType(StatusCodes.Status401Unauthorized)]
    public async Task<ActionResult<ClaimDto>> GetClaim(int id)
    {
        var claim = await _claimsService.GetByIdAsync(id);
        return claim is null ? NotFound() : Ok(claim);
    }
}
```

### Service Rules
```csharp
public class ClaimsService : IClaimsService
{
    private readonly IClaimsRepository _repo;
    private readonly IAuditService _audit;
    private readonly ICurrentUserService _currentUser;

    public ClaimsService(IClaimsRepository repo, IAuditService audit, ICurrentUserService currentUser)
    {
        _repo = repo;
        _audit = audit;
        _currentUser = currentUser;
    }

    /// <summary>Retrieves claim by ID with PHI audit logging.</summary>
    public async Task<ClaimDto?> GetByIdAsync(int claimId)
    {
        await _audit.LogAsync(_currentUser.UserId, "READ", "Claim", claimId);
        var entity = await _repo.GetByIdAsync(claimId);
        return entity is null ? null : MapToDto(entity);
    }

    // Private mapper — never expose EF entities at API boundary
    private static ClaimDto MapToDto(Claim entity) => new()
    {
        ClaimId = entity.ClaimId,
        Status = entity.Status,
        // Map ONLY what the client needs — minimum necessary
    };
}
```

### Async Rules
- Every public method that does I/O must be async Task<T>
- Never use .Result, .Wait(), or .GetAwaiter().GetResult() — deadlocks in ASP.NET
- ConfigureAwait(false) on all library code (not needed in ASP.NET Core)
- Cancellation tokens on long operations: GetAllAsync(CancellationToken ct = default)

### DTO Rules
- Input DTOs: use DataAnnotations for validation
  ```csharp
  public record SubmitClaimRequest(
      [Required] int MemberId,
      [Required][StringLength(10)] string ProcedureCode,
      [Required] DateOnly ServiceDate,
      [Range(0.01, 999999.99)] decimal Amount
  );
  ```
- Output DTOs: use record types, never expose EF entities
- Never use `dynamic` or `object` return types

### Dependency Injection Registration (Program.cs pattern)
```csharp
// Always register interface → implementation
builder.Services.AddScoped<IClaimsService, ClaimsService>();
builder.Services.AddScoped<IClaimsRepository, ClaimsRepository>();
// Never new up services inside other services
```

---

## HIPAA Compliance (.NET 8 Specific)

### PHI in Error Responses
```csharp
// ❌ WRONG — leaks PHI to client
return BadRequest($"Member {member.SSN} is not eligible");

// ✅ CORRECT — generic client message, detail in server log
_logger.LogWarning("Member {MemberId} eligibility check failed", memberId); // MemberId only, not SSN
return BadRequest("Member is not eligible for this claim.");
```

### Minimum Necessary in EF Core
```csharp
// ❌ WRONG — loads entire entity with all PHI
var member = await _context.Members.FindAsync(id);

// ✅ CORRECT — project only needed columns
var member = await _context.Members
    .Where(m => m.MemberId == id)
    .Select(m => new MemberSummaryDto { MemberId = m.MemberId, PlanId = m.PlanId, IsActive = m.IsActive })
    .FirstOrDefaultAsync();
```

### JWT Claims for Audit
```csharp
// ICurrentUserService extracts from JWT — use this in all services
public interface ICurrentUserService
{
    int UserId { get; }
    string Role { get; }
    bool IsAuthenticated { get; }
}
```

---

## Test Framework (.NET 8 / xUnit)

```csharp
public class ClaimsServiceTests
{
    private readonly Mock<IClaimsRepository> _mockRepo;
    private readonly Mock<IAuditService> _mockAudit;
    private readonly Mock<ICurrentUserService> _mockUser;
    private readonly ClaimsService _sut;

    public ClaimsServiceTests()
    {
        _mockRepo = new Mock<IClaimsRepository>();
        _mockAudit = new Mock<IAuditService>();
        _mockUser = new Mock<ICurrentUserService>();
        _mockUser.Setup(u => u.UserId).Returns(1);
        _sut = new ClaimsService(_mockRepo.Object, _mockAudit.Object, _mockUser.Object);
    }

    [Fact]
    public async Task GetByIdAsync_ValidId_ReturnsClaimDto()
    {
        // Arrange
        var entity = new Claim { ClaimId = 1, Status = "Pending" };
        _mockRepo.Setup(r => r.GetByIdAsync(1)).ReturnsAsync(entity);

        // Act
        var result = await _sut.GetByIdAsync(1);

        // Assert
        Assert.NotNull(result);
        Assert.Equal(1, result.ClaimId);
    }

    [Fact]
    public async Task GetByIdAsync_Always_LogsAuditEvent()
    {
        _mockRepo.Setup(r => r.GetByIdAsync(It.IsAny<int>())).ReturnsAsync((Claim?)null);
        await _sut.GetByIdAsync(99);
        _mockAudit.Verify(a => a.LogAsync(1, "READ", "Claim", 99), Times.Once);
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
- Changes to JWT validation or middleware order → ask human
- New [AllowAnonymous] on any endpoint → ask human + document reason
- EF migrations on tables with > 100K rows → ask human (migration strategy)
- Any endpoint that returns PHI without audit log → STOP immediately
