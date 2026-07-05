"""
lld_classes.py
Task 2.3a-b — Low-Level Design: Student, Enrollment, and EnrollmentRepository

SOLID principles applied (explicitly called out inline):

- SRP (Single Responsibility Principle): Student only holds student data and
  student-related behaviour; it does NOT send emails or talk to the database.
  Enrollment only holds enrollment data and enrollment-related behaviour.
- OCP (Open/Closed Principle): Enrollment is open for extension — a subtype
  such as WaitlistedEnrollment can be added without modifying this class.
- LSP (Liskov Substitution Principle): any subtype of Enrollment (e.g. a
  future WaitlistedEnrollment) must be usable anywhere an Enrollment is
  expected, without breaking callers.
- ISP (Interface Segregation Principle): EnrollmentRepository exposes only
  the methods enrollment-related code actually needs (no unrelated
  student-management or course-management methods bolted on).
- DIP (Dependency Inversion Principle): Enrollment-related business logic
  depends on the EnrollmentRepository *interface*, not on a concrete
  database implementation — see system_design.md Task 2.3b for the
  explanation of how this satisfies DIP.
"""

from abc import ABC, abstractmethod
from datetime import date
from typing import List, Optional


class Student:
    """
    Represents a student record.

    SRP: This class's single responsibility is representing a student and
    student-level behaviour (e.g. computing a display name). It deliberately
    has NO methods for sending email notifications — that responsibility
    belongs to a separate notification service (see observer_demo.py).
    """

    def __init__(
        self,
        student_id: int,
        student_name: str,
        department: str,
        advisor_name: Optional[str] = None,
    ) -> None:
        self.student_id: int = student_id
        self.student_name: str = student_name
        self.department: str = department
        self.advisor_name: Optional[str] = advisor_name

    def display_name(self) -> str:
        """Return a human-friendly identifier for UI display."""
        return f"{self.student_name} (ID: {self.student_id})"

    def change_advisor(self, new_advisor_name: str) -> None:
        """Reassign this student's advisor."""
        self.advisor_name = new_advisor_name

    def __repr__(self) -> str:
        return f"Student({self.student_id}, {self.student_name!r}, {self.department!r})"


class Enrollment:
    """
    Represents a single student's enrollment in a single course.

    OCP: This class is open for extension. A subtype such as
    WaitlistedEnrollment (which might override `is_active` or add a
    `queue_position` attribute) can be introduced later WITHOUT modifying
    this base class's existing code — new behaviour is added by
    subclassing, not by editing Enrollment itself.

    LSP: Any subclass of Enrollment must remain substitutable wherever an
    Enrollment is expected — for example, code that calls
    `enrollment.is_active()` must keep working correctly even if it is
    handed a WaitlistedEnrollment instead of a plain Enrollment.
    """

    def __init__(
        self,
        student_id: int,
        course_code: str,
        enrollment_year: int,
        marks_obtained: Optional[float] = None,
    ) -> None:
        self.student_id: int = student_id
        self.course_code: str = course_code
        self.enrollment_year: int = enrollment_year
        self.marks_obtained: Optional[float] = marks_obtained

    def is_active(self) -> bool:
        """Whether this enrollment currently counts as active. Subtypes may override."""
        return True

    def update_marks(self, new_marks: float) -> None:
        """Update the marks for this enrollment."""
        if not (0 <= new_marks <= 100):
            raise ValueError("marks_obtained must be between 0 and 100")
        self.marks_obtained = new_marks

    def __repr__(self) -> str:
        return (
            f"Enrollment(student_id={self.student_id}, course_code={self.course_code!r}, "
            f"year={self.enrollment_year}, marks={self.marks_obtained})"
        )


class EnrollmentRepository(ABC):
    """
    Task 2.3b — Interface that Enrollment-related business logic depends on
    for database operations.

    DIP (Dependency Inversion Principle): High-level business logic (e.g. an
    EnrollmentService that decides whether a student may enroll) depends
    only on this abstract interface, never on a concrete class like
    PostgresEnrollmentRepository or MySQLEnrollmentRepository directly.
    The concrete database-specific implementation depends on (implements)
    this interface instead. This means:
      - the business logic can be tested with an in-memory fake
        implementation, with no real database involved;
      - swapping the underlying database engine only requires writing a
        new class that implements this interface — no business logic
        changes at all.
    This inverts the usual dependency direction: instead of high-level
    code depending on low-level (database) details, both depend on this
    shared abstraction.
    """

    @abstractmethod
    def get_by_student(self, student_id: int) -> List[Enrollment]:
        """Return all enrollments belonging to a given student."""
        raise NotImplementedError

    @abstractmethod
    def get(self, student_id: int, course_code: str) -> Optional[Enrollment]:
        """Return a single enrollment, or None if it doesn't exist."""
        raise NotImplementedError

    @abstractmethod
    def save(self, enrollment: Enrollment) -> None:
        """Insert a new enrollment or update an existing one."""
        raise NotImplementedError

    @abstractmethod
    def delete(self, student_id: int, course_code: str) -> None:
        """Remove an enrollment record."""
        raise NotImplementedError
