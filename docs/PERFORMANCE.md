# Performance and Reliability

- Never perform heavy parsing, OCR, image processing, or large serialization on the UI isolate.
- Use isolates or native workers where appropriate; avoid unbounded isolate creation.
- Process large files/pages in bounded chunks.
- Render pages on demand and release off-screen resources.
- Bound image decode dimensions and cache size.
- Use explicit cache eviction and user-visible cache management.
- Persist long-running task state and checkpoints.
- Support cancellation and safe retry where possible.
- Use incremental saves and crash recovery for editor documents.
- Test on low-RAM devices and under memory pressure.
- Android may terminate background work; use WorkManager/foreground execution appropriately and never promise indefinite execution.
