# Treasury Manager

Single-company treasury kernel for INR cash. The company owns the bank accounts. A maker proposes a change, and a different checker approves it before the cash ledger moves.

The design and the original task list are in [CORE_TMS_KERNEL.md](CORE_TMS_KERNEL.md). Version 1 of that list is implemented.

## What it does

- **Cash position.** Signed-in home page. Book balance for each bank account, totals by currency, and counts of pending payments and pending tasks.
- **Bank accounts.** Checking, savings, credit, and money-market accounts. Creating an account or requesting deactivation raises a task. Approval of a new account posts the opening balance.
- **Cash ledger.** Inflows, outflows, openings, and adjustments. Debit increases cash. Credit decreases it. Running balance is the previous balance plus debit minus credit. Rows are voided, never deleted, and later balances are rebuilt in activation order.
- **Counterparties.** Customers, suppliers, and other beneficiaries. Bank-detail changes on an approved counterparty are staged and applied only after a checker approves them.
- **Payments.** A controlled release to an approved counterparty. Approval posts one outflow. Rejection posts nothing. Amount, date, account, and counterparty stay frozen after submit. Receipts and fees that have no beneficiary still use the transaction form.
- **Audit log.** Approve, reject, create, deactivation, bank-detail apply, void, and user create, with the actor and IP. Admins and auditors can read it.
- **Users.** No public sign-up. An admin creates users inside the company.

## Roles

| Role | Access |
|---|---|
| Maker | Opens accounts, posts receipts, and proposes counterparties and payments. Cannot approve their own task. |
| Checker | Approves or rejects tasks they did not make. A rejection needs a comment. |
| Admin | Creates users and can do what a checker can. Cannot approve their own task. |
| Auditor | Read-only access to accounts, the ledger, tasks, cash position, and the audit log. |

## Ledger rules

Amounts use `decimal(19,4)` and are rejected when they have more than two decimal places. The default currency is INR. Dates cannot be in the future. Each transaction reference is unique. Account approval locks the account row before it extends the balance chain, so two approvals at once still produce one consistent chain.

## Stack

- Ruby 3.4.9
- Rails 8.1
- PostgreSQL, with all tables in the `treasury` schema
- Devise for sign-in, Pundit for authorization
- Hotwire, Tailwind CSS, and the `money` gem

## Setup

PostgreSQL must be running locally and accept `postgres` / `postgres` on `127.0.0.1:5432`. Development uses the `treasury` database. Tests use `treasury_test`. Both use the `treasury` schema.

```bash
bin/setup --skip-server
bin/rails db:seed
bin/dev
```

`bin/dev` starts the Rails server and the Tailwind watcher. The app is at http://localhost:3000.

Seeded users all use the password `password123`:

| Email | Role |
|---|---|
| maker@treasury.local | maker |
| checker@treasury.local | checker |
| admin@treasury.local | admin |
| auditor@treasury.local | auditor |

After sign-in the app opens cash position.

## Tests

```bash
bin/rails test
```

## Not in this version

Bank-statement matching, NEFT/RTGS export, amount slabs with a second checker, a 13-week forecast, multi-currency wallets, multi-organization SaaS, MFA, and travel-specific work such as BSP, PNR, GST, and TCS.
