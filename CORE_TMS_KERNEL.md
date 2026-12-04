# Core TMS kernel

**Status:** approved for implementation  
**Scope:** single-company treasury kernel on the existing Rails ledger  
**Out of this document:** BIT-specific work (BSP, PNR, GST/TCS, tour bookings), SaaS multi-tenancy, bank-statement rec, NEFT export

Import the task list into a GitHub Project from [`github-project-import.csv`](github-project-import.csv) (instructions at the end).

---

## Goal

Turn the current personal cash book into a **company treasury kernel**:

1. The company owns the cash, not a login
2. Segregation of duties (maker ≠ checker)
3. Bank account master
4. Counterparty / beneficiary master (dual control on bank-detail change)
5. Payment is a controlled **release**, then posts to the cash ledger
6. Cash position (what is in each bank now)
7. Audit trail
8. Invite-only users

Keep the existing ledger math, `Task` engine, pessimistic locking, void, INR 2-decimal rules, and `Transactions::Creator` / `BalanceCalculator` / `Voider` / `Adjuster`.

```mermaid
flowchart LR
  Maker --> Pay[Payment / Counterparty / Account]
  Pay --> Task[Pending Task]
  Task --> Checker
  Checker -->|approve| Ledger[Cash ledger + balance chain]
  Checker -->|reject| NoOp[No ledger movement]
  Ledger --> Dash[Cash position]
```

**Success:** a maker opens a bank account and proposes a payment to a supplier; a **different** checker approves both in the UI; cash position updates; an auditor can see it and cannot approve; no public sign-up; the concurrency test still passes.

---

## Roles

| Role | Can |
|---|---|
| `maker` | Open accounts, post receipts, propose payments and counterparties |
| `checker` | Approve/reject tasks they did **not** make |
| `admin` | Users + everything a checker can; still **cannot self-approve** |
| `auditor` | Read-only: accounts, ledger, tasks, cash position, audit log |

`User#admin?` becomes `role == "admin"`. Migrate `admin: true` → `admin`, everyone else → `maker`.

---

## Data model

```
Organization
  has_many :users, :accounts, :counterparties, :payments, :audit_logs

User
  belongs_to :organization
  role: maker | checker | admin | auditor

Account
  belongs_to :organization
  belongs_to :created_by, class_name: User
  # remove belongs_to :user as owner

Counterparty
  belongs_to :organization, :created_by
  kind, name, bank_name, account_number, ifsc, currency
  status UNDER_REVIEW | APPROVED | REJECTED | PENDING_BANK_CHANGE
  pending_bank_details jsonb

Payment
  belongs_to :organization, :account, :counterparty, :created_by
  amount decimal(19,4), currency, payment_date, description, reference
  status PENDING | APPROVED | REJECTED
  has_one :transaction

Task.ACTIONS += PAY, CHANGE_BANK
```

Ledger `Transaction` stays. Inflows still use `Transactions::Creator`. Supplier payouts go through `Payment`. Keep the current transaction form for INFLOW and for OUTFLOW without a counterparty (fees, transfers).

`Task` stays generic: each taskable implements `task_approved!` / `task_rejected!`.

---

## In scope (v1)

- Single `Organization` (seed one; no org switcher)
- Company-owned bank accounts; drop owner-only policy
- Checker UX: pending banner, Approve/Reject on the record, Tasks nav for checkers
- Seeds: maker, checker, admin
- Counterparties with CREATE + CHANGE_BANK tasks
- Payments (`PAY`) that post one OUTFLOW on approve using the existing lock/balance path — **no second Transaction Task**
- Cash position dashboard as signed-in landing page
- `AuditLog` (actor, action, auditable, org, changeset, IP, time)
- Remove public Sign up; admin creates users

## Out of scope

| Later | Bucket |
|---|---|
| Bank statement CSV + matching | Core v2 |
| NEFT/RTGS file + UTR | Core v2 |
| Amount slabs / two checkers | Core v2 |
| Multi-currency wallets, FX deals | Core v2 / BIT |
| Multi-org SaaS tenancy | After 2–3 private instances |
| MFA | Security hardening |
| BSP, PNR, GST, TCS, tour files | BIT |
| 13-week forecast | Core v2 |

---

## Risks

- `accounts.user_id` is used in policies, scopes, fixtures, and `current_user.accounts.build`. Backfill `created_by` and switch create to `organization.accounts.build(created_by: current_user)`.
- Payment posting must use `account.lock!` and locking reads inside the critical section (same as `BalanceCalculator`).
- Fixtures and the concurrency test must create/use an organization.

---

## Task list

IDs are stable for GitHub import. Status starts as **Todo**. Estimate is story points.

### Foundation

| ID | Title | Est | Depends |
|---|---|---|---|
| TMS-1 | Add Organization and backfill a single company | 3 | — |
| TMS-2 | Add User.role; migrate admin boolean | 2 | TMS-1 |
| TMS-3 | Move Account ownership to organization + created_by | 5 | TMS-1, TMS-2 |
| TMS-4 | Scope all records and queries to the current user's organization | 3 | TMS-3 |

### Access and policies

| ID | Title | Est | Depends |
|---|---|---|---|
| TMS-5 | Role-based policies for maker, checker, admin, auditor | 5 | TMS-2, TMS-4 |
| TMS-6 | Task review: checker or admin, never the maker | 2 | TMS-5 |
| TMS-7 | Disable public registration; keep admin user create | 2 | TMS-5 |

### Checker UX

| ID | Title | Est | Depends |
|---|---|---|---|
| TMS-8 | Pending-task banner on account, payment, and counterparty show | 3 | TMS-6 |
| TMS-9 | Approve and Reject on the record page when review? | 3 | TMS-8 |
| TMS-10 | Tasks nav and pending badge for checkers and admins | 1 | TMS-6 |
| TMS-11 | Seed maker, checker, and admin users | 1 | TMS-2 |

### Audit

| ID | Title | Est | Depends |
|---|---|---|---|
| TMS-12 | Add AuditLog model | 2 | TMS-1 |
| TMS-13 | Record approve, reject, create, deactivate, void, user create | 3 | TMS-12 |

### Counterparties

| ID | Title | Est | Depends |
|---|---|---|---|
| TMS-14 | Counterparty CRUD and CREATE maker-checker task | 5 | TMS-4, TMS-6 |
| TMS-15 | CHANGE_BANK: stage details, apply only on approve | 5 | TMS-14 |
| TMS-16 | Payments may target only APPROVED counterparties | 1 | TMS-14, TMS-17 |

### Payments

| ID | Title | Est | Depends |
|---|---|---|---|
| TMS-17 | Payment model and PAY task | 5 | TMS-3, TMS-6, TMS-14 |
| TMS-18 | Payments::Poster: one OUTFLOW, lock chain, no second Task | 5 | TMS-17 |
| TMS-19 | Freeze amount, date, and counterparty after submit | 2 | TMS-17 |
| TMS-20 | New payment action; keep inflow / fee outflow form | 2 | TMS-18 |

### Dashboard

| ID | Title | Est | Depends |
|---|---|---|---|
| TMS-21 | Cash position dashboard (balances, pending payments, pending tasks) | 3 | TMS-3 |
| TMS-22 | Redirect after sign-in to cash position | 1 | TMS-21 |

### Tests

| ID | Title | Est | Depends |
|---|---|---|---|
| TMS-23 | Organization fixtures; rewrite owner-only account tests | 3 | TMS-5 |
| TMS-24 | Tests: payment posts balance; CHANGE_BANK delayed apply | 3 | TMS-15, TMS-18 |
| TMS-25 | Tests: maker cannot approve; auditor cannot approve | 2 | TMS-6, TMS-9 |
| TMS-26 | Concurrency test uses organization; locking still holds | 3 | TMS-18 |

**Total estimate:** 69 points across 26 issues.

---

## Implementation order

1. TMS-1 → TMS-2 → TMS-3 → TMS-4  
2. TMS-5 → TMS-6 → TMS-7 → TMS-11 → TMS-10  
3. TMS-8 → TMS-9  
4. TMS-12 → TMS-13  
5. TMS-14 → TMS-15  
6. TMS-17 → TMS-18 → TMS-19 → TMS-20 → TMS-16  
7. TMS-21 → TMS-22  
8. TMS-23 → TMS-24 → TMS-25 → TMS-26  

---

## Import into a GitHub Project

File: [`github-project-import.csv`](github-project-import.csv)

1. In the repo, create labels if they do not exist: `core-tms`, `foundation`, `access`, `checker-ux`, `audit`, `counterparty`, `payments`, `dashboard`, `tests`.
2. Open the target **Project** (v2) → **…** menu → **Import items** (or Project settings → Import from CSV).
3. Upload `github-project-import.csv`.
4. Map columns:
   - `Title` → Title
   - `Body` → Body
   - `Labels` → Labels
   - `Status` → Status (match an option on your board, e.g. Todo / Backlog)
   - `Priority` → Priority (or skip if the field does not exist)
   - `Estimate` → Estimate / Story points (or skip)
5. If Status values do not match your board, change the `Status` column to your option names before import, or map Status to a draft column.

Alternatively create issues with the GitHub CLI from the repo root:

```bash
tail -n +2 github-project-import.csv | python3 - <<'PY'
# or use: gh issue create --title "..." --body "..." --label core-tms
print("Use GitHub Project CSV import, or gh issue create per row")
PY
```

Create issues then add them to the project:

```bash
gh project item-add PROJECT_NUMBER --owner OWNER --url ISSUE_URL
```
