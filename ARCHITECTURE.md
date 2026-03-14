# ARCHITECTURE.md — Health Insurance App System Map
# Claude reads this instead of scanning 200 files.
# Keep this file updated whenever new modules or files are added.

## Module → File Map

### CLAIMS MODULE
```
Entry (ASPX):     /Pages/Claims/ClaimSubmission.aspx
Code-behind:      /Pages/Claims/ClaimSubmission.aspx.vb
Entry (.NET):     /Controllers/ClaimsController.cs
Service:          /App_Code/Services/ClaimsService.vb     | /Services/ClaimsService.cs
Repository:       /App_Code/DAL/ClaimsDAL.vb              | /Repositories/ClaimsRepository.cs
Models:           /App_Code/Models/Claim.vb               | /Models/Claim.cs
ViewModels:       /Models/ViewModels/ClaimViewModel.cs
Views (MVC):      /Views/Claims/
Tests:            /Tests/ClaimsServiceTests.vb            | /Tests/ClaimsServiceTests.cs
Database tables:  dbo.Claims, dbo.ClaimLines, dbo.ClaimStatus, dbo.ClaimHistory
Stored procs:     usp_GetClaimById, usp_InsertClaim, usp_UpdateClaimStatus
```

### ENROLLMENT MODULE
```
Entry (ASPX):     /Pages/Enrollment/NewMember.aspx
Code-behind:      /Pages/Enrollment/NewMember.aspx.vb
Entry (.NET):     /Controllers/EnrollmentController.cs
Service:          /App_Code/Services/EnrollmentService.vb  | /Services/EnrollmentService.cs
Repository:       /App_Code/DAL/EnrollmentDAL.vb           | /Repositories/EnrollmentRepository.cs
Models:           /App_Code/Models/Member.vb               | /Models/Member.cs
ViewModels:       /Models/ViewModels/EnrollmentViewModel.cs
Tests:            /Tests/EnrollmentServiceTests.cs
Database tables:  dbo.Members, dbo.Dependents, dbo.Enrollments, dbo.Plans
Stored procs:     usp_EnrollMember, usp_GetMemberById, usp_UpdateMemberPlan
```

### BILLING MODULE
```
Entry (ASPX):     /Pages/Billing/InvoiceList.aspx
Code-behind:      /Pages/Billing/InvoiceList.aspx.vb
Entry (.NET):     /Controllers/BillingController.cs
Service:          /App_Code/Services/BillingService.vb     | /Services/BillingService.cs
Repository:       /App_Code/DAL/BillingDAL.vb              | /Repositories/BillingRepository.cs
Models:           /App_Code/Models/Invoice.vb              | /Models/Invoice.cs
Tests:            /Tests/BillingServiceTests.cs
Database tables:  dbo.Invoices, dbo.Payments, dbo.Premiums
Stored procs:     usp_GetInvoicesByMember, usp_RecordPayment
```

### MEMBERS MODULE
```
Entry (.NET):     /Controllers/MembersController.cs
Service:          /Services/MemberService.cs
Repository:       /Repositories/MemberRepository.cs
Models:           /Models/Member.cs, /Models/Dependent.cs
ViewModels:       /Models/ViewModels/MemberViewModel.cs
Tests:            /Tests/MemberServiceTests.cs
Database tables:  dbo.Members, dbo.Dependents, dbo.MemberPlans
```

### PROVIDERS MODULE
```
Entry (.NET):     /Controllers/ProvidersController.cs
Service:          /Services/ProviderService.cs
Repository:       /Repositories/ProviderRepository.cs
Models:           /Models/Provider.cs
Tests:            /Tests/ProviderServiceTests.cs
Database tables:  dbo.Providers, dbo.ProviderNetworks, dbo.ProviderSpecialties
```

---

## Shared / Cross-Cutting Components

### ALWAYS read these before changing anything:
```
AuditLogger:      /App_Code/Shared/AuditLogger.vb        | /Services/AuditService.cs
                  → Called on every PHI read/write
                  → Signature: AuditLogger.Log(userId, action, entityType, entityId)

MemberValidator:  /App_Code/Shared/MemberValidator.vb    | /Services/MemberService.cs
                  → Eligibility checks before claim processing
                  → Signature: ValidateEligibility(memberId, serviceDate) → bool

AuthHelper:       /App_Code/Shared/AuthHelper.vb         | /Helpers/AuthHelper.cs
                  → Role checks: IsAdmin(), IsAdjudicator(), IsMember()
                  → Used on EVERY page/endpoint

DBHelper:         /App_Code/DAL/DBHelper.vb              | /Data/AppDbContext.cs
                  → Single connection factory — never open connections elsewhere

EmailService:     /App_Code/Shared/EmailService.vb       | /Services/EmailService.cs
                  → All outbound email goes through here — never use SmtpClient directly

CacheHelper:      /App_Code/Shared/CacheHelper.vb        | /Helpers/CacheHelper.cs
                  → Redis cache wrapper — use for plan lookups and formulary data

ErrorHandler:     /App_Code/Shared/ErrorHandler.vb       | /Middleware/ErrorHandlerMiddleware.cs
                  → Global exception handler — strips PHI before logging
```

---

## Database Schema Quick Reference

### Key Relationships
```
Members (1) ──── (M) Dependents
Members (1) ──── (M) Enrollments ──── (1) Plans
Members (1) ──── (M) Claims
Claims  (1) ──── (M) ClaimLines
Claims  (1) ──── (1) ClaimStatus
Members (1) ──── (M) Invoices
Invoices(1) ──── (M) Payments
Providers(1) ─── (M) ProviderNetworks
```

### Encryption Note
```
Columns encrypted at rest (never SELECT * on these tables):
  dbo.Members:  SSN, DOB, Address, Phone, Email
  dbo.Claims:   DiagnosisCode, MemberSSN
Always use the specific stored procs — they handle decryption safely.
```

---

## Environment Configuration

### Connection Strings Location
```
ASPX/VB.NET:  /Web.config            → <connectionStrings> section
.NET 8:       /appsettings.json      → "ConnectionStrings": { "DefaultConnection": ... }
.NET MVC:     /appsettings.json      → same as above
```

### App Settings Keys (Reference)
```
ClaimsTimingLimit:    365          # Days — claims beyond this are auto-denied
MaxDependents:        9            # Max dependents per member
PriorAuthRequired:    true/false   # Toggle for prior auth validation
AuditLogLevel:        PHI|ALL      # What AuditLogger captures
```

---

## Known Technical Debt (Claude must NOT make worse)
- [List specific areas of the codebase that are fragile]
- Example: BillingService.CalculatePremium() — complex logic, 400 lines, do not refactor without explicit CR
- Example: ClaimsDAL.GetClaimsByDate() — known N+1 query, fix is scheduled for CR-2100
- Example: MemberValidator is not thread-safe — do not add async overloads without review
