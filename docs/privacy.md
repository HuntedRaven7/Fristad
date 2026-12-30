# Privacy

Plain statement, no fine print:

- **Fristad collects no telemetry.** No usage analytics, no crash-report
  uploads, no tracking identifiers, no phone-home of any kind in the
  system, the shell, the installer, or `ujust` recipes.
- **Nothing is sent anywhere by default.** Network traffic is only what
  you or a program you run initiates: package/image updates from the
  repositories and registries you configured (Arch mirrors, Gems, GHCR),
  and whatever the applications you install do under their own policies.
- **Update checks are plain fetches.** Checking whether a newer Fristad
  package or bootc image exists downloads repository/image metadata; it
  does not upload an inventory of your system. The menu badge check
  (`ujust check-image-badge`) compares image digests and sends nothing
  about you.
- **Diagnostics are yours to send.** A bug-report bundle, if you create
  one, is a local file. It leaves your machine only if you attach it to
  an issue yourself; review it first, it can contain logs and hardware
  details.
- **This website/repo hosting is GitHub's**, under GitHub's privacy
  policy, for the parts GitHub serves (releases, images on GHCR, issues).

If a future feature would change any of this, it needs an ADR in
[adr/](adr/README.md) and an update to this page before it ships — not
after.
