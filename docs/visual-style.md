# Visual identity and diagram conventions

Managed Installer Toolkit uses the same **GitHub-first documentation approach** as OSDStage, Passkey Desk, Intune Device Inventory Analyzer and WindowsDeviceLink: a purposeful SVG header, readable typography, compact navigation, consistent badges and explanatory diagrams. The product keeps its own colors and mark so it remains distinguishable.

## Color tokens

| Token | Hex | Usage |
| --- | --- | --- |
| Deep navy | `#0B2031` | Header and dark surfaces |
| Dark teal | `#123448` | Gradients and infrastructure |
| Turquoise | `#78E0DB` | Headline highlights and connections |
| Pale lime | `#B8EB7D` | Verification and status accents |
| Ink | `#14364A` | Text on light diagrams |
| Canvas | `#F9FDFE` | Light documentation diagrams |
| Cool border | `#C3DEE5` | Diagram edges and separators |

The theme belongs to the **documentation and identity** only. Badge colors, illustrations and backgrounds do not encode the actual compliance state of a device.

## Assets

| Asset | Target use |
| --- | --- |
| [Project banner](images/managed-installer-banner.svg) | `README.md` header, 1280 × 360 |
| [Brand mark](images/managed-installer-mark.svg) | Future favicon, avatar or merchandise, 256 × 256 |
| [Documentation banner](images/managed-installer-docs-banner.svg) | [Documentation index](README.md), 1280 × 300 |
| [Architecture diagram](images/managed-installer-architecture.svg) | Configuration, remediation and App Control separation |
| [Rule lifecycle diagram](images/managed-installer-rule-lifecycle.svg) | Enabled / Disabled / Not configured semantics |

All illustrations are **self-contained SVG source**. They use system fonts, accessible `<title>` and `<desc>` elements, no embedded scripts and no remote images or stylesheets.

## Guidelines for additions

1. Prefer a short, factual caption and a legible SVG over decorative stock imagery. Every visual must improve understanding of a real feature or behavior.
2. Make configuration and enforcement visibly separate. Do not imply that the toolkit creates or deploys App Control policies.
3. Use navy for structure, turquoise for the control flow and pale lime sparingly for a positive or verified stage. Do not use a checkmark to imply compliance without actual validation.
4. Avoid hard-coded vendor product presets, simulated configuration results or mock device statuses that could be mistaken for live evidence.
5. Keep diagrams readable in GitHub light and dark themes; use self-contained filled backgrounds where necessary.
6. Validate changed art through `scripts/Test-BrandAssets.ps1`, `scripts/Test-Documentation.ps1` and GitHub Actions before merging.

A GitHub repository social-preview image must be uploaded separately through repository settings if desired; committing a banner does not automatically change the social preview.
