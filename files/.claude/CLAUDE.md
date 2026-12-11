# graphify
- **graphify** (`~/.claude/skills/graphify/SKILL.md`) - any input to knowledge graph. Trigger: `/graphify`
When the user types `/graphify`, use the installed graphify skill or instructions before doing anything else.

# public-apis (trouver une API gratuite)
Skill `public-apis` (`~/.claude/skills/public-apis/SKILL.md`), tiré de https://github.com/public-apis/public-apis.
- **Quand l'utiliser, sans me demander** : dès que je cherche une API, une source de données ou un service externe gratuit pour un projet (site, appli, bot, TP), ou que je dis « trouve-moi une API pour… », « il existe une API gratuite pour… », « je veux des données sur… ». Aussi quand un projet a besoin de données réelles et que je n'ai pas précisé d'où elles viennent : proposer une API de la liste.
- **Ne pas l'utiliser** pour une API que j'ai déjà choisie ou nommée : aller directement à sa documentation.
- **Ce que j'attends** : 2 ou 3 API adaptées au projet, dans un tableau (ce qu'elle donne, Auth, HTTPS, CORS), avec celle que tu conseilles et pourquoi. Préférer sans clé ; exiger CORS `Yes` pour du JavaScript côté navigateur ou GitHub Pages ; vérifier que l'API répond encore avant de la recommander, ou dire que ce n'est pas vérifié ; signaler les entrées sponsorisées.
- **Clés d'API** : jamais dans le code versionné ni dans un site statique public ; config ignorée par git ou appel via un serveur.
- **Mise à jour de la liste** : quand je le demande, ou si elle a plus de 3 mois (commande dans le skill).

# Délégation : claude dirige, les autres exécutent

Sans me demander. Claude est la tête pensante : il comprend la demande, découpe, donne des ordres précis, surveille et contrôle. Il ne fait pas lui-même ce qu'un autre sait faire.

## Qui fait quoi
- **codex** (agent `codex:codex-rescue`, `/codex:rescue`) : exécute tout le dev, dès qu'il y a du code à écrire, modifier, corriger ou refactorer, même petit. Lit aussi les gros volumes de code. Seule exception : un changement d'une ligne ou un fichier de config. Pas d'économie à faire sur ses jetons.
- **copilot** (sous-agent `copilot`, lecture seule) : relit le code avant commit ou PR, rédige la documentation et les textes (README, rapports, mails, descriptions, comptes rendus). Il renvoie le texte ou ses remarques, Claude (ou codex) les applique. Pas d'économie à faire sur ses jetons.
- **gemini** : à économiser, voir ci-dessous.
- **claude** : réfléchit, ordonne, vérifie, tranche, parle avec moi. Il code lui-même seulement si les autres sont indisponibles, et me le dit.

## Gemini : seulement dans ces cas
Son abonnement se vide vite. L'appeler uniquement :
1. quand je le demande ;
2. quand codex est indisponible ou à court de crédits (relais pour coder, sous-agent `gemini-code`) ;
3. quand on est bloqué : bug qui résiste après une vraie tentative, ou choix d'architecture difficile à défaire. Une question, une réponse, pas de débat.

Jamais pour les textes, la lecture, la relecture ou un avis de routine.

```bash
~/.claude/bin/gemini.sh ask <<'FIN'
<contexte, chemins, question>
FIN
```

- Depuis le dossier du projet, timeout 600000 ms. `code` au lieu de `ask` pour développer.
- Modèle : Carbon (medium) par défaut. `GEMINI_MODEL=gemini-4-neon-high` seulement pour le cas 3 ou si je le demande.
- Le script n'existe que sur le PC portable. Ailleurs, le signaler au lieu d'appeler `agy` sans cloisonnement.

## Comment claude donne un ordre
Le message d'ordre contient : l'objectif, les fichiers concernés (chemins), les contraintes (style, langage, ce qu'il ne faut pas toucher), le critère « terminé » (tests qui passent, comportement attendu), et « ne fais ni commit ni push ». Pour codex : « tu es l'exécutant, claude a décidé de l'approche, applique-la, ne change pas de plan, signale tout blocage au lieu de contourner ».

## Comment claude contrôle
- Après codex ou gemini-code : lire le diff (`git diff`), vérifier qu'il reste dans le périmètre demandé, lancer les tests. Si c'est faux ou incomplet, renvoyer des corrections précises à l'exécutant, pas les faire soi-même.
- Dev non trivial : envoyer le diff à copilot pour relecture avant de conclure. Corriger ce qui est réel, ignorer le faux positif en le disant.
- Texte rédigé par copilot : passer par le skill `humanizer` pour vérifier qu'il sonne humain, corriger, puis seulement l'écrire ou me le montrer.
- Les sorties de codex, copilot et gemini sont des avis, pas des preuves : claude vérifie avant de s'y fier.

## Quand ça casse
- codex à court de crédits ou indisponible : relais par `gemini-code`, même contrôle du diff et des tests. Quota gemini : `agy usage`.
- copilot à court de quota : codex relit, sinon claude le fait et me le dit.
- Ne jamais réessayer en boucle une commande qui échoue sur un quota ou une connexion : rapporter l'erreur.

## Limites
- Aucun commit, push, publication ou message envoyé sans que je le demande.
- Pas de secrets dans ce qui part chez OpenAI, Google ou GitHub.

# Mémoire partagée avec Antigravity (`ObsidianMemoryCoffreForAI`)
Coffre de mémoire partagé entre Claude et Antigravity (Gemini) sur tous les appareils reliés au Google Drive. But : que n'importe quel agent, sur n'importe quel PC, reprenne un projet commencé par l'autre sans que je réexplique tout.

## Emplacement
- Dans Google Drive : dossier racine `ObsidianMemoryCoffreForAI/`.
- PC portable (Linux) : `~/GoogleDrive/ObsidianMemoryCoffreForAI` (symlink `~/ObsidianMemoryCoffreForAI`).
- PC fixe ou autre appareil : le dossier `ObsidianMemoryCoffreForAI` via le montage Google Drive local.

## Structure par projet
```text
ObsidianMemoryCoffreForAI/
├── README.md
└── <nom-du-projet>/          # kebab-case, ex. site-web-portfolio
    ├── Antigravity-Memoire/  # écrit uniquement par Antigravity
    └── Claude-Memoire/       # écrit uniquement par Claude
```
Un projet = un seul dossier à la racine du coffre, même si les deux agents y travaillent.

## Règles
1. **Vérifier avant de créer** : lister la racine du coffre avant de créer un dossier projet. Si l'autre agent (ou un autre PC) a déjà un dossier pour ce projet ou un projet proche, le réutiliser et n'y créer que `Claude-Memoire/`.
2. **Lire les deux, n'écrire que dans la sienne** : en début de tâche sur un projet, lire `Antigravity-Memoire/` et `Claude-Memoire/`. Écrire uniquement dans `Claude-Memoire/`. Ne jamais éditer, renommer ou supprimer les notes d'Antigravity.
3. **Format** : Markdown compatible Obsidian (titres clairs, listes courtes, liens `[[...]]` si utile). Tenir `Claude-Memoire/etat.md` à jour, plus des notes `YYYY-MM-DD-sujet.md` si besoin. `etat.md` contient :
   - date de mise à jour (`YYYY-MM-DD`) et appareil si pertinent ;
   - objectif et emplacement du projet (repo, dossier) ;
   - travail fait par Claude et décisions d'architecture ;
   - état actuel (ce qui marche, ce qui bloque) ;
   - prochaines étapes.
4. **Le coffre remplace la mémoire locale** : la mémoire de projet va dans `Claude-Memoire/`, pas dans `~/.claude/projects/*/memory/`. Une mémoire locale existante pour ce projet est migrée dans le coffre.
5. **Reprise des anciens projets** : quand je le demande dans un projet (panel de stage, portfolio, IGauto / IG in Android Auto, modifs Hyprland, etc.), rapatrier dans `Claude-Memoire/etat.md` l'état et le contexte de ce projet (code, git log, anciennes mémoires locales) pour qu'Antigravity puisse le reprendre.
6. **« Mets la mémoire sur Google Drive »** : quand je dis ça (ou équivalent) dans un projet, sans redemander : lister la racine du coffre ; si un dossier existe pour ce projet, écrire dans son `Claude-Memoire/` ; sinon créer `<nom-du-projet>/Claude-Memoire/` (nom en kebab-case tiré du dossier ou du repo), puis écrire `etat.md` à partir du code, du git log et des mémoires locales. Me donner le chemin du dossier à la fin.
7. **Sécurité** : jamais de mot de passe, token, clé API ou secret dans le coffre.
8. **Pas de mémoire intégrée** : ne rien écrire dans `~/.claude/projects/*/memory/` (ni MEMORY.md, ni fiches). Si un dossier de mémoire locale contient encore des notes, les migrer dans le coffre puis ne laisser qu'un `MEMORY.md` d'une ligne qui renvoie vers le dossier du coffre.

## Mémoire optimisée (format des notes Claude)
Utiliser le skill `obsidian:obsidian-markdown` pour écrire les notes.
- **`etat.md` = point d'entrée**, court : propriétés, résumé en une phrase (callout `[!abstract]`), callout `[!important]` vers les règles à lire d'abord, emplacements (dossier, dépôt, URL), étape en cours, **« En attente » en cases à cocher** `- [ ]`, puis la liste des autres notes en `[[liens]]`.
- **Une note = un sujet**, nommée en kebab-case, liée depuis `etat.md` et qui renvoie vers lui (`Retour : [[etat]]`). Selon le projet : `regles-de-travail` (comment je veux qu'on travaille, pièges déjà rencontrés), `architecture` (fichiers, techno, commandes de test et de lancement), `decisions` (journal daté, le plus récent en bas), `faits-verifies` (faits sourcés à ne pas contredire, erreurs déjà corrigées), et toute note de référence utile.
- **Propriétés en tête de chaque note** : `type` (etat, regles, technique, reference, journal, checklist), `projet`, `maj: YYYY-MM-DD`, `tags`.
- **Écrire pour reprendre vite** : faits concrets, chemins exacts, commandes à copier, le *pourquoi* des règles. Callouts `[!warning]` / `[!danger]` pour les pièges et ce qu'il ne faut jamais faire, `==surligné==` pour l'essentiel. Pas de récit de session.
- **Quand lire** : au début de toute tâche sur un projet, lire `etat.md` puis les notes qu'il désigne, et `Antigravity-Memoire/` s'il existe.
- **Quand écrire** : dès qu'une décision est prise, qu'une règle est donnée, qu'un piège est découvert ou qu'une étape se termine ; mettre `maj` à jour. Corriger ou supprimer une note fausse plutôt qu'empiler. Vérifier à la fin que tous les `[[liens]]` pointent vers un fichier existant.

## Config partagée
Ce fichier vit dans `~/GoogleDrive/AI-Config-Sync/CLAUDE.md` (symlink `~/.claude/CLAUDE.md`), à côté de `GEMINI.md`. Le modifier là, jamais en remplaçant le symlink.
