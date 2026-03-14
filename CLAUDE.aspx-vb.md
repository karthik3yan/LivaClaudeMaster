# CLAUDE.md — Health Insurance Portal (ASPX / VB.NET)
# Stack: ASP.NET Web Forms · VB.NET · .NET Framework 4.8 · SQL Server · IIS

## Project Identity
- **App Name:** [Fill in — e.g. Claims Portal]
- **Framework:** ASP.NET Web Forms / .NET Framework 4.8
- **Language:** VB.NET
- **Database:** SQL Server [version]
- **Deployment:** IIS [version] on Windows Server [version]
- **Repository:** [git remote URL]

---

## Architecture Map

### Entry Points
- Application startup:  /Global.asax, /Global.asax.vb
- Shared config:        /Web.config
- Shared base page:     /App_Code/Shared/BasePage.vb  ← ALL pages inherit this

### Module Folders
- Claims:       /Pages/Claims/
- Enrollment:   /Pages/Enrollment/
- Billing:      /Pages/Billing/
- Members:      /Pages/Members/
- Providers:    /Pages/Providers/
- Admin:        /Pages/Admin/
- Reports:      /Pages/Reports/

### Code Structure (per module)
- [Module].aspx              → HTML markup only
- [Module].aspx.vb           → UI event handlers ONLY (no business logic here)
- /App_Code/Services/        → All business logic
- /App_Code/DAL/             → All database access
- /App_Code/Models/          → VB.NET classes (entities, DTOs)
- /App_Code/Shared/          → Cross-cutting: logging, auth, email, cache
- /Controls/                 → Reusable .ascx user controls
- /Tests/                    → All unit tests

### Shared Components (read before touching anything)
| File | Purpose | Signature |
|------|---------|-----------|
| /App_Code/Shared/AuditLogger.vb | PHI audit logging | AuditLogger.Log(userId As Integer, action As String, entityType As String, entityId As Integer) |
| /App_Code/Shared/AuthHelper.vb | Role checks | AuthHelper.IsAdmin() / IsAdjudicator() / IsMember() / RequireRole(role) |
| /App_Code/Shared/ErrorHandler.vb | Exception handling | ErrorHandler.Log(ex As Exception) / ErrorHandler.LogAndRedirect(ex, page) |
| /App_Code/DAL/DBHelper.vb | DB connection factory | DBHelper.GetConnection() As SqlConnection |
| /App_Code/Shared/EmailService.vb | All outbound email | EmailService.Send(to, subject, body, isHtml) |
| /App_Code/Shared/CacheHelper.vb | Redis/memory cache | CacheHelper.Get(Of T)(key) / CacheHelper.Set(key, value, minutes) |

---

## Build & Run Commands

```bash
# Build (Debug)
msbuild HealthInsurance.sln /p:Configuration=Debug /p:Platform="Any CPU" /v:m

# Build (Release)
msbuild HealthInsurance.sln /p:Configuration=Release /p:Platform="Any CPU"

# Run tests
vstest.console.exe Tests\bin\Debug\HealthInsurance.Tests.dll /Logger:trx /ResultsDirectory:TestResults\

# Publish to folder
msbuild HealthInsurance.sln /p:Configuration=Release /p:DeployOnBuild=true /p:PublishUrl=C:\Publish\

# Clean build
msbuild HealthInsurance.sln /t:Clean,Build /p:Configuration=Debug
```

---

## VB.NET Coding Standards

### Page Code-Behind Rules
- Code-behind (.aspx.vb) contains ONLY:
  - Page_Load handler
  - Button click handlers
  - Validation event handlers
  - Calls to Services — never direct DB calls
- Maximum 30 lines per event handler
- Always check authentication in Page_Load BEFORE any logic:
  ```vb
  Protected Sub Page_Load(sender As Object, e As EventArgs) Handles Me.Load
      AuthHelper.RequireRole("Adjudicator")
      If Not IsPostBack Then
          LoadData()
      End If
  End Sub
  ```

### Service Layer Rules
```vb
' All public methods need XML doc comments
''' <summary>
''' Retrieves a claim by its identifier.
''' </summary>
''' <param name="claimId">The unique claim identifier.</param>
''' <returns>ClaimModel or Nothing if not found.</returns>
Public Function GetClaimById(claimId As Integer) As ClaimModel
    AuditLogger.Log(HttpContext.Current.Session("UserId"), "READ", "Claim", claimId)
    Return _claimsDAL.GetById(claimId)
End Function
```

### DAL Rules
```vb
' Always parameterised — never string concat SQL
Public Function GetClaimById(claimId As Integer) As ClaimModel
    Using conn As New SqlConnection(DBHelper.GetConnectionString())
        Using cmd As New SqlCommand("usp_GetClaimById", conn)
            cmd.CommandType = CommandType.StoredProcedure
            cmd.Parameters.Add("@ClaimId", SqlDbType.Int).Value = claimId
            conn.Open()
            ' ... read and return
        End Using
    End Using
End Function
```

### Error Handling Pattern
```vb
Try
    ' operation
Catch ex As SqlException
    ErrorHandler.Log(ex)
    Throw New ApplicationException("Database error retrieving claim.", ex)
Catch ex As Exception
    ErrorHandler.Log(ex)
    Throw
End Try
```

### Naming Conventions
- Classes and Public methods: PascalCase
- Private fields: _camelCase
- Local variables: camelCase
- Constants: ALL_CAPS_SNAKE
- Async methods: PascalCaseAsync (e.g. GetClaimAsync)
- Boolean properties: IsActive, HasDependents, CanSubmitClaim

---

## HIPAA Compliance (VB.NET Specific)

### PHI Fields in this app
- Members table: SSN, DateOfBirth, FirstName, LastName, Address, Phone, Email
- Claims table: DiagnosisCode, ProcedureCode, MemberSSN
- Never use these fields in:
  - Response.Write() or Label.Text directly from DB
  - Dim msg As String = "Error for member " & member.SSN  ← NEVER
  - Session logging or error logging

### Required pattern for PHI access
```vb
' 1. Check auth first
AuthHelper.RequireRole("Adjudicator")
' 2. Log the access
AuditLogger.Log(userId, "READ_PHI", "Member", memberId)
' 3. Fetch minimum necessary columns
Dim member = _memberDAL.GetMemberSummary(memberId)  ' not GetMemberFull
' 4. Render safely
lblName.Text = Server.HtmlEncode(member.DisplayName)  ' NOT member.SSN
```

---

## Test Framework (VB.NET)

```vb
' Test class structure
<TestClass>
Public Class ClaimsServiceTests
    Private _service As ClaimsService
    Private _mockDAL As Mock(Of IClaimsDAL)

    <TestInitialize>
    Public Sub Setup()
        _mockDAL = New Mock(Of IClaimsDAL)()
        _service = New ClaimsService(_mockDAL.Object)
    End Sub

    <TestMethod>
    Public Sub GetClaimById_ValidId_ReturnsClaimModel()
        ' Arrange
        Dim expected = New ClaimModel With {.ClaimId = 1, .Status = "Pending"}
        _mockDAL.Setup(Function(d) d.GetById(1)).Returns(expected)
        ' Act
        Dim result = _service.GetClaimById(1)
        ' Assert
        Assert.IsNotNull(result)
        Assert.AreEqual(1, result.ClaimId)
    End Sub
End Class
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
- Any HIPAA question not covered above → ask human
- Changes to AuthHelper or session management → ask human
- DB changes beyond what plan.md describes → ask human
- Any page that becomes accessible without login → STOP immediately
