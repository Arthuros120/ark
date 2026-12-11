# Changelog

Toutes les évolutions notables d'ark. Format : [Keep a Changelog](https://keepachangelog.com/fr/1.1.0/),
versions : [SemVer](https://semver.org/lang/fr/).

## [Unreleased]

## [0.1.0] - 2026-12-11

### Ajouté

- Commande `ark` : aide, menu, complétion, `status`, `doctor`, `config`,
  `module list|enable|disable`, `update`.
- Module awake : durée (2 h par défaut), `until`, `pid`, `forever`,
  `-- <commande>`, `status`, `off` ; `--screen`, `--no-battery-guard` ;
  arrêt sous 20 % de batterie ; notifications.
- Tests sans effet sur le système, CI GitHub Actions.
