"""
observer_demo.py
Task 2.3d — Observer design pattern: MarksUpdateNotifier

README (role of the pattern):
The Observer pattern keeps the Admin Panel loosely coupled from the
notification services it depends on. Instead of the Admin Panel directly
calling `email_service.send(...)` and `audit_log_service.write(...)`
whenever a student's marks change (which would hard-code the exact set of
downstream services into the Admin Panel's code), the Admin Panel only
knows about one thing: a MarksUpdateNotifier subject that it can tell
"marks changed for this student." The subject then forwards that event to
whichever observers happen to be registered at the time.

This means:
  - The Admin Panel never imports or references EmailNotifier or
    AuditLogNotifier directly — it only depends on the subject's
    `notify_marks_updated` interface.
  - New notification services (e.g. an SMS notifier) can be added later
    by registering another observer — with zero changes to the Admin
    Panel's own code.
  - Individual observers can be registered or deregistered at runtime
    (e.g. disabling audit logging in a test environment) without
    touching the subject or the Admin Panel.
"""

from abc import ABC, abstractmethod
from typing import List


class Observer(ABC):
    """Common interface every observer of marks-update events must implement."""

    @abstractmethod
    def update(self, student_id: int, new_marks: float) -> None:
        raise NotImplementedError


class MarksUpdateNotifier:
    """
    Subject: the Admin Panel calls `notify_marks_updated` on this object
    whenever a student's marks change. It has no knowledge of what the
    registered observers actually do with that event.
    """

    def __init__(self) -> None:
        self._observers: List[Observer] = []

    def register(self, observer: Observer) -> None:
        """Add an observer that should be notified of future marks updates."""
        if observer not in self._observers:
            self._observers.append(observer)

    def deregister(self, observer: Observer) -> None:
        """Remove an observer so it no longer receives marks-update events."""
        if observer in self._observers:
            self._observers.remove(observer)

    def notify_marks_updated(self, student_id: int, new_marks: float) -> None:
        """Called by the Admin Panel whenever a student's marks are updated."""
        for observer in self._observers:
            observer.update(student_id, new_marks)


class EmailNotifier(Observer):
    """Sends an email to the student informing them their marks changed."""

    def update(self, student_id: int, new_marks: float) -> None:
        print(f"[EmailNotifier] Emailing student {student_id}: your new marks are {new_marks}.")


class AuditLogNotifier(Observer):
    """Writes an audit trail entry every time marks are updated."""

    def update(self, student_id: int, new_marks: float) -> None:
        print(f"[AuditLogNotifier] AUDIT: student {student_id} marks changed to {new_marks}.")


def _demo() -> None:
    notifier = MarksUpdateNotifier()

    email_notifier = EmailNotifier()
    audit_notifier = AuditLogNotifier()

    notifier.register(email_notifier)
    notifier.register(audit_notifier)

    print("-- Admin updates marks (both observers registered) --")
    notifier.notify_marks_updated(student_id=1, new_marks=88.5)

    print("\n-- Audit logging disabled, only email remains --")
    notifier.deregister(audit_notifier)
    notifier.notify_marks_updated(student_id=1, new_marks=91.0)


if __name__ == "__main__":
    _demo()
