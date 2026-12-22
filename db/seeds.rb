# Safe to run on every deploy: it only fills an empty database.
Demo.seed! if Tenant.none?
Evals.run!("baseline") if EvalRun.none?
