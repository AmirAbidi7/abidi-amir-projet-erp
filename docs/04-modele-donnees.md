# 04 — Modèle de données

## 1. Diagramme entité-association

```mermaid
erDiagram
    Employe ||--o{ DemandeConge : "dépose"
    Employe ||--o{ SoldeConge : "possède"
    DemandeConge ||--o{ HistoriqueValidation : "trace"
    Utilisateur }o--|| Employe : "correspond à"
    JourFerie }o--o{ DemandeConge : "exclu du calcul"

    Employe {
        string Email PK
        string Matricule
        string Nom
        string Prenom
        string Service
        string ManagerEmail FK
        string SuppleantEmail FK
        date DateEntree
        bool Actif
    }

    DemandeConge {
        guid DemandeCongeId PK
        string Demandeur FK
        choice TypeConge
        date DateDebut
        date DateFin
        bool DemiDebut
        bool DemiFin
        decimal NbJours
        choice Statut
        string Motif
        file Justificatif
        string ValideurN1 FK
        string Commentaire
    }

    SoldeConge {
        guid SoldeCongeId PK
        string Employe FK
        int Annee
        decimal JoursAcquis
        decimal JoursPris
        decimal JoursEnAttente
    }

    HistoriqueValidation {
        guid HistoriqueValidationId PK
        guid DemandeCongeId FK
        int Etape
        string Decideur
        choice Decision
        datetime DateDecision
        string Commentaire
    }

    Utilisateur {
        string Email PK
        choice Role
        objectid UserDataverseId
    }

    Parametre {
        string Cle PK
        decimal Valeur
        string Description
    }

    JourFerie {
        date Date PK
        string Libelle
    }
```

## 2. Tables

### 2.1 `Employe` — référentiel *(à créer)*

| Colonne | Type | Contraintes | Rôle |
|---|---|---|---|
| `Email` | Texte (colonne principale) | obligatoire, unique | Identifiant et clé de rapprochement |
| `Matricule` | Texte | obligatoire | Identifiant RH |
| `Nom` | Texte | obligatoire | Affichage |
| `Prenom` | Texte | obligatoire | Affichage |
| `Service` | Texte | obligatoire | Base du calcul de couverture (RG-05) |
| `ManagerEmail` | Texte | obligatoire | Destinataire du niveau N+1 |
| `SuppleantEmail` | Texte | facultatif | Délégation (RG-04) |
| `DateEntree` | Date | obligatoire | Ancienneté |
| `Actif` | Oui/Non | défaut Oui | Filtre les sortants |

> **Pourquoi cette table est indispensable :** sans `Service`, la règle RG-05
> n'existe pas ; sans `ManagerEmail`, le circuit de validation n'a pas de
> destinataire. Le périmètre initial de trois tables ne suffisait pas.

### 2.2 `DemandeConge` — cycle de vie *(créée)*

| Colonne | Type | Contraintes | Rôle |
|---|---|---|---|
| `Demandeur` | Texte (colonne principale) | obligatoire | Email de l'employé |
| `TypeConge` | Choix | Annuel, Maladie, Sans solde, Récupération | Nature |
| `DateDebut` | Date seule | obligatoire | Début |
| `DateFin` | Date seule | obligatoire, ≥ DateDebut | Fin |
| `DemiDebut` | Oui/Non | défaut Non | Première journée à midi (RG-01) |
| `DemiFin` | Oui/Non | défaut Non | Dernière journée à midi (RG-01) |
| `NbJours` | Décimal | > 0, minimum 0,5 | Jours ouvrés calculés (RG-01) |
| `Statut` | Choix | Brouillon, Soumise, ValideeN1, ValideeRH, Refusee, Annulee | État |
| `Motif` | Texte multiligne | obligatoire | Justification du demandeur |
| `Justificatif` | Fichier | obligatoire si Maladie | Pièce jointe |
| `ValideurN1` | Texte | alimenté par le flux | Destinataire du niveau 1 (ADR-003) |
| `Commentaire` | Texte multiligne | facultatif | Dernier commentaire de décision |
| `NbRelances` | Nombre entier | défaut 0 | Relances déjà envoyées (FLX-03) |
| `DerniereRelance` | Date et heure | facultatif | Horodatage de la dernière relance |

### 2.3 `SoldeConge` — droits *(créée)*

| Colonne | Type | Contraintes | Rôle |
|---|---|---|---|
| `Employe` | Texte (colonne principale) | obligatoire | Email |
| `Annee` | Nombre entier | obligatoire | Exercice |
| `JoursAcquis` | Décimal | ≥ 0 | Droits de l'année |
| `JoursPris` | Décimal | ≥ 0 | Débités après validation RH |
| `JoursEnAttente` | Décimal | ≥ 0 | Réservés dès la soumission |
| `MotifAjustement` | Texte multiligne | facultatif en base, obligatoire à la saisie | Justifie un ajustement RH (EF-11) |

**Solde disponible = `JoursAcquis − JoursPris − JoursEnAttente`** (RG-02).

### 2.4 `HistoriqueValidation` — audit *(à créer)*

| Colonne | Type | Contraintes | Rôle |
|---|---|---|---|
| `DemandeCongeId` | Recherche → DemandeConge | obligatoire | Demande concernée |
| `Etape` | Nombre entier | 1 = N+1, 2 = RH | Niveau |
| `Decideur` | Texte | obligatoire | Email du décideur effectif |
| `Decision` | Choix | Validee, Refusee | Décision |
| `DateDecision` | Date et heure | obligatoire | Horodatage |
| `Commentaire` | Texte multiligne | obligatoire si refus | Motif |

Aucune mise à jour, aucune suppression : la table est en ajout seul (ENF-03).

### 2.5 `Utilisateur` — habilitations *(à créer)*

| Colonne | Type | Contraintes | Rôle |
|---|---|---|---|
| `Email` | Texte (colonne principale) | obligatoire | Compte |
| `Role` | Choix | Employe, Manager, RH | Rôle effectif |
| `UserDataverseId` | Texte | facultatif | Correspondance `systemuser` |

Cette table porte le **rôle applicatif** (ce que l'application affiche) ; les
rôles de sécurité Dataverse portent le **cloisonnement** (ce que l'utilisateur
peut lire). Les deux sont nécessaires : l'un sans l'autre ne suffit pas.

### 2.6 `Parametre` — configuration *(créée)*

| Colonne | Type | Contraintes |
|---|---|---|
| `Cle` | Texte (colonne principale) | obligatoire, unique |
| `Valeur` | Décimal | obligatoire |
| `Description` | Texte | facultatif |

Clés utilisées :

| Clé | Valeur par défaut | Effet |
|---|---|---|
| `CouvertureMinPourcent` | 50 | Seuil de RG-05 |
| `DelaiRelanceHeures` | 48 | Délai avant relance |
| `NbRelancesMax` | 2 | Relances avant escalade |
| `JoursAcquisAnnuelsDefaut` | 30 | Droits créés à l'initialisation |
| `JoursParSemaine` | 5 | Base du calcul RG-01 |

### 2.7 `JourFerie` — calendrier *(à créer)*

| Colonne | Type | Contraintes |
|---|---|---|
| `Libelle` | Texte (colonne principale) | obligatoire |
| `Date` | Date | obligatoire, unique |

> Dataverse impose que la colonne principale soit de type texte : c'est
> `Libelle`, pas `Date`. Le calcul RG-01 lit `Date`. Voir
> [`07-creation-des-tables.md`](07-creation-des-tables.md) §3.2.

Utilisée par RG-01 pour exclure les jours non ouvrés.

## 3. Journal des modifications du modèle

| Date | Modification | Motif |
|---|---|---|
| 14/12/2026 | Création de `DemandeConge`, `SoldeConge`, `Parametre` | Noyau du processus |
| 14/12/2026 | Ajout de `Employe` | Nécessaire à RG-05 (couverture par service) et au routage |
| 14/12/2026 | Ajout de `HistoriqueValidation` | Exigence de traçabilité EF-14 / ENF-03 |
| 14/12/2026 | Ajout de `Utilisateur` | Affichage conditionnel par rôle (EF-13) |
| 14/12/2026 | Ajout de `JourFerie` | Exactitude du calcul RG-01 |
| 14/12/2026 | Ajout de `NbRelances` et `DerniereRelance` sur `DemandeConge` | Compteur et horodatage des relances (FLX-03) |
| 14/12/2026 | Ajout de `MotifAjustement` sur `SoldeConge` | Traçabilité des ajustements RH (EF-11) |
| 14/12/2026 | Ajout de `DemiDebut` et `DemiFin` sur `DemandeConge` | RG-01 : le flux recalcule `NbJours`, il doit connaître les demi-journées |

## 4. Correspondance avec le modèle cible Business Central

| Dataverse | Business Central (AL) |
|---|---|
| `Employe` | `Employee` (standard) + extension `"Service"`, `"ManagerEmail"` |
| `SoldeConge` | Table `"Droit à congé"` |
| `DemandeConge` | Table `"Demande de congé"` (cible) |
| `Parametre` | Table `"Paramètre congé"` ou `Setup` |
| `JourFerie` | `"Jours fériés"` (standard) |

Le code AL correspondant se trouve dans [`/al`](../al/README.md).
