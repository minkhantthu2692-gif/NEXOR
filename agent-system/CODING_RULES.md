# Coding Rules

- Keep domain code independent of Flutter and Android.
- Prefer immutable value objects and explicit serialization/schema versions.
- Use typed errors; do not swallow failures.
- Avoid global mutable state.
- Keep UI components reusable and Material-based.
- Avoid oversized widgets; split by responsibility.
- Preserve original files and use safe working copies.
- Make long operations cancellable and checkpointable.
- Avoid loading entire large documents/images into memory without a reason.
- Do not introduce web views for native document UI.
- Do not hardcode AI model names as a permanent catalog.
- Keep all user data local in the initial implementation.
