# ark

[![tests](https://github.com/Arthuros120/ark/actions/workflows/test.yml/badge.svg)](https://github.com/Arthuros120/ark/actions/workflows/test.yml)

Une boîte à outils zsh pour macOS : une commande, `ark`, avec son aide, son
menu, sa complétion, ses vérifications et ses réglages. Premier module :
**awake**, pour garder le Mac éveillé pendant un long build sans y penser.

```text
$ awake
  ✔ ☕ Mac éveillé pendant 2 h 00 · l'écran peut s'éteindre
    → awake status · awake off

$ awake -- npm run build
  ℹ ☕ Mac éveillé pendant : npm run build
  ✔ Terminé en 4 min
```

- **zsh pur**, aucune dépendance, aucun droit admin.
- **Rapide** : rien ne tourne à l'ouverture du terminal.
- **Tout se vérifie** (`ark doctor`), **tout se règle** (`ark config`),
  **tout se désactive** (`ark module disable`).

## Installer

Clone le dépôt où tu veux, par exemple `~/ark` :

```zsh
git clone https://github.com/Arthuros120/ark.git ~/ark
```

| Gestionnaire | Fais |
| --- | --- |
| oh-my-zsh | `ln -s ~/ark ${ZSH_CUSTOM:-~/.oh-my-zsh/custom}/plugins/ark`, puis ajoute `ark` à `plugins=(…)` dans `~/.zshrc` |
| antidote | ajoute `~/ark` à `~/.zsh_plugins.txt` |
| zinit | `zinit light ~/ark` |
| à la main | `source ~/ark/ark.plugin.zsh` dans `~/.zshrc` |

Ouvre un nouveau terminal, puis `ark doctor`.

## Au lancement du terminal

Le premier terminal de la journée affiche l'état complet ; les suivants, une
ligne de synthèse. Rien n'est calculé pendant le chargement : l'affichage
arrive au premier prompt.

```text
  ▲ ark v0.2.0                            ▲ ark · ☕ 1 h 20
  ✔ awake      actif, encore 1 h 20
  ark help · ark doctor
```

`ark config` (ou `ARK_BANNER=full|short|off`) : complet puis synthèse,
toujours la synthèse, ou rien.

## Aide-mémoire

| Je veux… | Commande |
| --- | --- |
| Garder le Mac éveillé (2 h par défaut) | `awake` |
| …pendant 45 minutes | `awake 45m` |
| …jusqu'à 18 h 30 | `awake until 18:30` |
| …le temps d'une commande | `awake -- npm run build` |
| …tant qu'un processus tourne | `awake pid 4242` |
| …sans limite | `awake forever` |
| …avec l'écran allumé | `awake 1h --screen` |
| Savoir s'il est actif | `awake status` |
| L'arrêter | `awake off` |
| Toutes les commandes | `ark help` |
| Le menu | `ark` |
| Vérifier que tout va bien | `ark doctor` |
| Changer mes réglages | `ark config` |
| Désactiver un module | `ark module disable awake` |
| Mettre ark à jour | `ark update` |
| Effacer l'écran **et** l'historique | `clear` ou Ctrl-L (module term) |
| Un terminal sans ark | `ARK_DISABLE=1 zsh` |

Le détail d'awake : [docs/awake.md](docs/awake.md).

## Où sont mes données

| Quoi | Où |
| --- | --- |
| Réglages (écrits par `ark config`) | `~/.config/ark/config.zsh` |
| État et journaux | `~/.local/state/ark/` |

`XDG_CONFIG_HOME` et `XDG_STATE_HOME` sont respectés. `ARK_COLOR=never`
coupe les couleurs (`NO_COLOR` aussi), `ARK_COLOR=always` les force.

## Ajouter un module

Un module est un fichier `modules/<id>.zsh`, ajouté à `ARK_ALL_MODULES`
dans `lib/core.zsh`. Il déclare ses commandes ; l'aide, le menu et la
complétion suivent :

```zsh
ark_cfg     ARK_HELLO_NAME "toi" "À qui dire bonjour"
ark_group   hello "Bonjour" "👋"
ark_command hello "hello"     "[nom]" "Dit bonjour"        # → ark_hello
ark_command hello "hello fr"  ""      "En français"        # → ark_hello_fr

ark_hello()    { ui_ok "Hello ${1:-$ARK_HELLO_NAME}" }
ark_hello_fr() { ui_ok "Bonjour $ARK_HELLO_NAME" }

# Facultatif
ark_hook_status_hello() { ark_status_line ok "prêt" }
ark_hook_doctor_hello() { ark_check ok "Rien à vérifier" }
ark_hook_config_hello() { ark_ask_value ARK_HELLO_NAME "Ton prénom" }
ark_hook_brief_hello()  { REPLY="👋" }   # fragment de la synthèse (sans fork)
```

Affichage : `ui_ok`, `ui_warn`, `ui_err`, `ui_info`, `ui_off`, `ui_hint`,
`ui_kv`, `ui_title`, `ui_ask`, `ui_confirm`, `ui_menu`, `ui_notify`
(voir `lib/ui.zsh`).

## Tests

```zsh
zsh tests/run.zsh          # tout
zsh tests/run.zsh awake    # un fichier
```

Les tests tournent avec un `HOME` jetable et de faux `caffeinate`, `pmset`
et `osascript` (`tests/mocks/bin`) : rien ne touche au vrai système. Ils
passent aussi sous Linux (CI GitHub Actions).

## Licence

[MIT](LICENSE)
