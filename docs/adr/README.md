# Architecture decision records

Short records of decisions that shape Fristad, so they are not re-litigated
or quietly contradicted. One decision per file; supersede rather than edit
history when a decision changes.

| ADR | Decision |
|---|---|
| [0001](0001-dual-track-mutable-and-bootc.md) | Dual track: mutable Arch v1 + bootc images from the same sources |
| [0002](0002-composefs-from-start.md) | composefs from the start, bootcrew method |
| [0003](0003-gaming-matrix-cachyos.md) | Gaming variants: 2x2 matrix, CachyOS kernel |
| [0004](0004-cosign-keyless-bluefin-actions.md) | Cosign keyless signing, Bluefin actions pinned by SHA |
| [0005](0005-green-soak-manual-promotion.md) | Stable promotion: green criteria + 7-day soak + manual override |
| [0006](0006-no-settings-app-ujust-menu.md) | No settings app: `ujust` + menu |
| [0007](0007-freshness-never-fall-behind.md) | Freshness: never fall behind upstream |
| [0008](0008-bootc-only-packages-layer.md) | Bootc-only; Arch packages move into Fristad as one packages layer (supersedes 0001) |

User-facing overview of the bootc track: [../bootc.md](../bootc.md).
Privacy statement: [../privacy.md](../privacy.md).
- [0009-live-iso-offline-installer.md](0009-live-iso-offline-installer.md) — live ISO, offline embedded image, whole disk, LUKS default
