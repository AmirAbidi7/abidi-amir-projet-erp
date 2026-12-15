# Gestion des congés et absences — Projet ERP

Application de gestion des demandes de congé de bout en bout : dépôt de la
demande, contrôle automatique des droits et de la capacité du service, circuit de
validation à deux niveaux, notification, relance et suivi des soldes.

**Projet individuel — module ERP.**
Auteur : **Amir Abidi**
Dépôt : `abidi-amir-projet-erp`

---

## 1. Le sujet

Le processus retenu est **la gestion des congés et des absences**. Il respecte les
trois exigences de l'énoncé :

- **un processus de gestion complet** — de la saisie à la mise à jour des soldes,
  avec un cycle de vie à six états ;
- **au moins deux rôles** — en réalité trois : Employé, Manager, RH ;
- **une logique de validation** — sept règles métier, dont deux qui exigent un
  véritable calcul (couverture du service, suppléance).

Ce qui distingue le projet d'un simple formulaire :

| Règle | Ce qu'elle apporte |
|---|---|
| RG-02 — solde disponible | Le solde en attente empêche de déposer trois demandes sur un même droit |
| RG-04 — suppléance | Un manager absent est remplacé ; personne ne peut s'auto-valider |
| RG-05 — couverture du service | Un congé est refusé s'il vide le service sous le seuil paramétré |

## 2. Architecture

```mermaid
flowchart LR
    subgraph PP["Power Platform"]
        APP["Application canvas<br/>Power Apps<br/>5 écrans"]
        FLOW["4 flux<br/>Power Automate"]
    end

    subgraph DVS["Dataverse"]
        direction TB
        T1[("DemandeConge<br/>cycle de vie")]
        T2[("SoldeConge<br/>droits")]
        T3[("Employe<br/>référentiel")]
        T4[("HistoriqueValidation<br/>audit")]
    end

    subgraph BC["Business Central — mode cible"]
        AL["Extension AL<br/>table · page · codeunit<br/>état · page d'API"]
    end

    APP -->|"lit / écrit"| T1
    APP -->|"lecture"| T2
    APP -->|"déclenche"| FLOW
    FLOW -->|"contrôles RG-02 à RG-07"| T1
    FLOW -->|"met à jour"| T2
    FLOW -->|"journalise"| T4
    FLOW -.->|"OData, planifié"| AL
    AL -.->|"soldes et droits"| T2
    T3 -.-> T1
```

**Principe.** Dataverse porte le *cycle de vie* des demandes ; Business Central
est l'autorité sur les *données de référence* dans le mode cible. Les deux sont
reliés par des flux, jamais par un appel synchrone bloquant.

Décisions d'architecture détaillées :
[ADR-001](docs/decisions/ADR-001-remplacement-de-nav.md) (remplacement de NAV),
[ADR-002](docs/decisions/ADR-002-dataverse-comme-source-de-donnees.md) (Dataverse
comme source du cycle de vie),
[ADR-003](docs/decisions/ADR-003-valideur-stocke-en-texte.md) (valideur en texte).

## 3. Documentation

| Document | Contenu |
|---|---|
| [`docs/01-cahier-des-charges.md`](docs/01-cahier-des-charges.md) | Périmètre, acteurs, exigences, critères d'acceptation |
| [`docs/02-cas-utilisation.md`](docs/02-cas-utilisation.md) | 10 cas d'utilisation et scénarios |
| [`docs/03-processus-bpmn.md`](docs/03-processus-bpmn.md) | Processus en quatre couloirs, cycle de vie, relances |
| [`docs/04-modele-donnees.md`](docs/04-modele-donnees.md) | Modèle entité-association et spécification des tables |
| [`docs/05-regles-de-gestion.md`](docs/05-regles-de-gestion.md) | RG-01 à RG-07 et cas de test |
| [`docs/06-plan-de-recette.md`](docs/06-plan-de-recette.md) | Plan de tests et jeux de données |
| [`docs/07-creation-des-tables.md`](docs/07-creation-des-tables.md) | Création des tables complémentaires, pas à pas |
| [`docs/08-export-import-solution.md`](docs/08-export-import-solution.md) | Export, réimport et sauvegarde de la solution |
| [`docs/09-guide-de-construction.md`](docs/09-guide-de-construction.md) | Ordre de construction, formules à copier, script de démonstration |
| [`docs/09-guide-de-construction.en.md`](docs/09-guide-de-construction.en.md) | English version of the construction guide (identical formulas) |
| [`docs/10-guide-utilisateur.md`](docs/10-guide-utilisateur.md) | Manuel d'utilisation pour employés, managers et RH |

## 4. Arborescence

```
.
├── README.md
├── docs/                  Documentation fonctionnelle et technique
│   └── decisions/         Décisions d'architecture (ADR)
├── nav/                   Emplacement imposé par l'énoncé — voir nav/README.md
├── al/                    Extension AL (Business Central) — objets métier
├── powerapps/             Application canvas : structure, formules, nommage
├── powerautomate/         Définition des quatre flux
├── rapport/               Rapport de projet (PDF)
└── presentation/          Support de soutenance
```

> **Note sur `/nav`.** L'énoncé impose un dossier `nav`. Le projet n'utilise pas
> Dynamics NAV : il est remplacé par une architecture Dynamics 365 + Dataverse,
> avec les objets métier écrits en AL. La justification complète est dans
> [`docs/decisions/ADR-001-remplacement-de-nav.md`](docs/decisions/ADR-001-remplacement-de-nav.md).

## 5. Rôles et comptes de démonstration

Les données sont **entièrement fictives**. Aucun compte réel n'est utilisé.

| Rôle | Compte de démonstration | Peut |
|---|---|---|
| Employé | `jean.dupont@demo.local` | Créer, soumettre, annuler ses demandes ; consulter son solde |
| Manager | `sophie.martin@demo.local` | Valider ou refuser les demandes de son service |
| Suppléant | `karim.benali@demo.local` | Remplacer la manager lorsqu'elle est absente |
| RH | `nadia.cherif@demo.local` | Second niveau, soldes, paramètres, états |

Le service **Informatique** compte 4 employés actifs ; le seuil de couverture est
fixé à 50 %, ce qui rend RG-05 observable : deux absences simultanées passent,
trois sont refusées.

Ces comptes n'existant pas dans l'annuaire du tenant, l'application comporte un
**mode démonstration** explicite : un sélecteur étiqueté remplace l'identité
présentée. Les contrôles de rôle et les vérifications côté flux restent
identiques — voir [`docs/09-guide-de-construction.md`](docs/09-guide-de-construction.md) §B.4.

## 6. Installation et import

### 6.1 Prérequis

- Un environnement Dataverse (Dynamics 365 Sales ou environnement Power Platform
  disposant d'une base Dataverse).
- Une licence Power Apps permettant les connecteurs premium (Dataverse).
- Aucun composant Windows n'est nécessaire.

### 6.2 Construction puis export de la solution Dataverse

Les tables se créent dans le portail, dans la solution du projet
([`docs/09-guide-de-construction.md`](docs/09-guide-de-construction.md), porte A,
et [`docs/07-creation-des-tables.md`](docs/07-creation-des-tables.md)). Une fois
l'application et les flux construits, la solution s'exporte en un seul fichier
(zip) qui sera déposé dans `powerapps/solution/` — procédure complète dans
[`docs/08-export-import-solution.md`](docs/08-export-import-solution.md).
L'import sur un autre environnement suit la même page ; le jeu de données de
démonstration est décrit dans
[`docs/06-plan-de-recette.md`](docs/06-plan-de-recette.md) §1.

### 6.3 Construction de l'application

L'application canvas se construit dans le portail, écran par écran :
[`docs/09-guide-de-construction.md`](docs/09-guide-de-construction.md) donne
l'ordre exact, les propriétés à copier et les valeurs de test. Une fois
terminée, elle s'exporte en solution (voir
[`docs/08-export-import-solution.md`](docs/08-export-import-solution.md)).

### 6.4 Construction des flux

`FLX-01` et `FLX-02` se construisent dans le portail Power Automate selon
[`docs/09-guide-de-construction.md`](docs/09-guide-de-construction.md) (portes C
et D) ; `FLX-03` et `FLX-04` suivent la porte F. Comme l'application, ils
s'exportent ensuite dans la solution (zip déposé dans `powerautomate/solution/`
après construction).

Connexions requises : **Dataverse** (tous les flux) et le déclencheur
**Power Apps (V2)** (`FLX-01`, `FLX-02`). L'action d'envoi de courriel de
`FLX-03` exige une boîte aux lettres réelle : les comptes de démonstration
(`@demo.local`) n'en ont pas, elle est donc désactivée en démonstration et la
relance est tracée dans `HistoriqueValidation`.

### 6.5 Extension AL (mode cible)

Ouvrir `al/src` dans VS Code (extension *AL Language*), se connecter à un
environnement Business Central, puis *Ctrl+Shift+B* (compiler) et
*AL: Publish* (déployer). Aucun environnement BC n'étant accessible depuis le
tenant du projet, l'extension n'a pas encore été compilée — voir
[`al/README.md`](al/README.md) §Compilation.

Voir [`al/README.md`](al/README.md) pour le détail des objets et des prérequis.

## 7. État d'avancement

| Lot | État |
|---|---|
| Analyse, modélisation, cahier des charges | Terminé |
| Modèle de données Dataverse | Terminé |
| Application canvas (5 écrans) | Spécifiée — construite dans Studio selon `docs/09` |
| Flux Power Automate (4) | Spécifiés — construits dans le portail selon `docs/09` |
| Extension AL | Écrit — non compilé (aucun environnement BC) |
| Rapport, support, vidéo | À faire |

Le suivi détaillé se fait sur le tableau Kanban du dépôt
(*Suivi du projet — Gestion des congés et absences*) ; chaque tâche est une issue.

## 8. Ressources externes citées

Aucun code tiers n'a été copié. La documentation suivante a servi de référence :

- Microsoft Learn — *Get started with AL* :
  <https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/devenv-get-started>
- Microsoft Learn — *Running a container-based development environment* :
  <https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/devenv-running-container-development>
- Microsoft Learn — *Working with sandboxes and entitlements* :
  <https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/devenv-work-sandbox-entitlements>
- Microsoft Learn — *Trial FAQ — Business Central* :
  <https://learn.microsoft.com/en-us/dynamics365/business-central/trial-faq>
- Microsoft Learn — *Local functionality and localization strategy* :
  <https://learn.microsoft.com/en-us/dynamics365/business-central/about-localization>
- Microsoft Learn — *Get started creating report layouts* :
  <https://learn.microsoft.com/en-us/dynamics365/business-central/ui-get-started-layouts>
- Microsoft Learn — *Dynamics NAV 2018 — Microsoft Lifecycle* :
  <https://learn.microsoft.com/en-us/lifecycle/products/dynamics-nav-2018>
- Microsoft Learn — *System Requirements for Microsoft Dynamics NAV 2018* :
  <https://learn.microsoft.com/en-us/dynamics-nav/system-requirements-for-microsoft-dynamics-nav>
- Microsoft Learn — *Download Microsoft Dynamics NAV 2018* :
  <https://learn.microsoft.com/en-us/dynamics/s-e/nav/msdnav2018download_672>
- Microsoft Learn — *Connect to Dataverse with model context protocol* :
  <https://learn.microsoft.com/en-us/power-apps/maker/data-platform/data-platform-mcp-other-clients>
- Microsoft Learn — *Power Apps Developer Plan* :
  <https://learn.microsoft.com/en-us/power-platform/developer/plan>

## 9. Auteur

**Amir Abidi** — projet individuel, module ERP.
