# Changelog

Toutes les évolutions notables d'ark. Format : [Keep a Changelog](https://keepachangelog.com/fr/1.1.0/),
versions : [SemVer](https://semver.org/lang/fr/).

## [Unreleased]

## [0.3.0] - 2026-12-13

### Ajouté

- Module term : `clear` et Ctrl-L vident aussi l'historique de défilement
  (iTerm2 y rangeait l'ancien écran).

## [0.2.0] - 2026-12-13

### Ajouté

- Affichage au lancement du terminal : état complet au premier terminal de la
  journée, puis une ligne de synthèse (`▲ ark · ☕ 1 h 20`). Réglage
  `ARK_BANNER=full|short|off` dans `ark config`.
- Hook `ark_hook_brief_<id>` pour la synthèse d'un module.

## [0.1.0] - 2026-12-11

### Ajouté

- Commande `ark` : aide, menu, complétion, `status`, `doctor`, `config`,
  `module list|enable|disable`, `update`.
- Module awake : durée (2 h par défaut), `until`, `pid`, `forever`,
  `-- <commande>`, `status`, `off` ; `--screen`, `--no-battery-guard` ;
  arrêt sous 20 % de batterie ; notifications.
- Tests sans effet sur le système, CI GitHub Actions.
