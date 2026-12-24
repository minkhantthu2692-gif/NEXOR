# ADR-005: Application identity and naming

- Status: Accepted
- Date: 2026-12-24
- Related task: FOUNDATION-001

## Decision

- User-facing product and application name: **NEXOR**.
- Android launcher label: `NEXOR`.
- Flutter `MaterialApp` title: `NEXOR`.
- Flutter/Dart package name: `universal_document_studio` (unchanged).
- Android namespace and applicationId: `com.nexor.universal_document_studio`.
- Repository folder name and historical docs may still use "Universal Document Studio"; user-facing surfaces and product documentation use NEXOR.

## Rationale

The user requested the application be renamed to NEXOR. Retaining the lowercase Dart package name avoids breaking import paths and repository tooling during the foundation phase; only the display identity and Android application identity are set now. Using `com.nexor` as the Android organization keeps the applicationId aligned with the product name.

## Consequences

- All user-facing strings, Android labels, and product documentation use NEXOR.
- Dart imports continue to use `package:universal_document_studio/...`.
- Changing the Dart package name or applicationId later is a breaking/migration concern and should not be done casually.
- The launcher icon is still the Flutter default placeholder; custom branding is deferred to a later authorized task.
