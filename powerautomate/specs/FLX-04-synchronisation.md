# FLX-04 — Synchronisation des soldes

**Catégorie :** planifié.
**Issue :** #18.
**Rôle :** garantir que `JoursEnAttente` correspond toujours aux demandes
réellement en cours, et réconcilier les droits avec la source qui les accorde.

---

## 1. Contrat

| Élément | Valeur |
|---|---|
| Nom | `FLX-04 Synchronisation des soldes` |
| Déclencheur | Récurrence, tous les jours à 06:00 |
| Entrée | aucune (source lue à l'exécution) |
| Sortie | Compte rendu : lues, créées, corrigées, mises à jour, erreurs |

## 2. Deux missions distinctes

Le flux fait deux choses qu'il serait tentant de mélanger :

1. **Réconciliation des droits** — `JoursAcquis` vient d'ailleurs (Business
   Central en mode cible). Le flux écrit les évolutions de droits.
2. **Réparation du réservé** — `JoursEnAttente` doit être égal à la somme des
   demandes actives. Le flux le recalcule.

La seconde est indépendante de toute intégration : elle sert même sans ERP, en
corrigeant les divergences laissées par un flux interrompu (`FLX-01` étape 11,
`FLX-02` étape 8).

## 3. Déroulé

```text
1. Lire la source des droits
     - mode cible : action OData de Business Central (/api/conges/v1.0/droits)
     - mode démonstration : lecture des lignes SoldeConge existantes
       (l'étape ne fait alors rien, ce qui permet de tester le reste)

2. Pour chaque droit reçu (Apply to each) :
   a. Chercher SoldeConge où Employe = droit.Email et Annee = droit.Annee
   b. Absente  → créer la ligne (JoursPris et JoursEnAttente à 0)
      Présente → si JoursAcquis diffère, mettre à jour ; sinon ignorer
   c. Incrémenter le compteur correspondant

3. Recalculer le réservé, pour chaque employé et chaque année :
   Attendu = somme(NbJours) des demandes au statut Soumise ou ValideeN1
   Si JoursEnAttente ≠ Attendu → corriger et journaliser l'écart

4. Écrire le compte rendu
```

## 4. Pourquoi `JoursEnAttente` est recalculé absolument

C'est la seule colonne que le flux a le droit de réécrire depuis zéro, et c'est
volontaire : elle est **dérivée**, pas saisie. Sa valeur correcte est entièrement
déterminée par les demandes en cours.

`JoursPris` et `JoursAcquis`, eux, ne sont jamais recalculés : le premier cumule
des décisions passées, le second vient de la source des droits. Les écraser
détruirait l'information.

## 5. Expression du recalcul

```text
// Pour chaque ligne SoldeConge
Filter(
  DemandesConges,
  Demandeur = ligne.Employe
  and Year(DateDebut) = ligne.Annee
  and Statut.Value in ["Soumise", "ValideeN1"]
)
→ sum(NbJours)
```

En OData :

```text
crdd2_demandeur eq '<email>'
and crdd2_statut eq 2 or crdd2_statut eq 3
```

> Attention aux parenthèses : `a eq 1 and b eq 2 or b eq 3` se lit
> `(a et b) ou b`, ce qui ramènerait toutes les demandes `ValideeN1`, tous
> demandeurs confondus. Écrire explicitement
> `crdd2_demandeur eq '<email>' and (crdd2_statut eq 2 or crdd2_statut eq 3)`.

L'année de rattachement est celle de `DateDebut`, pas celle de la soumission :
une demande posée en décembre pour janvier se décompte sur l'exercice suivant.

## 6. Écarts signalés

Chaque correction est journalisée avec le détail :

```
ECART  jean.dupont@demo.local  2026  attendu 5  constate 10  (corrigé)
```

Un écart n'est pas une panne : c'est la trace d'une interruption antérieure. S'il
se reproduit plusieurs jours de suite pour le même employé, c'est un défaut du
flux amont, et la ligne du compte rendu est le point de départ de l'enquête.

## 7. Mode démonstration

En démonstration, l'étape 1 lit Dataverse au lieu de Business Central. Le flux
reste donc exécutable sans ERP : il ne crée rien et ne met rien à jour, mais les
étapes 3 et 4 tournent réellement et le compte rendu est produit.

La bascule vers Business Central tient en une action : remplacer la lecture
Dataverse par un appel HTTP à `/api/erpigl5/conges/v1.0/droits` (page
`DroitsCongeAPI` de [`/al`](../../al/README.md)), en conservant le même format
de sortie (`employeeNo`, `annee`, `joursAcquis`).

## 8. Idempotence

Le flux peut être relancé autant de fois que voulu : il ne fait que rapprocher
des valeurs d'un état calculé. Aucune écriture n'ajoute de jours — les
incréments sont l'affaire de `FLX-01` et `FLX-02`.

## 9. Tests de recette couverts

| Scénario | Manipulation | Attendu |
|---|---|---|
| T-27 | Corriger à la main `JoursEnAttente` d'un employé, lancer le flux | Valeur rétablie, écart journalisé |
| — | Lancer deux fois de suite | Second passage : zéro correction |

## 10. Critères d'acceptation (issue #18)

- [ ] Récupération des droits (Business Central en mode cible, Dataverse en démo)
- [ ] Création des lignes `SoldeConge` manquantes
- [ ] Mise à jour des droits modifiés, sans toucher à `JoursPris`
- [ ] Recalcul de `JoursEnAttente` depuis les demandes actives
- [ ] Compte rendu : lues, créées, corrigées, mises à jour, erreurs
