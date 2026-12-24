# ADR-001: Flutter and Material Design

- Status: Accepted
- Decision: Use Flutter/Dart for Android UI and application development, with Kotlin integration where Android platform APIs require it. Use Google Material 3 / Material Expressive exclusively.
- Rationale: One coherent native-feeling design system with broad Flutter ecosystem support and Android integration.
- Consequence: Build a centralized design system and custom reusable components where Flutter's stock Material widgets do not expose the desired Expressive behavior.
