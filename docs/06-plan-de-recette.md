# 06 — Plan de recette et jeu de données

## 1. Jeu de données de démonstration

Les données sont **entièrement fictives**. Le domaine `demo.local` n'existe pas.

> **Deux jeux de données, deux usages.** Ce document décrit le jeu **complet**
> de la recette (31 scénarios, demandes D1 à D5 pré-chargées, fériés 2027,
> Karim avec 5 jours en attente). Le
> [`09-guide-de-construction.md`](09-guide-de-construction.md) §A.5 définit un
> jeu **minimal de démonstration** : seuls les fériés 2026, un `JoursEnAttente`
> cohérent avec les demandes réellement présentes (0 pour Karim), et une seule
> demande pré-chargée (D1). Les deux jeux partagent employés, rôles et soldes ;
> celui du guide est le sous-ensemble de celui-ci qui suffit à dérouler le
> script de démonstration en huit minutes.

### 1.1 Employés

| Email | Nom | Service | Manager | Suppléant | Entrée |
|---|---|---|---|---|---|
| `jean.dupont@demo.local` | Dupont Jean | Informatique | sophie.martin | — | 2021-09-01 |
| `leila.haddad@demo.local` | Haddad Leila | Informatique | sophie.martin | — | 2022-03-14 |
| `karim.benali@demo.local` | Benali Karim | Informatique | sophie.martin | — | 2020-01-06 |
| `sophie.martin@demo.local` | Martin Sophie | Informatique | amine.ziani | **karim.benali** | 2019-05-02 |
| `marc.leroy@demo.local` | Leroy Marc | Comptabilité | amine.ziani | — | 2023-02-01 |
| `fatima.belkacem@demo.local` | Belkacem Fatima | Comptabilité | amine.ziani | — | 2021-11-15 |
| `youcef.amrani@demo.local` | Amrani Youcef | Comptabilité | amine.ziani | — | 2024-01-08 |
| `amine.ziani@demo.local` | Ziani Amine | Direction | *(aucun)* | — | 2018-04-02 |
| `nadia.cherif@demo.local` | Cherif Nadia | RH | amine.ziani | — | 2019-09-30 |

Effectifs actifs : **Informatique 4**, **Comptabilité 3**, Direction 1, RH 1.

Avec un seuil de couverture à **50 %**, cela donne :

| Service | Effectif | Absences tolérées | Première absence refusée |
|---|---|---|---|
| Informatique | 4 | 2 (50 % restant) | la 3ᵉ (25 %) |
| Comptabilité | 3 | 1 (66 % restant) | la 2ᵉ (33 %) |

### 1.2 Soldes (exercice en cours)

| Employé | JoursAcquis | JoursPris | JoursEnAttente |
|---|---|---|---|
| jean.dupont | 30 | 10 | 0 |
| leila.haddad | 30 | 28 | 0 |
| karim.benali | 30 | 20 | 5 |
| sophie.martin | 30 | 15 | 0 |
| marc.leroy | 30 | 5 | 0 |
| fatima.belkacem | 30 | 0 | 0 |
| youcef.amrani | 25 | 0 | 0 |
| amine.ziani | 30 | 12 | 0 |
| nadia.cherif | 30 | 8 | 0 |

### 1.3 Paramètres

| Clé | Valeur |
|---|---|
| `CouvertureMinPourcent` | 50 |
| `DelaiRelanceHeures` | 48 |
| `NbRelancesMax` | 2 |
| `JoursAcquisAnnuelsDefaut` | 30 |
| `JoursParSemaine` | 5 |

### 1.4 Jours fériés

| Date | Libellé |
|---|---|
| 2027-01-01 | Jour de l'an |
| 2027-05-01 | Fête du travail |
| 2027-12-25 | Noël |

*(Liste volontairement courte : elle sert à démontrer l'exclusion des jours non
ouvrés, pas à modéliser un calendrier national complet.)*

### 1.5 Demandes pré-chargées

| # | Demandeur | Service | Période | Type | Statut | Usage |
|---|---|---|---|---|---|---|
| D1 | marc.leroy | Comptabilité | lundi → mercredi | Annuel | Validée RH | Sert de base à RG-05 |
| D2 | fatima.belkacem | Comptabilité | lundi → mercredi | Annuel | Validée RH | Sert de base à RG-05 |
| D3 | karim.benali | Informatique | lundi → vendredi | Annuel | Validée RH | Base RG-05 |
| D4 | leila.haddad | Informatique | lundi → mardi | Annuel | Soumise | File de validation, test de relance |
| D5 | sophie.martin | Informatique | mercredi → vendredi | Annuel | Validée RH | Déclenche RG-04 pour son équipe |

## 2. Scénarios de recette

Chaque scénario renvoie à un cas de test de règle
([`05-regles-de-gestion.md`](05-regles-de-gestion.md)).

### 2.1 Parcours nominal

| # | Scénario | Résultat attendu | État |
|---|---|---|---|
| T-01 | Jean dépose 5 jours ouvrés (solde 20) | Accepté, statut Soumise, `JoursEnAttente = 5` | À exécuter |
| T-02 | Sophie valide au niveau 1 | Statut Validée N1, RH notifiées | À exécuter |
| T-03 | Nadia valide au niveau 2 | Statut Validée RH, `JoursPris += 5`, `JoursEnAttente -= 5` | À exécuter |
| T-04 | Jean consulte son historique | La demande apparaît avec les deux validations | À exécuter |

### 2.2 Contrôles de validation

| # | Scénario | Règle | Résultat attendu | État |
|---|---|---|---|---|
| T-05 | Leila demande 5 jours (solde 2) | RG-02 | Refus, message indiquant 2 disponibles | À exécuter |
| T-06 | Karim demande 6 jours (solde 5) | RG-02 | Refus, message indiquant 5 disponibles | À exécuter |
| T-07 | Jean dépose une demande chevauchant la sienne | RG-03 | Refus, demande en conflit citée | À exécuter |
| T-08 | Jean dépose sur un brouillon existant | RG-03 | Accepté (un brouillon n'engage rien) | À exécuter |
| T-09 | 3ᵉ absence simultanée en Informatique (effectif 4) | RG-05 | Refus, jour fautif cité | À exécuter |
| T-10 | 2ᵉ absence simultanée en Comptabilité (effectif 3) | RG-05 | Refus, taux 33 % cité | À exécuter |
| T-11 | Demande annuelle démarrant hier | RG-07 | Refus | À exécuter |
| T-12 | Congé maladie démarrant hier avec justificatif | RG-07 | Accepté | À exécuter |
| T-13 | Congé maladie démarrant hier sans justificatif | RG-07 | Refus | À exécuter |
| T-14 | Jean demande du vendredi au lundi | RG-01 | `NbJours = 2` | À exécuter |
| T-15 | Demande incluant le 1ᵉʳ mai | RG-01 | Jour férié exclu du décompte | À exécuter |

### 2.3 Suppléance

| # | Scénario | Règle | Résultat attendu | État |
|---|---|---|---|---|
| T-16 | Jean dépose, Sophie présente | RG-04 | `ValideurN1 = sophie.martin` | À exécuter |
| T-17 | Jean dépose, Sophie en congé validé sur la période | RG-04 | `ValideurN1 = karim.benali` | À exécuter |
| T-18 | Amine dépose (aucun manager) | RG-04 | `ValideurN1 = RH` | À exécuter |

### 2.4 États et transitions

| # | Scénario | Règle | Résultat attendu | État |
|---|---|---|---|---|
| T-19 | Validation RH sur une demande encore Soumise | RG-06 | Refusé côté flux, bouton masqué côté app | À exécuter |
| T-20 | Jean annule une demande Soumise | RG-06 | Statut Annulée, `JoursEnAttente` libéré | À exécuter |
| T-21 | Jean tente d'annuler une demande Validée RH | RG-06 | Refusé, message explicite | À exécuter |
| T-22 | Deux validateurs agissent en même temps | RG-06 | Le second arrivé voit un refus, aucun écrasement | À exécuter |

### 2.5 Automatisation

| # | Scénario | Flux | Résultat attendu | État |
|---|---|---|---|---|
| T-23 | Demande Soumise depuis 49 h | FLX-03 | Relance n°1 envoyée | À exécuter |
| T-24 | Demande Soumise depuis 3 relances | FLX-03 | Escalade aux RH | À exécuter |
| T-25 | Refus d'approbation | FLX-02 | Statut Refusée, jours libérés, demandeur notifié | À exécuter |
| T-26 | Flux de soumission en erreur technique | FLX-01 | Message d'échec journalisé, RH alertées | À exécuter |
| T-27 | Synchronisation quotidienne | FLX-04 | Soldes réconciliés, compte rendu écrit | À exécuter |

### 2.6 Sécurité

| # | Scénario | Résultat attendu | État |
|---|---|---|---|
| T-28 | Jean ouvre l'application | Ne voit que ses demandes | À exécuter |
| T-29 | Sophie ouvre l'application | Voit les demandes de son service uniquement | À exécuter |
| T-30 | Jean tente d'atteindre l'écran Soldes | Écran inaccessible, bouton absent | À exécuter |
| T-31 | Jean appelle directement l'API Dataverse | Le rôle de sécurité refuse la lecture | À exécuter |

## 3. Critères de sortie

La recette est considérée comme passée lorsque :

- les scénarios T-01 à T-04 passent (parcours nominal complet) ;
- les scénarios T-05 à T-15 passent (les sept règles de gestion) ;
- les scénarios T-16 à T-18 passent (suppléance) ;
- les scénarios T-23 et T-25 passent (automatisation et gestion d'erreur) ;
- les scénarios T-28 à T-31 passent (cloisonnement).

Les scénarios restants peuvent être signalés comme non exécutés dans le rapport,
avec justification.
