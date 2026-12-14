# 03 — Processus métier (BPMN)

## 1. Vue d'ensemble

Le processus se lit en quatre couloirs : **Employé**, **Système**, **Manager**
et **RH**. Les points de décision correspondent exactement aux règles de gestion
décrites dans [`05-regles-de-gestion.md`](05-regles-de-gestion.md).

```mermaid
flowchart TD
    subgraph L1["Employé"]
        A1["Saisir la demande"] --> A2["Soumettre"]
        A3["Corriger la demande"]
        A4["Lire la notification"]
        A5["Annuler la demande"]
    end

    subgraph L2["Système"]
        S1{"RG-07 dates valides ?"}
        S2{"RG-03 chevauchement ?"}
        S3{"RG-02 solde suffisant ?"}
        S4{"RG-05 couverture du service ?"}
        S5["Déterminer le valideur (RG-04)"]
        S6["État = Soumise"]
        S7["Notifier le valideur"]
        S8["État = Validée N1"]
        S9["Notifier les RH"]
        S10["État = Validée RH"]
        S11["Débiter JoursPris"]
        S12["État = Refusée"]
        S13["Libérer JoursEnAttente"]
        S14["Notifier le demandeur"]
    end

    subgraph L3["Manager ou suppléant"]
        M1["Ouvrir la file de validation"]
        M2{"Décision N+1"}
        M3["Refuser avec motif"]
        M4["Valider avec commentaire"]
    end

    subgraph L4["RH"]
        R1{"Décision RH"}
        R2["Refuser avec motif"]
        R3["Valider"]
    end

    A2 --> S1
    S1 -->|Non| X1["Message d'erreur RG-07"]
    X1 --> A3
    S1 -->|Oui| S2
    S2 -->|Chevauchement| X2["Message d'erreur RG-03"]
    X2 --> A3
    S2 -->|Aucun| S3
    S3 -->|Insuffisant| X3["Message d'erreur RG-02"]
    X3 --> A3
    S3 -->|Suffisant| S4
    S4 -->|Insuffisant| X4["Message d'erreur RG-05"]
    X4 --> A3
    S4 -->|Suffisant| S5
    S5 --> S6
    S6 --> S7
    S7 --> M1
    M1 --> M2
    M2 -->|Refus| M3
    M2 -->|Validation| M4
    M3 --> S12
    M4 --> S8
    S12 --> S13
    S13 --> S14
    A4 --> A5
    S8 --> S9
    S9 --> R1
    R1 -->|Refus| R2
    R1 -->|Validation| R3
    R2 --> S12
    R3 --> S10
    S10 --> S11
    S11 --> S14
    S14 --> A4
    A5 -->|Demande en attente| S13
```

## 2. Cycle de vie d'une demande

```mermaid
stateDiagram-v2
    state "Brouillon" as DRAFT
    state "Soumise" as SUB
    state "Validée N1" as VN1
    state "Validée RH" as VRH
    state "Refusée" as REF
    state "Annulée" as CAN

    [*] --> DRAFT
    DRAFT --> SUB : soumission, contrôles RG-01 à RG-05 et RG-07 satisfaits
    DRAFT --> [*] : abandon
    SUB --> VN1 : validation N+1
    SUB --> REF : refus N+1
    SUB --> CAN : annulation par l'employé
    VN1 --> VRH : validation RH
    VN1 --> REF : refus RH
    VN1 --> CAN : annulation par les RH
    VRH --> [*] : soldes débités
    REF --> [*]
    CAN --> [*]
```

Les transitions autorisées sont formalisées par **RG-06** : toute transition non
représentée ci-dessus est refusée par le système, côté application comme côté flux.

## 3. Délais et relances

```mermaid
sequenceDiagram
    autonumber
    participant E as Employé
    participant S as Système
    participant M as Manager
    participant R as RH

    E->>S: Soumettre la demande
    S->>S: Contrôles RG-01 à RG-05, RG-07
    S->>M: Notification « demande à valider »
    Note over M: 48 h sans décision
    S->>M: Relance n°1
    Note over M: 48 h supplémentaires
    S->>M: Relance n°2 + copie RH
    Note over M: toujours aucune décision
    S->>R: Escalade aux RH
    M->>S: Validation N+1
    S->>R: Notification « à valider »
    R->>S: Validation RH
    S->>S: JoursPris += NbJours, JoursEnAttente -= NbJours
    S->>E: Notification « congé validé »
```

## 4. Points de contrôle (gates)

| Gate | Règle | Où elle est implémentée |
|---|---|---|
| Dates valides | RG-07 | Power Fx (saisie) + flux de soumission + AL |
| Chevauchement | RG-03 | Flux de soumission (requête Dataverse) + AL |
| Solde suffisant | RG-02 | Power Fx (aperçu) + flux de soumission (autorité) + AL |
| Couverture du service | RG-05 | Flux de soumission (calcul) + AL |
| Détermination du valideur | RG-04 | Flux de soumission (routage) + AL |
| Transitions d'état | RG-06 | Power Fx (boutons conditionnels) + flux (garde) |
