# awake

Garde le Mac éveillé, avec `caffeinate` (fourni par macOS). `awake` est un
raccourci de `ark awake`.

## Les formes

| Commande | Effet |
| --- | --- |
| `awake` | pendant la durée par défaut (2 h) |
| `awake 45m`, `awake 1h30`, `awake 90s`, `awake 20` | pendant une durée (un nombre seul = des minutes) |
| `awake until 18:30` (ou `18h30`) | jusqu'à une heure, demain si elle est passée |
| `awake pid 4242` | tant que le processus 4242 tourne |
| `awake forever` | sans limite, jusqu'à `awake off` |
| `awake -- npm run build` | le temps d'une commande |
| `awake status` | actif ou non, depuis quand, temps restant |
| `awake off` | arrête |

Options, à ajouter à toutes les formes : `--screen` garde aussi l'écran
allumé, `--no-battery-guard` retire l'arrêt sur batterie faible.

## Comment ça marche

- Toutes les formes sauf `--` tournent **en arrière-plan** : tu peux fermer
  le terminal. Relancer `awake` remplace la session en cours.
- Par défaut seul le **système** reste éveillé : l'écran peut s'éteindre,
  les builds et téléchargements continuent.
- **Sur batterie**, awake s'arrête tout seul sous 20 % et te prévient.
- Une **notification** dit pourquoi awake s'est arrêté : durée écoulée,
  processus terminé, batterie faible. `awake off` s'arrête en silence.
- `awake -- <commande>` affiche la durée et notifie la réussite ou l'échec ;
  il rend le code de retour de la commande. Si tu fermes le terminal ou fais
  Ctrl-C, le Mac peut de nouveau dormir.

## Réglages (`ark config`)

| Réglage | Défaut | Rôle |
| --- | --- | --- |
| `ARK_AWAKE_DEFAULT` | `2h` | durée de `awake` sans argument |
| `ARK_AWAKE_MIN_BATTERY` | `20` | arrêt sous ce % sur batterie (`0` = jamais) |
| `ARK_AWAKE_SCREEN` | `0` | `1` = garder aussi l'écran allumé |

## Dépannage

- `ark doctor` vérifie `caffeinate`, `pmset`, le veilleur et les réglages.
- `pmset -g assertions | grep caffeinate` montre ce qui empêche la veille.
- Le journal du veilleur : `~/.local/state/ark/awake.log`.
