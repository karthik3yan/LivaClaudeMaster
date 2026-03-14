# CHANGES.md — Health Insurance Application Change Log
# Format: Most recent entry at TOP
# Maintained by: Claude Code (document-agent / claude-haiku-4-5-20251001)
# Do not edit manually — use /document command to append entries

---

## How to Read This Log

Each entry covers one Change Request (CR) from analysis through deployment.
- **Non-technical summary** — for business stakeholders
- **Technical summary** — for developers picking up this codebase
- **HIPAA & Security** — for compliance audits
- **How to verify** — for QA and UAT

---

<!-- New entries are inserted above this line by /document command -->

## EXAMPLE-001 — Example Entry (Template Reference)
**Date:** 2026-01-01
**Status:** APPROVED
**Branch:** feature/CR-0001-example
**Models used:** claude-opus-4-5 (Analyse/Plan/Review) · claude-sonnet-4-5 (Implement/Tests) · claude-haiku-4-5-20251001 (Build/Docs)

### Summary (Non-Technical)
This change updated the claims submission form to require a prior authorisation number
for certain procedure codes. Members submitting claims for these procedures will now see
a new required field. Claims without a valid prior auth number will be rejected at submission.

### Technical Summary
Added PriorAuthNumber field to ClaimSubmission form and ClaimSubmitDto. Updated
ClaimsService.ValidateClaim() to call PriorAuthService.IsRequired(procedureCode) and
validate the supplied auth number. Updated dbo.Claims table with nullable PriorAuthNumber column.

### Files Changed
| File | Action | Description |
|------|--------|-------------|
| /Pages/Claims/ClaimSubmission.aspx | MODIFIED | Added PriorAuthNumber input field |
| /Pages/Claims/ClaimSubmission.aspx.vb | MODIFIED | Added validation in btnSubmit_Click |
| /App_Code/Services/ClaimsService.vb | MODIFIED | Added prior auth validation logic |
| /App_Code/DAL/ClaimsDAL.vb | MODIFIED | Updated INSERT to include PriorAuthNumber |
| /Migrations/20260101_1200_AddPriorAuthToClaimsTable.sql | CREATED | DB migration |
| /Tests/ClaimsServiceTests.vb | MODIFIED | Added 6 new test cases |

### Database Changes
- Added column: dbo.Claims.PriorAuthNumber (NVARCHAR(50), nullable)
- Migration file: /Migrations/20260101_1200_AddPriorAuthToClaimsTable.sql
- Rollback: ALTER TABLE dbo.Claims DROP COLUMN PriorAuthNumber

### Test Results
| Metric | Value |
|--------|-------|
| Tests added | 6 |
| Total tests passing | 147 |
| New code coverage | 88% |
| HIPAA boundary tests | 2 |

### HIPAA & Security
| Check | Result |
|-------|--------|
| PHI involved | No — PriorAuthNumber is not PHI |
| Audit log updated | Yes — claim submission event logged |
| Security review | PASS |
| HIPAA review | PASS |

### Warnings
None

### How to Verify
1. Log in as a Member user
2. Navigate to Claims → Submit New Claim
3. Enter a procedure code that requires prior auth (e.g. CPT 27447)
4. Observe: Prior Auth Number field appears as required
5. Submit without auth number → expect validation error
6. Submit with valid auth number → claim submits successfully
7. Check dbo.Claims — confirm PriorAuthNumber populated correctly

### Rollback Instructions
1. Revert branch: `git revert [commit-hash]`
2. Run rollback SQL: `ALTER TABLE dbo.Claims DROP COLUMN PriorAuthNumber`
3. Redeploy previous build
4. Verify claims form no longer shows prior auth field
