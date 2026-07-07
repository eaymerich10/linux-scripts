# Contributing

Thank you for considering a contribution to this repository.

This project collects practical scripts for Linux users, developers, sysadmins, and people learning automation. Contributions should be safe, readable, documented, and useful in real workflows.

## How To Contribute Scripts

- Place scripts in the most relevant category under `scripts/`.
- Add or update a README in the script category.
- Add documentation under `docs/` for scripts that need more explanation.
- Include usage examples when they help users understand expected behavior.
- Keep dependencies minimal and document any required tools.

## Script Requirements

- Scripts must be documented.
- Scripts should include a `--help` option when possible.
- Scripts should include a `--version` option when useful.
- Scripts must avoid destructive behavior by default.
- Dangerous actions must require explicit user confirmation.
- Shell scripts should use portable and readable Bash where possible.
- Prefer clear checks, clear output, and predictable exit codes.

## Safety Guidelines

- Do not delete, overwrite, format, or modify system files without confirmation.
- Prefer read-only checks by default.
- Clearly label actions that require elevated privileges.
- Explain commands that may affect packages, disks, services, or user data.
- Add a dry-run mode when practical for scripts that change state.

## Pull Request Checklist

- The script has a clear purpose.
- The script is documented.
- The script is safe by default.
- Dangerous actions require confirmation.
- The script has been tested in a reasonable environment.
- The README or docs are updated.
