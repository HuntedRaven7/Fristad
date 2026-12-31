# ADR-0009: Live ISO offline installer, whole disk, LUKS by default

Status: accepted (Edward, 2026-12-31). Supersedes the curl setup TUI decision and the bootc-switch-only interim in ADR-0008's TUI paragraph.

Fristad is bootc-only, so installation is writing an image to a disk, not running a package setup. The installer is a proper Go Bubble Tea program on a live ISO/USB, with the bootc image embedded in the ISO so installation is fully offline. The TUI picks variant/channel from what the ISO embeds, a whole disk (manual partitioning is out of v1), LUKS on by default with optional TPM2 auto-unlock and recovery key, and collects user, locale, timezone and keyboard itself instead of deferring identity to first boot.

Consequences: ISO size grows with every embedded variant, so release ISOs choose their variant set deliberately; the curl bootstrap is retired; existing bootc systems rebase rather than reinstall; and the installer must be proven in VM e2e (boot ISO, install, reboot to login, upgrade, rollback) before it is the advertised path.
