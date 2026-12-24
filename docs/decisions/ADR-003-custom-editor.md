# ADR-003: Custom structured editor

- Status: Accepted
- Decision: Build a custom structured rich-text editor with full control over the canonical document model, commands, rendering, selection, and contextual UI.
- Rationale: The product needs structured editing of text, tables, figures, images, equations, and reconstructed document layouts.
- Consequence: Editor development is a major engineering workstream. Package reuse may be considered for low-level utilities, but must not surrender control of the product's editor architecture.
