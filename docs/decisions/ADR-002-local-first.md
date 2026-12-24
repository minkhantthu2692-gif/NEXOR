# ADR-002: Local-only initial data architecture

- Status: Accepted
- Decision: Keep user data local to the device in the initial release. Define abstractions that do not prevent future cloud support, but do not implement remote storage or synchronization now.
- Rationale: Privacy, offline capability, and user ownership.
- Consequence: Local database, file storage, backup/restore, and migrations are first-class architecture concerns.
