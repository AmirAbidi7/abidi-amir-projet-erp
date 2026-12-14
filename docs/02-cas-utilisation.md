# 02 — Cas d'utilisation

## 1. Acteurs

| Acteur | Type | Description |
|---|---|---|
| Employé | Principal | Dépose et suit ses demandes de congé |
| Manager (N+1) | Principal | Valide le premier niveau pour son équipe |
| RH | Principal | Valide le second niveau, gère les soldes et les paramètres |
| Suppléant | Secondaire | Remplace le manager absent |
| Système | Secondaire | Calcule, notifie, relance |

## 2. Diagramme

```mermaid
flowchart LR
    E(("Employé"))
    M(("Manager N+1"))
    R(("RH"))
    S(("Système"))

    subgraph UC["Cas d'utilisation"]
        direction TB
        U1["UC-01 Consulter son solde"]
        U2["UC-02 Créer une demande"]
        U3["UC-03 Soumettre une demande"]
        U4["UC-04 Annuler une demande"]
        U5["UC-05 Valider ou refuser au niveau N+1"]
        U6["UC-06 Valider ou refuser au niveau RH"]
        U7["UC-07 Consulter les absences du service"]
        U8["UC-08 Ajuster un solde"]
        U9["UC-09 Paramétrer les règles"]
        U10["UC-10 Éditer l'état des absences"]
    end

    E --> U1
    E --> U2
    E --> U3
    E --> U4
    M --> U5
    M --> U7
    R --> U6
    R --> U7
    R --> U8
    R --> U9
    R --> U10
    S --> U3
    S --> U5
    S --> U6

    U3 -.->|"inclut"| RG["Contrôles RG-01 à RG-05, RG-07"]
    U5 -.->|"inclut"| RG
    U6 -.->|"inclut"| RG
```

## 3. Description des cas d'utilisation

### UC-01 — Consulter son solde

**Acteur :** Employé
**Déclencheur :** ouverture de l'écran d'accueil
**Précondition :** l'utilisateur est authentifié et relié à un employé

**Scénario nominal :**
1. Le système recherche la ligne `SoldeConge` de l'employé pour l'année en cours.
2. Il calcule le solde disponible : `JoursAcquis − JoursPris − JoursEnAttente`.
3. Il affiche les trois valeurs et le disponible mis en évidence.

**Exception :** aucune ligne de solde → affichage de 0 et bandeau d'alerte
« Aucun droit initialisé, contactez les RH ».

---

### UC-02 / UC-03 — Créer puis soumettre une demande

**Acteur :** Employé
**Déclencheur :** bouton « Nouvelle demande »
**Précondition :** un solde existe pour l'année en cours

**Scénario nominal :**
1. L'employé saisit le type, les dates, le motif et éventuellement un justificatif.
2. Le système calcule `NbJours` en jours ouvrés (RG-01).
3. Le système affiche en direct le solde restant projeté.
4. À la soumission, le système enchaîne les contrôles :
   - RG-07 dates non antérieures ;
   - RG-03 absence de chevauchement ;
   - RG-02 solde suffisant ;
   - RG-05 couverture du service suffisante ;
   - RG-04 détermination du valideur (suppléance).
5. Si tous les contrôles passent, la demande passe à « Soumise » et le valideur
   est notifié.

**Scénarios alternatifs :**

| # | Condition | Résultat |
|---|---|---|
| 3a | Solde insuffisant | Refus, message « Solde insuffisant : 3 jours demandés, 1,5 disponible » ; la demande reste en Brouillon |
| 3b | Chevauchement détecté | Refus, message citant la demande en conflit |
| 3c | Couverture insuffisante | Refus, message « 3 absences simultanées sur 5 dans le service, minimum requis 50 % » |
| 3d | Aucun valideur identifiable | Refus technique, alerte aux RH |

---

### UC-04 — Annuler une demande

**Acteur :** Employé
**Précondition :** la demande est en « Brouillon » ou « Soumise »
**Scénario nominal :** l'employé annule ; l'état passe à « Annulée » ; si la
demande était en attente, `JoursEnAttente` est décrémenté et le valideur notifié.
**Exception :** demande déjà validée RH → annulation impossible, message
« Une demande validée ne peut être annulée que par les RH ».

---

### UC-05 — Valider ou refuser au niveau N+1

**Acteur :** Manager, ou son suppléant
**Précondition :** la demande est en « Soumise » et le manager est le valideur désigné

**Scénario nominal :**
1. Le manager ouvre la file de validation : ses demandes en attente, avec
   l'ancienneté de chacune en heures.
2. Il consulte le détail, le solde du demandeur et les absences déjà posées
   dans le service.
3. Il valide avec un commentaire optionnel, ou refuse avec un motif obligatoire.
4. En cas de validation, l'état passe à « Validée N1 » et les RH sont notifiés.
5. En cas de refus, l'état passe à « Refusée », les jours en attente sont
   libérés et l'employé est notifié.

**Exception :** la demande a été annulée entre-temps → le manager voit un message
« Demande annulée » et l'action est bloquée.

---

### UC-06 — Valider ou refuser au niveau RH

**Acteur :** RH
**Précondition :** la demande est en « Validée N1 »
**Scénario nominal :**
1. Les RH contrôlent la cohérence (justificatif présent pour un congé maladie).
2. Validation → état « Validée RH », `JoursPris` incrémenté, `JoursEnAttente`
   décrémenté, notification à l'employé et au manager.
3. Refus → état « Refusée », jours en attente libérés, notification.

---

### UC-07 — Consulter les absences du service

**Acteur :** Manager, RH
**Scénario nominal :** le manager sélectionne un mois ; le système liste, jour
par jour, les employés de son service absents, et signale les jours où la
couverture passe sous le seuil.

---

### UC-08 — Ajuster un solde

**Acteur :** RH
**Précondition :** rôle RH
**Scénario nominal :** les RH modifient `JoursAcquis` avec un motif obligatoire ;
l'opération est journalisée (RG-06 / EF-14).

---

### UC-09 — Paramétrer les règles

**Acteur :** RH / Administrateur fonctionnel
**Scénario nominal :** modification de `CouvertureMinPourcent`, `DelaiRelanceHeures`,
`NbRelancesMax`, `JoursAcquisAnnuelsDefaut`. Prise d'effet immédiate, sans
redéploiement.

---

### UC-10 — Éditer l'état des absences

**Acteur :** RH
**Scénario nominal :** sélection d'un mois → tableau des absences par service,
totaux par type de congé, export.
