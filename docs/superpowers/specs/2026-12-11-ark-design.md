# ark — conception

Date : 2026-12-11 · Statut : validé par Arthur

## Intention

Une boîte à outils zsh personnelle pour le Mac perso (dev web, hors Enedis),
au même niveau de finition que `lab-toolkit` : messages soignés, aide et
autocomplétion générées, menu, `doctor`, réglages par questions, tests.

ark est une **réécriture** : on s'inspire des idées de `lab` (modules
déclaratifs, aide et complétion générées), mais aucun fichier n'est copié,
et le code doit être plus simple et plus propre que l'original. `lab`
reste l'outil du Lab ; ark n'en dépend pas.

Premier besoin, le plus important : **awake**, qui remplace
`~/bin/keep-awake.sh`. Ce script garde le Mac éveillé tant que le terminal
reste ouvert, mais il n'a ni durée, ni arrêt sur batterie faible, ni mode
« le temps d'une commande », ni état consultable. Usage typique : les longs
builds.

## Objectifs

- Une commande `ark` : `ark` (menu), `ark help`, complétion Tab,
  `ark status`, `ark doctor`, `ark config`, `ark module list|enable|disable`,
  `ark update`, `ark -v`.
- Module **awake** :
  - `awake` seul : **2 h, écran qui peut s'éteindre, arrêt sous 20 % de
    batterie** (les trois défauts choisis par Arthur, réglables)
  - `awake <durée>` (`2h`, `45m`, `1h30`, `90s`), `awake until 18:30`,
    `awake pid <pid>`, `awake forever`, `awake -- <commande>`,
    `awake status`, `awake off`
  - `--screen` garde l'écran allumé, `--no-battery-guard` retire l'arrêt
    batterie
  - tourne en arrière-plan : on peut fermer le terminal (sauf mode commande)
  - notification macOS à la fin, en cas d'échec de la commande, en cas
    d'arrêt sur batterie
  - `awake` est un raccourci de `ark awake`
- Chargé comme plugin oh-my-zsh.
- Tests automatiques sans toucher au système (faux `caffeinate`, `pmset`,
  `osascript`).

## Non-objectifs (v1)

- Rien d'Enedis : pas de placide, gitlab, NNI, proxy, trousseau.
- Pas d'installeur, Brewfile, mise, mode développeur, `off/on` global,
  LaunchAgents.
- Modules docker, php, node, postgres, db, projets : pas en v1.

## Prêt à être partagé un jour

Le dépôt reste privé pour l'instant, mais il doit pouvoir passer en public
sans retouche :

- licence MIT, `README.md` (installation avec oh-my-zsh, antidote, zinit ou
  un simple `source`), `CHANGELOG.md`, commits au format conventionnel ;
- aucun chemin, nom ou réglage personnel dans le code : le dossier d'ark se
  déduit de l'emplacement du plugin, et tout ce qui est personnel vit dans
  `~/.config/ark/` ;
- CI GitHub Actions : tests sous Ubuntu avec zsh (les faux outils rendent les
  tests indépendants de macOS, et les minutes Linux sont gratuites pour un
  dépôt privé) ;
- code et commentaires en anglais, messages à l'écran en français (choix de
  Claude : c'est ta langue ; une traduction pourra venir plus tard).

## Anti-objectifs

- Ralentir l'ouverture du terminal (aucun appel réseau ni commande lente au
  chargement).
- Casser ou masquer les plugins oh-my-zsh déjà chargés (`docker`,
  `docker-compose`, `macos`, `zsh-autocomplete`…).
- Laisser un `caffeinate` orphelin qui garde le Mac éveillé sans état visible.
- Recopier le code de `lab-toolkit`.

## Contraintes

- zsh pur, macOS, aucun droit admin ; `caffeinate`, `pmset` et `osascript`
  sont fournis par macOS.
- oh-my-zsh : `plugins=(… ark)`, `$ZSH_CUSTOM/plugins/ark` est un lien vers
  `~/Local/ark`, et le fichier d'entrée est `ark.plugin.zsh`.
- `~/.zshrc` relance `compinit` après oh-my-zsh (bloc Docker Desktop) : un
  `compdef` fait au chargement serait effacé.
- Dépôt GitHub privé `Arthuros120/ark`.

## Approches envisagées

- **A. Un petit cadre dans l'esprit de lab, plus des modules** : retenue.
  Même finition ; ajouter un module se fait en quelques déclarations.
- B. Un plugin `awake` autonome, sans cadre : rapide, mais on perd
  doctor, config, le menu et l'aide générée, qui font justement le niveau
  de finition voulu.
- C. B d'abord, puis A : il faudrait tout réécrire à l'arrivée de docker.

## Décisions d'Arthur

- Nom : **ark**. Approche A.
- Réécriture plus propre, pas de copie de lab.
- awake par défaut : 2 h, écran qui peut s'éteindre, arrêt sous 20 %.
- Dépôt `~/Local/ark`, GitHub privé, plugin oh-my-zsh via lien.
- awake d'abord ; docker dans un second lot, conçu à part.

## Conception

### Arborescence

```text
ark.plugin.zsh        point d'entrée oh-my-zsh
_ark                  complétion (#compdef ark awake), trouvée via fpath
lib/ui.zsh            couleurs (coupées si pas de TTY ou NO_COLOR), messages, menu, questions, notification
lib/core.zsh          registre des commandes, dispatch ark, aide, menu, état
lib/config.zsh        réglages déclarés, ark config
modules/ark.zsh       status, doctor, config, module, update
modules/awake.zsh     commandes awake (interface)
libexec/ark-awake     veilleur autonome (script zsh exécutable)
tests/                runner, assertions, mocks/bin
README.md · VERSION
```

### Le cadre (lib/core.zsh)

Une seule déclaration par commande :

```zsh
ark_group   awake "Garder le Mac éveillé" "☕"
ark_command awake "until" "<HH:MM> [--screen]" "Jusqu'à une heure donnée"
ark_awake_until() { … }      # fonction = ark_<groupe>_<sous-commande>
```

- `ark awake until 18:30` appelle `ark_awake_until 18:30` ; une commande
  sans sous-commande (`ark awake 2h`) appelle `ark_awake`.
- Aide, menu et complétion se construisent depuis ce registre.
- Hooks optionnels d'un module : `ark_status_<id>`, `ark_doctor_<id>`,
  `ark_config_<id>`.
- Les fonctions internes sont préfixées `.ark.` ou `_ark_`, pour ne pas
  encombrer la complétion des commandes.

### Emplacements

- Réglages : `~/.config/ark/config.zsh`, écrit uniquement par `ark config`,
  après un récapitulatif et une confirmation.
- État : `~/.local/state/ark/` (`awake`, `modules-disabled`, `awake.log`).
- `ARK_CONFIG_DIR` et `ARK_STATE_DIR` sont surchargeables (utile pour les
  tests).

### Chargement (`ark.plugin.zsh`)

1. `ARK_DISABLE=1` : rien n'est chargé.
2. Config, puis `lib/`, puis les modules actifs.
3. Rien de lent : pas de bannière, pas de sous-processus. `ark status`
   affiche l'état à la demande.

### Commandes du module ark

| Commande | Effet |
| --- | --- |
| `ark` | menu interactif (groupes, puis commandes, puis arguments) |
| `ark help [groupe]` | aide générée |
| `ark status` | une ligne par module |
| `ark doctor` | vérifications, puis un résumé ok/avert./erreur |
| `ark config` | assistant : questions, récapitulatif, confirmation |
| `ark module list\|enable\|disable <id>` | activer ou désactiver un module |
| `ark update` | `git pull --ff-only` dans le dossier d'ark, puis rappel `exec zsh` ; refuse proprement sans dépôt distant ou avec des modifications non commitées |
| `ark -v` | version |

### awake

**Réglages** (via `ark config`) : `ARK_AWAKE_DEFAULT=2h`,
`ARK_AWAKE_MIN_BATTERY=20` (0 = jamais), `ARK_AWAKE_SCREEN=0`.

**Veilleur** : `libexec/ark-awake` est un script autonome. Il ne recharge
pas tout ark, il reçoit ses paramètres en arguments. Il :

- lance `caffeinate` (`-ims`, ou `-dims` avec écran ; `-t` pour une durée ;
  `-w` pour un pid) ;
- toutes les 30 s, si l'arrêt batterie est actif, lit `pmset -g batt` et
  coupe sous le seuil quand le Mac est sur batterie ;
- à la fin, supprime son fichier d'état (seulement s'il en est encore le
  propriétaire) et envoie une notification qui donne la raison : terminé,
  batterie, process suivi terminé ;
- s'arrête proprement sur SIGTERM (`awake off`) en tuant son `caffeinate`.

**État** : un fichier clé=valeur (`pid`, `start`, `end`, `label`, `screen`,
`guard`). Un état dont le veilleur est mort est nettoyé à la lecture.
Relancer `awake` alors qu'il tourne remplace la session en cours.

**Mode commande** : `awake -- npm run build` lance
`caffeinate -w $$ …` au premier plan du shell, exécute la commande, puis
affiche et notifie la durée et le code de retour. Fermer le terminal
arrête donc aussi `caffeinate`.

**Sur batterie au démarrage** : un avertissement indique le pourcentage et
le seuil d'arrêt.

**doctor** : `caffeinate` et `pmset` présents, pas d'état orphelin, seuil
valide, durée par défaut lisible.

## Laissé au constructeur

- Le découpage interne, les noms des fonctions privées et le format exact
  de l'aide, tant que l'aide, le menu, la complétion, doctor et config
  offrent le niveau de finition de lab.
- La forme du runner de tests et des faux outils.
- Le texte du README (installation : lien `$ZSH_CUSTOM/plugins/ark` et
  `plugins+=(ark)`).

## Après la v1 (hors périmètre)

- Lot 2 : module docker (Podman, Colima ou Docker Desktop), à concevoir en
  tenant compte des plugins oh-my-zsh `docker` et `docker-compose` déjà
  chargés.
- Retirer `~/bin/keep-awake.sh` une fois awake adopté (à la main, par
  Arthur).
