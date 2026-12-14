# /powerautomate — Les quatre flux

L'énoncé demande au moins trois flux couvrant trois catégories : approbation,
notification, et planifié ou événementiel. Quatre flux sont livrés, et ils
couvrent les quatre cas.

| # | Flux | Déclencheur | Catégorie | Rôle |
|---|---|---|---|---|
| 1 | `FLX-01 Soumission demande` | Depuis Power Apps | Événementiel | Contrôles RG-01 à RG-05, RG-07, routage RG-04 |
| 2 | `FLX-02 Circuit de validation` | Depuis Power Apps | Approbation | N+1 puis RH, avec suppléance |
| 3 | `FLX-03 Relance et escalade` | Planifié, quotidien 08:00 | Planifié | Relance à 48 h, escalade après 2 relances |
| 4 | `FLX-04 Synchronisation des soldes` | Planifié, quotidien 06:00 | Planifié | Réconciliation avec Business Central |

## Exigences transverses

Chaque flux respecte les mêmes règles de construction :

- **Aucune écriture sans relecture.** Avant toute mise à jour, l'état courant est
  relu : deux validateurs peuvent agir simultanément, et le dernier arrivé ne
  doit pas écraser la décision de l'autre (RG-06).
- **Gestion d'erreur.** Chaque action critique est suivie d'une configuration
  *Exécuter après* sur `a échoué` et `a expiré`, qui journalise l'incident et
  prévient les RH. Aucun flux ne se termine silencieusement en erreur.
- **Idempotence.** Relancer un flux ne doit jamais débiter deux fois un solde :
  les mises à jour de solde sont conditionnées au statut attendu.
- **Traçabilité.** Chaque décision écrit une ligne dans `HistoriqueValidation`.
- **Paramétrage.** Les seuils (48 h, 2 relances, couverture) sont lus dans
  `Parametre`, jamais codés en dur.

## FLX-01 — Soumission d'une demande

```
Déclencheur  : Power Apps (V2)
Entrées      : demandeId

1. Récupérer la demande et l'employé
2. RG-07  dates valides (et justificatif si maladie)
3. RG-01  recalculer NbJours côté serveur
4. RG-03  chercher les demandes actives du demandeur → test d'intervalle
5. RG-02  lire le solde → test du disponible
6. RG-05  pour chaque jour ouvré : compter les absents du service → taux
7. RG-04  déterminer le valideur (manager, suppléant, ou RH)
8. Si un contrôle échoue → retourner { succes: false, message, regle }
9. Sinon :
   - Statut = Soumise, ValideurN1 = valideur, NbJours = recalculé
   - JoursEnAttente += NbJours
   - Écrire HistoriqueValidation (étape 0, décision « Soumise »)
   - Retourner { succes: true }
```

Le flux renvoie un objet au lieu de lever une exception : l'application affiche
le message métier exact (« 3 absences simultanées sur 4 dans le service, minimum
requis 50 % ») plutôt qu'une erreur technique.

## FLX-02 — Circuit de validation

Ce flux ne s'exécute pas tout seul : il est **appelé par l'écran de décision**.
La demande porte une intention (`ValidationN1`, `RefusRH`, `Annulation`…) et le
flux, seul, a le droit d'écrire un statut.

```
Déclencheur : Power Apps (V2)
Entrées      : demandeId, action, appelant, commentaire
Sorties      : { succes, message, demande }

1. Relire la demande par son identifiant
   - introuvable → retourner { succes: false, message: "Demande introuvable" }

2. Vérifier que la transition est autorisée (RG-06) :
   ValidationN1 : Soumise   → Validée N1
   RefusN1      : Soumise   → Refusée
   ValidationRH : Validée N1 → Validée RH
   RefusRH      : Validée N1 → Refusée
   Annulation   : Brouillon ou Soumise → Annulée
   - sinon → retourner { succes: false, message: "Transition non autorisée
     depuis l'état <statut>" }

3. Vérifier que l'appelant a le droit d'agir :
   - N1  : appelant = ValideurN1
   - RH  : Utilisateur[appelant].Role = "RH"
   - Annulation : appelant = Demandeur, ou rôle RH pour une demande Validée N1
   - sinon → { succes: false, message: "Vous n'êtes pas le valideur de cette demande" }

4. Appliquer :
   ValidationN1 → Statut = Validée N1, historiser (étape 1)
   ValidationRH → Statut = Validée RH
                  JoursEnAttente -= NbJours
                  JoursPris     += NbJours
                  historiser (étape 2)
   Refus*       → Statut = Refusée, JoursEnAttente -= NbJours, historiser
   Annulation   → Statut = Annulée, JoursEnAttente -= NbJours si l'état était Soumise
   - le commentaire de refus est obligatoire : sans lui, refus rejeté

5. Retourner { succes: true, message, demande: <ligne relue> }
```

Le flux renvoie l'objet au lieu de lever une exception, exactement comme
`FLX-01` : l'écran affiche « Transition non autorisée depuis l'état Validée RH »
plutôt qu'une erreur technique.

**Pourquoi le connecteur Approbations a été écarté.** Il exige, pour ouvrir le
lien d'approbation, une boîte aux lettres atteignable. Les comptes du jeu de
données sont fictifs (`@demo.local`) et n'en ont pas ; le circuit aurait été
correct sur le papier et intestable en démonstration. La décision est prise dans
l'application et tracée en base, ce qui garde tout le contrôle côté serveur.

**Pourquoi un déclencheur Power Apps et non « lorsqu'une ligne est modifiée ».**
Un déclencheur sur modification se réveillerait aussi quand le flux lui-même
écrit le statut : risque de boucle et de double décrément. Le déclencheur
explicite rend le sens du flux lisible : on entre par une décision, on sort par
un nouvel état.

**Idempotence.** La relecture de l'étape 2 est ce qui protège du double clic et
des deux validateurs simultanés : le second trouve l'état déjà changé et reçoit
un refus propre, sans écraser la première décision. Aucune ligne de solde n'est
débitée deux fois.

## FLX-03 — Relance et escalade

```
Déclencheur : Récurrence, tous les jours à 08:00

1. Lister les demandes au statut Soumise ou Validée N1
2. Pour chacune (Apply to each) :
   a. Ancienneté = maintenant − date de dernière action
   b. Si ancienneté > DelaiRelanceHeures :
      - NbRelances < NbRelancesMax → envoyer une relance, NbRelances += 1
      - sinon → escalader aux RH et marquer « escaladée »
3. Journaliser le nombre de relances envoyées
```

C'est ce flux qui satisfait explicitement l'exigence « conditions, boucles,
variables » : il combine une boucle, un compteur et deux conditions imbriquées.

## FLX-04 — Synchronisation des soldes

```
Déclencheur : Récurrence, tous les jours à 06:00

1. Appeler l'action OData de Business Central : /api/conges/v1.0/droits
2. Pour chaque droit reçu (Apply to each + variable de compteur) :
   a. Chercher la ligne SoldeConge correspondante (Employe + Annee)
   b. Si absente → créer
   c. Si présente et JoursAcquis différent → mettre à jour
3. Recalculer JoursEnAttente à partir des demandes au statut Soumise/Validée N1
4. Écrire un compte rendu (lignes lues, créées, mises à jour, erreurs)
```

En mode démonstration, l'étape 1 est remplacée par une lecture des mêmes données
dans Dataverse : le flux reste exécutable sans ERP, et la bascule se fait sur une
seule action.

## Ordre de construction

`FLX-01` puis `FLX-02` forment le chemin critique de la démonstration ; les
détails d'implémentation (actions, expressions, valeurs de test) sont dans
[`docs/09-guide-de-construction.md`](../docs/09-guide-de-construction.md).

## Fichiers de ce dossier

```
powerautomate/
├── README.md                (ce fichier)
├── specs/                   Définition détaillée de chaque flux
│   ├── FLX-01-soumission.md
│   ├── FLX-02-validation.md
│   ├── FLX-03-relance.md
│   └── FLX-04-synchronisation.md
└── solution/                (créé à l'export, après construction dans le portail)
    └── solution-flux.zip    Solution exportée, importable
```
