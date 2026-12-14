# /al — Extension AL (Business Central)

Le cahier des charges demande — partie A — au moins trois objets personnalisés,
la gestion des rôles, une exposition via Web Services et un état. Ce dossier
contient ces objets, écrits en **AL Language** pour Business Central, successeur
officiel de Dynamics NAV. Le code reprend les mêmes règles métier que
l'implémentation Power Platform (`docs/05-regles-de-gestion.md`), ce qui permet
aux deux modes de cohabiter.

## Objets livrés

| N° | Type | Nom | Rôle |
|---|---|---|---|
| 50100 | Table | `"Droit à congé"` | Soldes par employé et par exercice, calcul du disponible |
| 50101 | Table | `"Demande de congé"` | Cycle de vie de la demande, six états |
| 50102 | Table | `"Jour férié"` | Calendrier (RG-01) |
| 50103 | Table | `"Paramètre congé"` | Seuils et délais, modifiables sans redéploiement |
| 50104 | Table | `"Historique validation"` | Journal en ajout seul (EF-14, ENF-03) |
| 50105 | Table | `"Utilisateur congé"` | Rôle applicatif par utilisateur |
| 50100 | TableExtension | `"Employee Congés"` | Service, manager, suppléant, actif |
| 50100 | Enum | `"Type Congé"` | Annuel, Maladie, Sans solde, Récupération |
| 50101 | Enum | `"Statut Demande"` | Brouillon → Soumise → Validée N1 → Validée RH, Refusée, Annulée |
| 50102 | Enum | `"Rôle congé"` | Employé, Manager, RH |
| 50103 | Enum | `"Décision"` | Validée, Refusée, Annulée, Relance, Erreur, Soumise |
| 50100 | Page | `"Soldes de congés"` | Consultation et ajustement RH |
| 50101 | Page | `"Demandes de congé"` | Liste et décisions |
| 50102 | Page | `"Droits congés API"` | Page d'API OData (`/api/erpigl5/conges/v1.0/droits`) |
| 50100 | Codeunit | `"Gestion congés"` | RG-01 à RG-07 : calcul, contrôles, décisions |
| 50100 | Report | `"Absences par service et par mois"` | État métier (EF-15) |
| 50100–50102 | PermissionSet | `"Congés - Lecture"`, `"Congés - Saisie"`, `"Congés - Validation"` | Rôles |

## Arborescence

```
al/
├── README.md
└── src/
    ├── app.json
    ├── Codeunit/       GestionConges.Codeunit.al
    ├── Enum/           TypeConge, StatutDemande, RoleConge, Decision
    ├── Page/           SoldesConge, DemandesConge, DroitsCongeAPI
    ├── PermissionSet/  CongesLecture, CongesSaisie, CongesValidation
    ├── Report/         AbsencesParService.Report.al
    ├── Table/          DroitAConge, DemandeConge, JourFerie,
    │                   ParametreConge, HistoriqueValidation, UtilisateurConge
    └── TableExt/       Employee.TableExt.al
```

## Correspondance avec le modèle Dataverse

| Dataverse | Business Central |
|---|---|
| `Employe` | `Employee` (standard) + extension `"Employee Congés"` |
| `SoldeConge` | `"Droit à congé"` |
| `DemandeConge` | `"Demande de congé"` |
| `Parametre` | `"Paramètre congé"` |
| `JourFerie` | `"Jour férié"` |
| `HistoriqueValidation` | `"Historique validation"` |
| `Utilisateur` | `"Utilisateur congé"` |

La différence de clé est assumée : Dataverse identifie un employé par son
adresse électronique (ADR-003), Business Central par son `Employee."No."`. La
page d'API expose le numéro d'employé, et `FLX-04` fait la correspondance à la
réception — c'est le seul endroit où les deux modèles se rencontrent.

## Implémentation des règles

| Règle | Procédure |
|---|---|
| RG-01 | `CalculerJoursOuvres`, `EstJourOuvre` |
| RG-02 | `VerifierSolde` + `"Droit à congé".Reserver / Liberer / Consommer` |
| RG-03 | `VerifierChevauchement` |
| RG-04 | `DeterminerValidateur`, `EstAbsent`, `EstValideurN1` |
| RG-05 | `VerifierCouverture`, `EffectifService`, `AbsentsValides` |
| RG-06 | `EstTransitionAutorisee`, garde de relecture dans `Decider` |
| RG-07 | `VerifierAnteriorite` |

Le point d'entrée est `Soumettre` : il enchaîne RG-07, RG-01, RG-03, RG-02,
RG-05 puis RG-04, dans cet ordre — du contrôle le moins coûteux au plus coûteux.
`Decider` porte les cinq décisions et leurs effets sur le solde.

## Compilation

Il n'y a pas de compilateur AL en ligne de commande autonome : la compilation
se fait dans **VS Code** avec l'extension *AL Language* :

1. Ouvrir le dossier `al/src` dans VS Code.
2. Se connecter à un environnement Business Central (action *AL: Go to
   Business Central*, ou un fichier `launch.json`).
3. *Ctrl+Shift+B* pour compiler, *AL: Publish* pour déployer dans
   l'environnement connecté.

Prérequis : un fichier `.alpackages/` contenant les symboles de la plateforme
(récupérés automatiquement à la première connexion à un environnement, ou via
*AL: Download Symbol*s). Aucun de ces prérequis n'est disponible sur une
machine Linux sans environnement BC : c'est la limite documentée ci-dessous.

> **Non compilé à ce jour.** Le code a été écrit et relu, mais aucun
> environnement Business Central n'a pu être provisionné depuis le tenant du
> projet (voir [ADR-001](../docs/decisions/ADR-001-remplacement-de-nav.md)). La
> première compilation pourra demander des ajustements mineurs de symboles
> (nom des champs standard de `Employee` selon la localisation). Les règles, la
> signature des procédures et le modèle de données, eux, sont arrêtés.

## État et limites connues

- **Compilé / publié :** non, faute d'environnement. Le code est autonome et ne
  dépend d'aucun composant propriétaire.
- **Mise en page de l'état :** le rapport est déclaré sans `RDLCLayout` ; la mise
  en page se génère depuis VS Code (*AL: Generate report layout*) à la première
  ouverture dans un environnement.
- **Sécurité :** les jeux d'autorisations sont fournis, mais l'affectation aux
  utilisateurs reste une opération d'administration.
- **Intégration :** `FLX-04` lit cette extension par la page d'API ; en
  démonstration, il lit Dataverse. Une seule action change à la bascule.
