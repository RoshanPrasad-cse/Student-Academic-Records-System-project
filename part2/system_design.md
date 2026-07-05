# Part 2 — Software System Design: Architecture and Scalability

## Task 2.1 — Requirements and Architecture Choice

### a. Functional and non-functional requirements

**Functional requirements:**

1. Students must be able to log in and view their marks through the Student Portal.
2. Students must be able to enroll in courses through the Student Portal.
3. Admins must be able to create, update, and remove student, course, and faculty records through the Admin Panel.

**Non-functional requirements:**

1. The system must serve **50,000 concurrent users** during examination result publication without degrading response time. — Primarily addresses **scalability**.
2. The system must remain reachable and continue serving requests even if an individual server or service instance fails. — Primarily addresses **availability**.
3. Student marks, credentials, and personal data must be protected from unauthorized access, both in transit and at rest. — Primarily addresses **security**.

### b. Monolithic vs. microservices

| Dimension | Monolithic | Microservices |
|---|---|---|
| Independent deployment | The entire application must be rebuilt and redeployed for any change, even a small fix to one module. | Authentication, Student Portal, and Admin Panel can each be deployed, updated, or rolled back on their own schedule. |
| Fault isolation | A crash or memory leak in one module (e.g. Admin Panel) can bring down the whole process, taking Authentication and Student Portal with it. | A crash in one service does not directly crash the others; they run as separate processes and can continue serving requests independently. |
| Management complexity | Simpler to build, test, and operate initially — one codebase, one deployment pipeline, no network calls between modules. | Higher operational overhead — requires service discovery, inter-service communication, distributed monitoring, and more infrastructure to manage. |

**Recommendation:** Microservices, for SARS at 50,000 concurrent users. At this scale, the ability to scale the Student Portal independently of the Admin Panel matters, since exam-result traffic hits the Student Portal far harder than the Admin Panel. Fault isolation is also important during result publication — if the Admin Panel or Email service misbehaves under unrelated load, it should not be able to take down the student-facing login and marks-viewing path. The added management complexity is a reasonable trade-off at this scale, whereas it would be unnecessary overhead for a small, low-traffic deployment.

---

## Task 2.2 — High-Level Design

### a. Main components

| Component | Single responsibility | Interface exposed |
|---|---|---|
| **Authentication Service** | Verifies user credentials and issues/validates session or JWT tokens. | REST API (`POST /login`, `POST /logout`, `GET /validate-token`) |
| **Student Portal Service** | Lets students view their marks and enroll in courses. | REST API (`GET /marks`, `POST /enroll`) |
| **Admin Panel Service** | Lets admins manage student, course, and faculty records. | REST API (`POST/PUT/DELETE /students`, `/courses`, `/faculty`) |
| **Database (Enrollments/Students/Courses)** | Persists all academic records. | Database query interface (SQL over a connection pool) |
| **Email Notification Service** | Sends emails when marks change or enrollment occurs. | Message-queue consumer interface (subscribes to events) |

### b. Layered architecture — Student Portal module

1. **Presentation layer** — Receives HTTP requests (e.g. `GET /marks`, `POST /enroll`), validates request shape/parameters, and formats the JSON response returned to the client. It passes validated input down to the business layer and receives back plain data objects to serialize.
2. **Business layer** — Contains the actual rules: checking whether a student is allowed to enroll in a course (e.g. not already enrolled, course not full), computing derived values, and orchestrating multiple data-access calls if needed. It receives validated input from the presentation layer and calls the data access layer to read/write records, then returns domain objects (not raw rows) back up to the presentation layer.
3. **Data access layer** — Executes the actual SQL queries/updates against the database (e.g. `SELECT` marks, `INSERT` into `Enrollments`) and maps rows to domain objects. It receives simple parameters (ids, values) from the business layer and returns domain objects or raises data-level exceptions; it has no knowledge of HTTP or business rules.

### c. Scaling strategy

**Horizontal scaling** is the right choice for the web servers, not vertical scaling. A single machine has a hard ceiling on CPU/RAM no matter how much it is upgraded, and vertical scaling requires downtime to resize. Horizontal scaling — adding more web server instances behind a load balancer — lets SARS absorb the 50,000-concurrent-user spike by adding commodity instances, and just as easily removing them afterward.

**Load balancing:** the **least connections** algorithm is suitable here. Because student sessions during result publication involve uneven request costs (some students just check a login page, others pull full transcripts), round-robin can send new requests to an already-overloaded server simply because it's "next in line." Least connections instead routes each new request to whichever server currently has the fewest active connections, which keeps load evenly distributed even when request duration varies.

### d. Elasticity for cost control

Elasticity means the web-server fleet's capacity automatically grows and shrinks in response to real-time load, rather than staying fixed at either a large capacity (wasting cost) or a small one (risking overload). During a semester break, an auto-scaling policy would detect low CPU/request-rate metrics and scale the fleet down to a minimal number of instances, cutting cost. During examination result publication, the same policy detects rising CPU/request-rate/queue-length metrics and automatically launches additional instances (registering them with the load balancer) to absorb the 50,000-user spike — then scales back down once the spike passes.

### e. Session affinity problem

**Problem:** this is a **session affinity (sticky session) problem**. Because each web server keeps sessions only in its own local memory, a login handled by Server A exists only on Server A. If the load balancer (using round-robin) routes the student's very next request to Server B, Server B has no record of that session and treats the student as unauthenticated, effectively logging them out mid-use.

**Strategy 1 — change how the load balancer routes requests (sticky sessions):** configure the load balancer to route all requests from a given client to the same server for the life of their session (e.g. via a cookie or client-IP hash), instead of spreading them round-robin. *Trade-off:* this reduces the effectiveness of load balancing — if many "sticky" clients land on the same server, load can become uneven, and if that specific server fails, every session pinned to it is lost, hurting fault tolerance.

**Strategy 2 — change where sessions are stored (centralized session store):** move session data out of each web server's local memory into a shared store (e.g. a dedicated in-memory data store reachable by every server), so any server can service any request regardless of which server handled the login. *Trade-off:* this adds infrastructure — every request now needs an extra network round trip to fetch/validate the session — increasing latency slightly and creating a new component whose own availability the whole system now depends on.

---

## Task 2.3c/2.3d note

See `singleton_demo.py` and `observer_demo.py` for the runnable implementations, and `lld_classes.py` for the `Student`/`Enrollment`/`EnrollmentRepository` design (Task 2.3a–b).

## Task 2.4 — Redundancy and Fault Tolerance

### a. Database redundancy

Data would be replicated across servers using **primary-replica replication**: all writes go to a single primary, which then propagates every committed change to one or more replicas. Read requests can be distributed across the replicas (and optionally the primary) to spread load, while all write requests must still go to the primary, since it is the single source of truth. If the primary fails, one replica is promoted to become the new primary, and write traffic is redirected to it; without this replication, a primary failure would mean total data loss for anything not yet backed up, and the whole system would be unable to serve reads or writes until it was manually restored.

### b. Fault isolation via microservices

**Property:** **fault isolation** (also called failure containment) — because the Student Portal and Email Notification service are deployed as independent processes with no shared memory or shared failure domain, a crash inside the Email Notification service does not corrupt or halt the Student Portal's process.

In a **monolithic** design, the same failure would likely bring the whole application down: if sending an email throws an unhandled exception (or hangs) inside the same process and thread that is also serving the marks-view/enroll request, that one failure can crash or block the shared process, taking every feature down with it — there is no process boundary to contain the damage.

**What the Student Portal's code must do differently:** at the call site where the Student Portal would normally call the Email Notification service, it must not make a **direct, blocking, synchronous call and wait on its result**. Instead it should treat that call as *optional and failure-tolerant* — for example, wrapping the call in a **circuit breaker pattern**, where the call site checks whether the email path has been failing and, if so, skips it immediately (returning a fallback/no-op) rather than waiting on a call that may hang or throw. This way, a failing or slow Email service can never block or crash the thread that is also responsible for returning marks or confirming an enrollment.

### c. Synchronous replication trade-offs

**Write latency trade-off:** with synchronous replication, every write's latency now includes the round trip to the replica and back, since the primary cannot confirm the write to the application until the replica has acknowledged it. This makes each write slower than **asynchronous** replication, where the primary confirms the write immediately and forwards it to the replica in the background — asynchronous writes are faster but can lose the most recent transactions if the primary crashes before forwarding them.

**If the primary crashes before the replica receives the last committed transaction:**

- **(i) What the replica holds at failover:** because replication is synchronous, every write that the primary had already *confirmed to the application* was, by definition, already acknowledged by the replica before that confirmation was given. So the replica holds all transactions that were successfully confirmed to any client; only a transaction that was *in flight* (not yet confirmed) at the moment of the crash could be missing, and if it was never confirmed, it isn't a "committed" transaction from the application's point of view.
- **(ii) What a student reads from the newly promoted replica:** the student sees exactly the data as of the last transaction that was confirmed back to the application before the crash — i.e., no acknowledged write is lost, though nothing beyond that point exists yet.
- **(iii) What the DBA must do before declaring full consistency:** confirm the promoted replica's data is intact and matches the primary's last known state (checking the write-ahead/binary log for any gap), redirect all write traffic to the newly promoted replica, and then provision a brand-new replica (or restore the old primary once repaired) to restore full redundancy before the system is considered fully consistent and fault-tolerant again.
