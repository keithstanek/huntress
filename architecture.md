# Architecture

Casebook is a demo SOC console. An agent investigates security signals, cites its evidence, and hands off to an analyst when it should. All data is fictional.

## Principles

- **Show the work.** Every finding links to stored telemetry the agent actually retrieved.
- **Code decides autonomy, not the model.** The agent recommends. A policy in code decides whether a case may close.
- **Failure means a person looks.** Errors, timeouts, refusals and bad output all end in the review queue, never in "benign".
- **Assume hostile input.** Attackers write much of the telemetry the agent reads.

## Stack

| Layer | Choice | Why |
|---|---|---|
| Web | Rails 8.1, Hotwire, Tailwind | Live pages without a separate front-end app |
| Jobs | Sidekiq on Redis | Investigations are slow background work |
| Data | Postgres | Row-level security, and JSONB for raw events |
| Agent | Claude API (official Ruby SDK), or a rules baseline | Same interface, so evals can compare them |

## Flow

```mermaid
flowchart LR
  S[Signal] --> J[Sidekiq job]
  J --> R[Runner]
  R <--> E[Engine: Claude or baseline]
  R <--> T[Read-only toolbox]
  T --> DB[(Postgres, tenant scope)]
  R --> V[Verdict validator]
  V -->|valid| P[Disposition policy]
  V -->|invalid| H[Analyst review]
  P -->|benign, 85%+, no injection, not critical| C[Closed]
  P -->|anything else| H
  H --> A[Approve or reject actions]
```

| Piece | File |
|---|---|
| Loop, limits, persistence | `app/agents/agent/runner.rb` |
| Tools | `app/agents/agent/toolbox.rb` |
| Output checks | `app/agents/agent/verdict_validator.rb` |
| Close or escalate | `app/agents/agent/disposition.rb` |
| Injection scan | `app/agents/agent/injection_scan.rb` |
| Engines | `app/agents/agent/engines/` |
| Tenant scope | `app/models/tenant_scope.rb` |
| Labeled cases and evals | `lib/scenarios/library.rb`, `lib/evals.rb` |

## Security

- **Tenant isolation has two barriers.** Tools filter by the signal's tenant, which the model never supplies. Behind that, Postgres row-level security returns nothing outside the current scope. Superusers bypass row-level security, so deploys refuse to start with one.
- **Prompt injection is contained, not solved.** Telemetry is labeled untrusted, and a pattern scan flags text aimed at the agent. Neither is reliable alone. The real limits are read-only tools, the validator, and human approval of every action.
- **The audit log is append-only.** A database trigger rejects edits and deletes.
- **Pages** escape all telemetry and run under a strict content security policy.

## Limits per investigation

10 turns, 20 tool calls, 240 seconds, $0.75. The time limit is checked before each tool call, so a model request already in progress can run past it. A run abandoned by its worker goes to review the next time a job starts, once it is 10 minutes old.

## Evals

15 labeled cases run through the full pipeline in throwaway tenants. The number to watch is **threats called benign**, because that error hides an intrusion. The baseline gets 12 of 15 and calls 2 of 8 threats benign. It misses only the three cases written to defeat simple rules.

## Tradeoffs and gaps

- **15 cases is a smoke test**, not proof of quality. The same person wrote the rules and the cases, which flatters the baseline.
- **The loop is hand-written** instead of using a managed agent service, because every tool call needs tenant scoping, budgets and logging.
- **A crashed run isn't resumed.** It goes to a person. Resuming would need the model conversation to be stored.
- **There are no accounts.** Visitors pick a role. Production would use SSO and map analysts to tenants.
- **Live updates re-fetch the page.** This keeps permissions in one place and costs more requests than streaming fragments.
