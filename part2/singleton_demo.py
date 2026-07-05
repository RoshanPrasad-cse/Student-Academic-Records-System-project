"""
singleton_demo.py
Task 2.3c — Singleton design pattern: DatabaseConnection

Why naive lazy initialisation without locking can produce two instances
under concurrent access:
    Two threads can both execute `if cls._instance is None:` and both see
    None (neither has created the instance yet), because a thread can be
    paused by the OS scheduler right after that check but before it
    assigns `cls._instance`. Both threads then proceed to construct their
    own separate instance, violating the "exactly one instance" guarantee.
    This is a classic race condition on the unguarded check-then-act
    sequence.

The double-checked locking pattern below fixes this: the lock is only
acquired the first time (avoiding the cost of locking on every call), and
the instance is checked again *inside* the lock, so only the very first
thread to acquire the lock actually constructs the instance — every other
thread that was waiting on the lock will see `_instance` already set once
it gets its turn and will skip construction.
"""

import threading


class DatabaseConnection:
    """
    Thread-safe Singleton providing exactly one shared database connection
    object for the lifetime of the application.
    """

    _instance = None
    _lock = threading.Lock()  # guards creation of the single instance

    def __new__(cls):
        # First check (no lock): fast path for the common case where the
        # instance already exists — avoids taking the lock on every call.
        if cls._instance is None:
            # Only threads that got past the check above (i.e. instance
            # looked uncreated) compete for the lock.
            with cls._lock:
                # Second check (inside the lock): re-verify, because
                # another thread might have created the instance while
                # this thread was waiting to acquire the lock.
                if cls._instance is None:
                    cls._instance = super().__new__(cls)
                    cls._instance._connection = cls._instance._create_connection()
        return cls._instance

    def _create_connection(self):
        """Simulates opening an expensive shared resource (a DB connection)."""
        return object()  # placeholder for a real connection/pool handle

    def get_connection(self):
        """Returns the single shared connection object."""
        return self._connection


def _demo() -> None:
    """Spins up multiple threads and shows they all receive the same instance."""
    results = []

    def worker():
        db = DatabaseConnection()
        results.append(db)

    threads = [threading.Thread(target=worker) for _ in range(20)]
    for t in threads:
        t.start()
    for t in threads:
        t.join()

    first = results[0]
    all_same = all(instance is first for instance in results)
    print(f"Created {len(results)} references across 20 threads.")
    print(f"All references point to the same instance: {all_same}")
    print(f"Shared connection object: {first.get_connection()}")


if __name__ == "__main__":
    _demo()
