# 01 — Cahier des charges

**Projet :** Gestion des congés et absences
**Auteur :** Amir Abidi
**Version :** 1.0 — 14/12/2026
**Module :** ERP — projet individuel

---

## 1. Contexte et objectif

Une organisation doit gérer les demandes de congés de ses collaborateurs : dépôt
de la demande, contrôle des droits, validation hiérarchique puis validation
ressources humaines, mise à jour des soldes et suivi des absences par service.

Aujourd'hui ce processus est suivi sur papier et par courriel, ce qui produit
trois défauts : les soldes sont faux (personne ne décompte les demandes en
attente), les managers valident sans voir qui d'autre est absent, et il n'existe
aucune trace exploitable des décisions.

**Objectif :** dématérialiser ce processus de bout en bout, avec un contrôle
automatique des droits et de la capacité du service, et une traçabilité complète
des validations.

## 2. Périmètre

### 2.1 Dans le périmètre

- Référentiel des employés, de leur service et de leur hiérarchie.
- Saisie et suivi des demandes de congé (4 types).
- Contrôle automatique des droits et de la couverture du service.
- Circuit de validation à deux niveaux, avec délégation.
- Notifications et relances.
- Suivi des soldes et ajustement par les RH.
- État des absences par service et par mois.

### 2.2 Hors périmètre

- Calcul de la paie et des indemnités.
- Planification des remplacements et affectation des tâches.
- Gestion multi-sociétés / multi-tenants.
- Auto-inscription des employés (le référentiel est alimenté par les RH).
- Signature électronique des justificatifs.

## 3. Acteurs et rôles

| Rôle | Description | Droits principaux |
|---|---|---|
| **Employé** | Tout collaborateur disposant d'un solde | Créer, soumettre et annuler ses demandes ; consulter son solde et son historique |
| **Manager (N+1)** | Responsable hiérarchique de l'employé | Valider ou refuser les demandes de son équipe ; consulter les absences de son service |
| **RH** | Gestionnaire des congés | Valider ou refuser au second niveau ; ajuster les soldes ; paramétrer les règles ; consulter toutes les demandes |
| **Administrateur fonctionnel** | Paramétrage | Gérer les paramètres, les jours fériés et le référentiel |

Un utilisateur peut cumuler plusieurs rôles : un manager est aussi un employé.
Le rôle effectif est déterminé à l'exécution à partir de la table `Utilisateur`.

**Contrainte de séparation des tâches :** un utilisateur ne peut jamais valider
sa propre demande (voir RG-04).

## 4. Processus métier

Le déroulement détaillé, les états et les points de décision sont décrits dans
[`03-processus-bpmn.md`](03-processus-bpmn.md). Résumé :

```
Brouillon → Soumise → Validée N1 → Validée RH → (soldes mis à jour)
                ↓           ↓
             Refusée     Refusée
                ↓
            Annulée
```

## 5. Exigences fonctionnelles

| ID | Exigence | Priorité |
|---|---|---|
| **EF-01** | L'employé crée une demande avec : type de congé, date de début, date de fin, motif, justificatif optionnel | Indispensable |
| **EF-02** | Le nombre de jours est calculé automatiquement en jours ouvrés (week-ends et jours fériés exclus) | Indispensable |
| **EF-03** | La soumission est refusée si le solde disponible est insuffisant | Indispensable |
| **EF-04** | La soumission est refusée si elle ferait passer le service sous le taux de couverture minimal | Indispensable |
| **EF-05** | La demande suit un circuit à deux niveaux : manager puis RH | Indispensable |
| **EF-06** | Si le manager est absent, la validation est déléguée à son suppléant ; à défaut, elle remonte aux RH | Indispensable |
| **EF-07** | Chaque changement d'état déclenche une notification au bon acteur | Indispensable |
| **EF-08** | Une demande sans décision depuis 48 h déclenche une relance, puis une escalade | Souhaitable |
| **EF-09** | L'employé peut annuler une demande tant qu'elle n'est pas validée définitivement | Indispensable |
| **EF-10** | L'employé consulte son solde, ses demandes en cours et son historique | Indispensable |
| **EF-11** | Les RH ajustent les droits acquis d'un employé, avec motif obligatoire | Indispensable |
| **EF-12** | Les paramètres (taux de couverture, délai de relance, nombre de relances) sont modifiables sans redéploiement | Souhaitable |
| **EF-13** | Chaque acteur ne voit que les données auxquelles son rôle lui donne droit | Indispensable |
| **EF-14** | Chaque décision est journalisée : qui, quand, quelle étape, quel commentaire | Indispensable |
| **EF-15** | Un état liste les absences par service et par mois | Indispensable |

## 6. Exigences non fonctionnelles

| ID | Exigence |
|---|---|
| **ENF-01** | Sécurité : authentification par compte du tenant, autorisations par rôle et filtrage au niveau ligne |
| **ENF-02** | Ergonomie : interface utilisable sur téléphone et tablette, cinq écrans maximum pour le parcours nominal |
| **ENF-03** | Traçabilité : aucune décision ne peut être effacée, seulement contre-passée |
| **ENF-04** | Maintenabilité : nommage explicite des contrôles et des variables, aucune formule dupliquée |
| **ENF-05** | Robustesse : tout flux gère ses erreurs (run-after), journalise l'échec et ne laisse jamais une demande dans un état incohérent |
| **ENF-06** | Performance : affichage d'une liste de 200 demandes en moins de 3 secondes |
| **ENF-07** | Langue : interface et documentation en français |

## 7. Règles de gestion

Les règles RG-01 à RG-07 sont détaillées dans
[`05-regles-de-gestion.md`](05-regles-de-gestion.md). Ce sont elles qui
constituent la **logique de validation** exigée par l'énoncé :

- **RG-01** — Calcul en jours ouvrés.
- **RG-02** — Solde disponible suffisant.
- **RG-03** — Absence de chevauchement avec une demande existante.
- **RG-04** — Suppléance et interdiction d'auto-validation.
- **RG-05** — Couverture minimale du service.
- **RG-06** — Transitions d'état autorisées.
- **RG-07** — Antériorité de la date de début.

## 8. Contraintes techniques

- Environnement **Dynamics 365 Sales + Dataverse**, application **Power Apps**
  (canvas), automatisation **Power Automate**.
- Aucune donnée réelle : uniquement des données fictives.
- Les objets métier de la partie A sont écrits en **AL** (`/al`), voir
  [ADR-001](decisions/ADR-001-remplacement-de-nav.md).
- Pas de dépendance à un composant Windows dans la chaîne de production des
  livrables.

## 9. Livrables

1. Dépôt Git complet et à jour.
2. Solution Dataverse exportée (zip) + application canvas.
3. Flux Power Automate documentés et exportés.
4. Projet AL compilable.
5. Documentation technique et guide utilisateur.
6. Rapport (PDF) et support de présentation.
7. Vidéo de démonstration de 5 à 8 minutes.

## 10. Critères d'acceptation

Le projet est accepté si :

- [ ] Un employé crée une demande et la voit passer en « Soumise ».
- [ ] Une demande dépassant le solde est refusée avec un message explicite.
- [ ] Une demande qui ferait passer le service sous le seuil est refusée.
- [ ] Une demande chevauchante est refusée.
- [ ] Un manager absent voit sa demande routée vers son suppléant.
- [ ] Les deux niveaux de validation fonctionnent, avec notifications.
- [ ] Une demande sans décision depuis 48 h déclenche une relance.
- [ ] Les soldes sont mis à jour après validation RH.
- [ ] Un employé ne voit jamais les demandes d'un autre employé.
- [ ] L'état des absences par service et par mois s'affiche.
