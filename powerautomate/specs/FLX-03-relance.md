# FLX-03 — Relance et escalade

**Catégorie :** planifié.
**Issue :** #17.
**Rôle :** empêcher qu'une demande dorme indéfiniment dans une file de
validation. C'est le flux qui satisfait explicitement l'exigence « conditions,
boucles et variables ».

---

## 1. Contrat

| Élément | Valeur |
|---|---|
| Nom | `FLX-03 Relance et escalade` |
| Déclencheur | Récurrence, tous les jours à 08:00 (fuseau du site) |
| Entrée | aucune |
| Sortie | Compte rendu d'exécution dans le journal |

## 2. Colonnes nécessaires

Deux colonnes à ajouter à `DemandeConge` :

| Colonne | Type | Défaut | Rôle |
|---|---|---|---|
| `NbRelances` | Nombre entier | 0 | Compteur, remis à 0 à chaque changement de niveau |
| `DerniereRelance` | Date et heure | vide | Horodatage de la dernière relance |

Sans `DerniereRelance`, la relance quotidienne renverrait un message tous les
jours après la 48ᵉ heure, et le compteur atteindrait son maximum en trois jours
au lieu de six. La granularité du compteur doit être le **délai**, pas le jour.

## 3. Déroulé

```text
1. Lire les paramètres (une fois)
     DelaiRelanceHeures, NbRelancesMax

2. Lister les demandes à surveiller
     Statut ∈ { Soumise, ValideeN1 }

3. Initialiser les compteurs
     varRelances = 0, varEscalades = 0, varIgnorees = 0

4. Pour chaque demande (Apply to each) :
   a. Référence = DerniereRelance si renseignée, sinon date de la dernière
      décision dans HistoriqueValidation, sinon Created
   b. Anciennete = heures entre Référence et maintenant
   c. Si Anciennete < DelaiRelanceHeures
        → varIgnorees += 1, passer à la suivante
   d. Si NbRelances < NbRelancesMax
        → envoyer la relance au valideur courant
          NbRelances += 1, DerniereRelance = maintenant
          varRelances += 1
      sinon
        → escalader aux RH, marquer la demande
          varEscalades += 1

5. Journaliser le compte rendu
```

### Le valideur courant

| Statut | Destinataire |
|---|---|
| `Soumise` | `ValideurN1` |
| `ValideeN1` | groupe RH |

La demande peut être passée de `Soumise` à `ValideeN1` entre deux exécutions :
relire le statut **dans la boucle** et non depuis la liste initiale. Sinon la
relance part chez le manager pour une demande que les RH ont déjà reçue.

## 4. Expressions

### Filtre OData de l'étape 2

```text
$filter=crdd2_statut eq 2 or crdd2_statut eq 3
```

(`2 = Soumise`, `3 = ValideeN1` — vérifier l'ordre des options du choix.)

### Ancienneté

```text
div(
  sub(
    ticks(utcNow()),
    ticks(coalesce(
      item()?['crdd2_derniererelance'],
      item()?['createdon']
    ))
  ),
  36000000000
)
```

`36000000000` = nombre de ticks dans une heure (`10 000 000 × 3 600`).

### Condition de relance

```text
and(
  greaterOrEquals(int(outputs('Anciennete')), int(parameters('DelaiRelanceHeures'))),
  less(int(coalesce(item()?['crdd2_nbrelances'], 0)), int(parameters('NbRelancesMax')))
)
```

### Corps du message — relance

> Objet : `[Congés] Relance — demande de <nom> en attente depuis <n> h`
>
> La demande de `<nom>` du `<début>` au `<fin>` (`<x>` jours) attend votre
> décision depuis `<n>` heures.
> `<lien vers l'application>`
> *Relance `<NbRelances+1>` sur `<NbRelancesMax>`.*

### Corps du message — escalade

> Objet : `[Congés] Escalade — demande de <nom> sans décision`
>
> La demande de `<nom>` n'a reçu aucune décision après `<NbRelancesMax>`
> relances. Le valideur était `<valideur>`. Elle est transmise aux RH pour
> arbitrage.

## 5. Pourquoi un compteur et pas un simple délai

Le délai seul ne suffit pas : il faudrait choisir entre relancer tous les jours
indéfiniment (harcèlement) et relancer une seule fois (message perdu dans une
boîte). Le compteur permet une séquence finie : 48 h → relance 1, 96 h → relance
2, 144 h → escalade.

C'est aussi ce qui rend le flux démontrable : on peut modifier `DelaiRelanceHeures`
à 0 dans `Parametre` et voir les trois étapes en trois exécutions manuelles,
sans attendre trois jours. **C'est la manipulation à faire en démonstration.**

## 6. Remise à zéro du compteur

`NbRelances` revient à 0 quand :

- la demande change de niveau (`Soumise` → `ValideeN1`) : le nouveau valideur
  mérite son propre délai ;
- la demande est annulée ou refusée : la colonne n'a plus de sens.

Cette remise à zéro est faite par `FLX-02`, pas par `FLX-03` : c'est le flux qui
change l'état qui sait qu'un cycle recommence. Au même endroit, `FLX-02`
renseigne `DerniereRelance` à `utcNow()` lors d'une validation N1 ou RH :
c'est l'horodatage de référence du nouveau niveau, ce qui évite à `FLX-03`
de relire l'historique pour chaque demande (étape 4a du déroulé).

## 7. Idempotence

Deux protections :

1. `DerniereRelance` avance à chaque envoi : une réexécution dans l'heure ne
   renvoie rien.
2. La condition relit `NbRelances` sur la ligne **relue** au début du tour de
   boucle, pas sur la liste initiale.

Une exécution interrompue au milieu laisse les demandes déjà traitées avec leur
compteur à jour ; la suivante reprend les autres.

## 8. Compte rendu

Écrit dans le journal d'exécution et, si la colonne existe, dans une ligne
`HistoriqueValidation` de décision `Relance` :

```
Relances : 3   Escalades : 1   Ignorées (délai non atteint) : 12
Paramètres : délai 48 h, maximum 2 relances
Durée : 4,2 s
```

Un flux planifié qui ne dit rien est un flux dont personne ne sait s'il tourne.

## 9. Tests de recette couverts

| Scénario | Manipulation | Attendu |
|---|---|---|
| T-23 | Demande Soumise depuis 49 h | Relance 1, `NbRelances = 1` |
| T-24 | `NbRelances = 2` et délai dépassé | Escalade aux RH, aucune relance de plus |

## 10. Critères d'acceptation (issue #17)

- [ ] Boucle sur les demandes en attente
- [ ] Compteur de relances par demande, avec horodatage
- [ ] Seuils lus dans `Parametre`, jamais codés en dur
- [ ] Escalade aux RH au-delà du maximum
- [ ] Compte rendu d'exécution produit
