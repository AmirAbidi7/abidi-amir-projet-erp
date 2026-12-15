# FLX-01 — Soumission d'une demande

**Catégorie :** événementiel (déclenché par l'application).
**Issue :** #15.
**Rôle :** appliquer côté serveur les règles RG-01 à RG-05 et RG-07, déterminer
le valideur (RG-04), réserver les jours.

---

## 1. Contrat

| Élément | Valeur |
|---|---|
| Nom | `FLX-01 Soumission` |
| Déclencheur | Power Apps (V2) |
| Entrée | `demandeId` (texte, GUID) |
| Sortie | Objet `{ succes: boolean, message: string, regle: string }` |
| Appel | `'FLX-01 Soumission'.Run(locDemande.DemandeCongeId)` |

Le flux ne lève jamais d'exception métier : il renvoie un objet. L'application
affiche `message` tel quel, et `regle` sert au diagnostic (`RG-02`) sans être
montré à l'utilisateur final.

## 2. Déroulé

| # | Action | Type | Si échec |
|---|---|---|---|
| 1 | Initialiser `varSucces = false`, `varMessage = ""`, `varRegle = ""` | Compose | — |
| 2 | **Obtenir une ligne** `DemandeConge` par `demandeId` | Dataverse | Terminer `{ succes: false, message: "Demande introuvable" }` |
| 3 | **Obtenir une ligne** `Employe` où `Email = demande.Demandeur` | Dataverse | `{ false, "Aucun employé pour cette adresse" , "DONNEES" }` |
| 4 | **RG-07** vérifier les dates | Condition | Voir §3.1 |
| 5 | **RG-01** recalculer `NbJours` | Compose | — |
| 6 | **RG-03** demandes actives chevauchantes | Liste + filtre | Voir §3.2 |
| 7 | **RG-02** solde disponible | Liste + condition | Voir §3.3 |
| 8 | **RG-05** couverture du service | Boucle sur les jours | Voir §3.4 |
| 9 | **RG-04** déterminer le valideur | Compose | Voir §3.5 |
| 10 | Mettre à jour la demande : `Statut = Soumise`, `ValideurN1`, `NbJours` | Dataverse | Gérer l'erreur (§4) |
| 11 | Mettre à jour le solde : `JoursEnAttente += NbJours` | Dataverse | Compenser (voir §5) |
| 12 | Écrire `HistoriqueValidation` (étape 0, décision « Soumise ») | Dataverse | Non bloquant : journaliser |
| 13 | Retourner `{ succes: true, message: "Demande soumise", regle: "" }` | Réponse | — |

L'ordre des contrôles n'est pas arbitraire : du moins coûteux au plus coûteux, et
du plus évident au plus subtil. RG-07 ne lit rien, RG-05 coûte une boucle sur
les jours. Un message « date passée » vaut mieux qu'un message « couverture
insuffisante » quand les deux sont faux.

## 3. Expressions des contrôles

Les noms logiques ci-dessous supposent le préfixe d'éditeur `crdd2_`. Adapter si le
préfixe diffère : *Tables* → nom logique, dans Power Apps.

### 3.1 RG-07 — antériorité de la date de début

```text
Condition « DatesValides » :

  si TypeConge ≠ "Maladie"
     alors DateDebut ≥ startOfDay(utcNow())
     sinon DateDebut ≥ addDays(startOfDay(utcNow()), -5)
           et Justificatif n'est pas vide
```

```text
// Expression de la condition
and(
  or(
    not(equals(triggerBody()?['TypeConge']?['Value'], 'Maladie')),
    greaterOrEquals(
      outputs('Obtenir_demande')?['body']?['crdd2_datedebut'],
      startOfDay(utcNow())
    )
  ),
  ...
)
```

Plus lisible en deux conditions successives : « type maladie ? » puis, dans
chaque branche, le test de date. Le justificatif se contrôle sur la colonne de
fichier : `not(empty(outputs('Obtenir_demande')?['body']?['crdd2_justificatif']))`.

En cas d'échec :

| Cas | Message |
|---|---|
| Annuel, date passée | « La date de début ne peut pas être antérieure à aujourd'hui. » |
| Maladie, plus de 5 jours | « Un arrêt maladie ne peut être déclaré que jusqu'à 5 jours en arrière. » |
| Maladie sans justificatif | « Un justificatif est obligatoire pour un congé maladie. » |

### 3.2 RG-03 — chevauchement

```text
// Lister les demandes actives du demandeur
Filtre OData :
  crdd2_demandeur eq '<demandeur>'
  and (crdd2_statut eq 2 or crdd2_statut eq 3 or crdd2_statut eq 4)
```

Les valeurs numériques correspondent à l'ordre des options du choix `Statut` :
`Brouillon = 1, Soumise = 2, ValideeN1 = 3, ValideeRH = 4, Refusee = 5,
Annulee = 6`. **Vérifier cet ordre dans l'environnement** : un choix créé dans un
ordre différent décale tout le flux.

```text
Conflit = longueur(
  filtrer(tableau, item =>
    item.crdd2_datedebut ≤ DateFin and DateDebut ≤ item.crdd2_datefin
  )
) > 0
```

Si conflit :
« Chevauchement avec une demande du `<date début>` au `<date fin>`
(`<statut>`). Annulez-la ou choisissez d'autres dates. »

Le brouillon et l'annulée sont exclus par construction : un brouillon n'engage
rien (cas 03-3 et 03-4).

### 3.3 RG-02 — solde disponible

```text
Ligne de solde :
  crdd2_employe eq '<demandeur>' and crdd2_annee eq <année de DateDebut>
```

```text
Disponible = JoursAcquis - JoursPris - JoursEnAttente
Refus ⇔ NbJours > Disponible
```

Aucune ligne de solde n'est un refus distinct :

| Situation | Message |
|---|---|
| Aucune ligne | « Aucun droit à congé n'est initialisé pour `<année>`. Contactez les RH. » |
| Insuffisant | « Solde insuffisant : `<NbJours>` jour(s) demandé(s), `<Disponible>` disponible(s). » |

Formater avec `formatNumber(x, '0.0')` et non `string(x)` : sans cela, 7 s'affiche
« 7 » et 7,5 « 7.5 », ce qui déroute dans une interface française.

### 3.4 RG-05 — couverture du service

C'est l'étape la plus lourde : elle justifie une boucle explicite.

```text
1. Effectif      = longueur(filtrer(Employes,
                     crdd2_service eq '<service>' and crdd2_actif))
2. Seuil         = Parametre[CouvertureMinPourcent].Valeur
3. Pour chaque jour j de DateDebut à DateFin :
   a. si j est samedi/dimanche ou jour férié → passer
   b. Absents = longueur(filtrer(DemandesConges,
        crdd2_statut eq 4                                  // Validée RH seulement
        and crdd2_demandeur ≠ '<demandeur>'
        and crdd2_datedebut ≤ j and j ≤ crdd2_datefin
        and crdd2_demandeur dans les emails du service))
   c. Taux = (Effectif - (Absents + 1)) / Effectif * 100
   d. si Taux < Seuil → mémoriser j et sortir
```

```text
// Génération des jours
range(0, addDays(
  outputs('Obtenir_demande')?['body']?['crdd2_datefin'],
  1 - dayOfMonth(...)   // plus simple : voir ci-dessous
))
```

En pratique, générer les jours avec une action **Initialiser une variable** de
type tableau alimentée par un `Until`, ou utiliser :

```text
range(0, int(subtract(
  ticks(outputs('Obtenir_demande')?['body']?['crdd2_datefin']),
  ticks(outputs('Obtenir_demande')?['body']?['crdd2_datedebut'])
)) / 864000000000 + 1)
```

puis `addDays(DateDebut, item())` dans le `For each`. Le filtre week-end et jours
fériés s'applique ensuite, avec la liste `JourFerie` lue une fois **avant** la
boucle (pas un appel par jour).

Message attendu, citant le jour fautif :

> « Le `<jour>` , le service `<service>` compterait `<Absents+1>` absents sur
> `<Effectif>` (`<taux>` %), sous le minimum de `<seuil>` %. »

C'est ce message qui distingue la règle d'un simple controle de champ, et c'est
lui que la démonstration doit montrer.

### 3.5 RG-04 — détermination du valideur

```text
si Employe.ManagerEmail est vide
   → valideur = "RH"                       (et marquer "alerteRH" pour la notification)

sinon si le manager a une demande Validée RH couvrant la période
   → si Employe.SuppleantEmail est vide  → "RH"
     sinon                              → SuppleantEmail
sinon                                   → ManagerEmail

si valideur = Demande.Demandeur         → "RH"
```

Le dernier garde-fou est celui qui empêche l'auto-validation : un manager qui
dépose sa propre demande a `ManagerEmail` renseigné, mais ce manager **est** le
demandeur (ou son suppléant l'est). Sans cette ligne, il validerait son propre
congé (cas 04-4).

Le contrôle « manager absent » lit les demandes `Validée RH` du manager — et non
« Soumise » : une demande en attente ne prouve pas encore une absence.

## 4. Gestion des erreurs techniques

Chaque action Dataverse d'écriture est suivie d'une configuration
**Exécuter après → a échoué / a expiré** :

1. Écrire une ligne `HistoriqueValidation` avec `Decision = "Erreur"` et le
   message d'erreur tronqué à 1 000 caractères.
2. Retourner `{ succes: false, message: "Erreur technique lors de la soumission.
   Les RH ont été prévenus." , regle: "TECHNIQUE" }`.
3. Envoyer un courriel au groupe RH avec l'identifiant de la demande et
   l'identifiant d'exécution du flux (pour retrouver la trace).

La demande reste alors en `Brouillon` : l'employé peut réessayer, rien n'est
réservé.

## 5. Cohérence entre l'écriture du statut et celle du solde

Deux écritures, un seul effet métier. Si la seconde échoue, la demande est
`Soumise` mais les jours ne sont pas réservés : le solde serait surévalué et
RG-02 laisserait passer une demande de trop.

Deux protections :

1. **Ordre** : statut d'abord, solde ensuite. Un échec du solde est détectable
   (une demande `Soumise` dont les jours ne sont pas en attente) ; l'inverse ne
   l'est pas.
2. **Contre-mesure** : dans la branche d'échec de l'étape 11, remettre
   `Statut = Brouillon` (écriture compensatoire) puis journaliser. Si cette
   compensation échoue aussi, `FLX-04` la détectera à sa passe quotidienne :
   il recalcule `JoursEnAttente` à partir des demandes actives.

## 6. Tests de recette couverts

| Scénario | Ce que le flux doit renvoyer |
|---|---|
| T-01 | `succes: true`, statut Soumise, solde en attente +5 |
| T-05 | `succes: false`, `regle: "RG-02"`, « 2 disponibles » |
| T-06 | `succes: false`, `regle: "RG-02"`, « 5 disponibles » |
| T-07 | `succes: false`, `regle: "RG-03"`, demande en conflit citée |
| T-08 | `succes: true` malgré un brouillon chevauchant |
| T-09 | `succes: false`, `regle: "RG-05"`, jour fautif cité |
| T-10 | `succes: false`, `regle: "RG-05"`, taux 33 % cité |
| T-11 | `succes: false`, `regle: "RG-07"` |
| T-12 | `succes: true` (maladie, hier, justificatif) |
| T-13 | `succes: false`, `regle: "RG-07"` |
| T-14 | `succes: true`, `NbJours = 2` |
| T-15 | `succes: true`, jour férié exclu du total |
| T-16 | `ValideurN1 = sophie.martin` |
| T-17 | `ValideurN1 = karim.benali` |
| T-18 | `ValideurN1 = "RH"` |
| T-26 | `succes: false`, `regle: "TECHNIQUE"`, RH alertées |

## 7. Critères d'acceptation (issue #15)

- [ ] Déclencheur Power Apps renvoyant `{ succes, message, regle }`
- [ ] Les cinq contrôles sont bloquants côté serveur
- [ ] `JoursEnAttente` incrémenté uniquement si tout passe
- [ ] Ligne écrite dans `HistoriqueValidation`
- [ ] Branche d'échec technique configurée (run after)
