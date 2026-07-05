# Part 1 — Relational Database Design and SQL Querying

## Task 1.1 — Normalization

### a. Partial and transitive dependencies in `StudentRecords`

Composite key: `(student_id, course_code)`.

**Partial dependencies** (a non-key attribute depends on only part of the
composite key, not the whole key):

- `student_id -> student_name`
- `student_id -> department`
- `student_id -> advisor_name`
- `student_id -> advisor_email`
- `course_code -> course_name`
- `course_code -> instructor_name`
- `course_code -> instructor_email`

**Transitive dependencies** (a non-key attribute depends on another
non-key attribute, which in turn depends on the key):

- `student_id -> advisor_name -> advisor_email`
  (`advisor_email` is transitively dependent on `student_id` through `advisor_name`)
- `course_code -> instructor_name -> instructor_email`
  (`instructor_email` is transitively dependent on `course_code` through `instructor_name`)

`enrollment_year` and `marks_obtained` are the only attributes that
depend on the **full** composite key `(student_id, course_code)`; they
have no partial or transitive dependency problem.

### b. BCNF decomposition

Every determinant below is a superkey of the table it appears in, so all
five tables are in BCNF:

| Table | Primary Key | Foreign Key(s) | Dependency / anomaly it resolves |
|---|---|---|---|
| `Advisors(advisor_name, advisor_email)` | `advisor_name` | — | Resolves the transitive dependency `student_id -> advisor_name -> advisor_email`. An advisor's email now lives in one row, so updating it no longer requires touching every student row for that advisor. |
| `Instructors(instructor_name, instructor_email)` | `instructor_name` | — | Resolves the transitive dependency `course_code -> instructor_name -> instructor_email`, for the same reason as above. |
| `Students(student_id, student_name, department, advisor_name)` | `student_id` | `advisor_name -> Advisors` | Resolves the partial dependencies `student_id -> student_name`, `student_id -> department`, `student_id -> advisor_name`. |
| `Courses(course_code, course_name, instructor_name)` | `course_code` | `instructor_name -> Instructors` | Resolves the partial dependencies `course_code -> course_name`, `course_code -> instructor_name`. A course can now exist with zero enrollments, fixing the "inserting a course requires a student to already exist" anomaly. |
| `Enrollments(student_id, course_code, enrollment_year, marks_obtained)` | `(student_id, course_code)` | `student_id -> Students`, `course_code -> Courses` | Holds only the attributes fully dependent on the whole composite key. Deleting a student's last enrollment row no longer deletes course or instructor data, since those now live in separate tables. |

This also directly fixes the three anomalies named in the prompt:
updating an advisor's email is now a single-row update in `Advisors`;
deleting a student's enrollment no longer removes course information,
since `Courses` is independent of `Enrollments`; and inserting a new
course no longer requires a student to already exist, since `Courses`
has no dependency on `Students`.

### c. Data integrity types

- **Entity integrity** — Satisfied. Every table has an explicit,
  non-null, unique primary key (`advisor_name`, `instructor_name`,
  `student_id`, `course_code`, and the composite `(student_id,
  course_code)`), so no row can lack a way to be uniquely identified.
- **Referential integrity** — Satisfied. `Students.advisor_name`,
  `Courses.instructor_name`, `Enrollments.student_id`, and
  `Enrollments.course_code` are all declared as foreign keys pointing
  at the corresponding primary keys, so it isn't possible to insert an
  enrollment for a student or course that doesn't exist.
- **Domain integrity** — Satisfied, given the column types declared in
  `schema.sql` (`INT` for ids, `VARCHAR` with sensible lengths for
  names/emails, `DECIMAL(5,2)` for marks). Without those explicit
  types and lengths, this would be violated, since the original flat
  table gave no type guarantees at all.
- **User-defined integrity** — Satisfied via the
  `CHECK (marks_obtained BETWEEN 0 AND 100)` constraint on
  `Enrollments`, which enforces the business rule that marks must fall
  in a valid range. Without this explicit check, the schema would
  violate user-defined integrity, since nothing would stop a mark of
  `-10` or `500` being inserted.

## Task 1.2 — Design decisions

- **Data types:** `INT` for `student_id`; `VARCHAR` for all names,
  emails, and codes (lengths sized generously for realistic values);
  `DECIMAL(5,2)` for `marks_obtained` so fractional marks (e.g.
  `78.50`) are stored exactly, rather than `FLOAT`, which can introduce
  rounding error.
- **Natural keys for `Advisors`/`Instructors`:** the given functional
  dependencies use `advisor_name` and `instructor_name` as the
  determinants, so those are used as primary keys here. In a real
  production system a surrogate `advisor_id`/`instructor_id` would be
  safer, since two different people could share a name — this is
  noted as a known limitation of using the FDs exactly as given.
- **`DEFAULT` value:** `enrollment_year` defaults to `2026` (the
  current year), so an `INSERT` that omits it doesn't fail or leave
  a `NULL` in a column that should almost always have a value.

## Task 1.5 — Transaction analysis

**b. Non-repeatable read.** The first transaction reads
`marks_obtained`, a second transaction updates and commits that same
value, and when the first transaction re-reads it, it sees a different
result within the same transaction. This is a **non-repeatable read**
(also called a fuzzy read). It is prevented, at minimum, by the
**REPEATABLE READ** isolation level, which guarantees that a value
read once will read the same on every subsequent read within that
transaction.

**c. Write skew / phantom-driven overbooking.** Two transactions both
read the same enrollment count, both independently conclude there is
room, and both insert — together exceeding course capacity even though
neither transaction's own read was wrong at the time it was taken.
This is commonly named a **phantom read** anomaly (the underlying
result set that both transactions' capacity check depended on changed
due to concurrent inserts), and in its "both act, together violate a
constraint" form is also known as **write skew**. Preventing it
requires, at minimum, the **SERIALIZABLE** isolation level — REPEATABLE
READ under MVCC still permits this pattern, since each transaction's
snapshot is individually consistent even though their combined actions
are not.

**d. MVCC snapshot behaviour.** If the reporting transaction re-reads
the row after the concurrent write commits, it still sees the **old**
value of `marks_obtained` (the one that existed at the moment its own
snapshot was taken), not the newly committed value. This is because
MVCC gives a transaction a consistent snapshot of the database as of a
fixed point in time and keeps serving that snapshot for the rest of the
transaction, rather than exposing every commit that happens to occur
concurrently. The isolation level that guarantees a transaction sees
one consistent snapshot for its entire lifetime is **REPEATABLE READ**
(in snapshot-isolation implementations such as PostgreSQL, the snapshot
is fixed at transaction start and held throughout). The trade-off: the
transaction may work with **stale data** for its whole duration — it
won't see updates other transactions have committed in the meantime —
and it also increases the database's storage/version-management
overhead, since old row versions must be kept alive as long as any
transaction's snapshot might still need them.
