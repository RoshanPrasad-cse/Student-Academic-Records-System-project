# Part 2 — Software System Design: Architecture and Scalability

## Architecture decisions (Task 2.1)

SARS is designed as a **microservices architecture** (Authentication,
Student Portal, Admin Panel as independently deployable services), rather
than a monolith. At the 50,000-concurrent-user scale required during
result publication, independent scaling of the Student Portal and fault
isolation from the Admin Panel and Email Notification service outweigh
the added operational complexity. Full reasoning, the requirements list,
and the monolith-vs-microservices comparison are in `system_design.md`
(Task 2.1).

The high-level component breakdown, the layered design of the Student
Portal, the horizontal-scaling/load-balancing/elasticity strategy, and the
session-affinity problem and its two resolution strategies are all
documented in `system_design.md` (Task 2.2).

## SOLID application (Task 2.3a-b)

`lld_classes.py` defines `Student`, `Enrollment`, and the
`EnrollmentRepository` interface:

- **SRP** — `Student` and `Enrollment` each hold only their own data and
  behaviour; neither contains email-sending logic.
- **OCP** — `Enrollment` is open for extension (e.g. a future
  `WaitlistedEnrollment` subclass) without modifying its existing code.
- **LSP** — any subclass of `Enrollment` must remain substitutable
  wherever an `Enrollment` is expected.
- **ISP** — `EnrollmentRepository` exposes only the methods enrollment
  logic actually needs (`get_by_student`, `get`, `save`, `delete`) —
  nothing unrelated to enrollments is bolted on.
- **DIP** — business logic depends on the abstract `EnrollmentRepository`
  interface, never on a concrete database class directly; concrete
  database implementations depend on (implement) this interface instead.

## Singleton pattern (Task 2.3c)

`singleton_demo.py` implements `DatabaseConnection` as a thread-safe
Singleton using **double-checked locking**: the instance is checked once
without the lock (fast path), and re-checked inside the lock before
construction, so exactly one instance is ever created even when many
threads call it concurrently. Run it directly to see 20 threads all
receive references to the identical instance:

```
python3 singleton_demo.py
```

A comment in the file explains why naive lazy initialisation without a
lock can create two instances: two threads can both pass the
unguarded `if instance is None` check before either one has assigned the
instance, and both then construct their own separate object.

## Observer pattern (Task 2.3d)

`observer_demo.py` implements `MarksUpdateNotifier` (subject) with two
observers, `EmailNotifier` and `AuditLogNotifier`. The Admin Panel only
ever calls `notifier.notify_marks_updated(student_id, new_marks)` — it
never references `EmailNotifier` or `AuditLogNotifier` directly. This
keeps the Admin Panel loosely coupled from the notification services:
new observers can be registered (or existing ones deregistered) at
runtime with zero changes to the Admin Panel's code. Run it directly to
see both observers fire, then see audit logging skipped after it is
deregistered:

```
python3 observer_demo.py
```

## Redundancy and fault tolerance (Task 2.4)

Database-tier redundancy (primary-replica replication and failover),
the specific microservices property that prevents an Email Notification
failure from taking down the Student Portal (fault isolation) together
with the call-site pattern required to achieve it (treating the email
call as non-blocking/circuit-breaker-guarded rather than a direct
synchronous call), and the full trade-off analysis of synchronous vs.
asynchronous primary-replica replication (write latency, replica state at
failover, and the DBA's recovery steps) are documented in
`system_design.md` (Task 2.4).
