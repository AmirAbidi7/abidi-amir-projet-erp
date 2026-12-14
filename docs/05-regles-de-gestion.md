# 05 — Règles de gestion et logique de validation

Les règles ci-dessous constituent le cœur du projet : c'est la « logique de
validation » exigée par l'énoncé. Chacune est implémentée à deux endroits —
Power Fx / Power Automate (mode opérationnel) et AL (mode cible) — et testée sur
des données fictives.

Chaque règle est formulée de façon vérifiable, puis déclinée en cas de test.

---

## RG-01 — Calcul en jours ouvrés

**Énoncé.** Le nombre de jours d'une demande est le nombre de jours compris entre
la date de début et la date de fin incluses, en excluant les samedis, dimanches
et jours fériés du calendrier.

**Formule.**

```
NbJours = Σ  [ j ouvré ]   pour j de DateDebut à DateFin
où j est ouvré  ⇔  jour(j) ∉ {samedi, dimanche}  ∧  j ∉ JourFerie
```

**Demi-journées.** Une demande peut commencer et/ou finir à midi : chaque
demi-journée ainsi déclarée retire 0,5 au total. Une demande d'un seul jour en
demi-journée vaut 0,5.

**Implémentation.**

| Mode | Emplacement |
|---|---|
| Opérationnel | Power Fx (aperçu) et Power Automate (autorité) : énumération des dates, filtre week-end, exclusion des jours fériés |
| Cible | AL, `Codeunit "Gestion congés"` → `CalculerJoursOuvres` |

**Cas de test.**

| # | Données | Attendu |
|---|---|---|
| 01-1 | 2026-03-02 (lundi) → 2026-03-06 (vendredi) | 5 |
| 01-2 | 2026-03-06 (vendredi) → 2026-03-09 (lundi) | 2 |
| 01-3 | 2026-05-01 (férié) → 2026-05-04 | 1 (le 1er exclu, le 2–3 week-end) |
| 01-4 | 2026-03-02 début après-midi → 2026-03-02 fin matin | 0,5 |

---

## RG-02 — Solde disponible suffisant

**Énoncé.** Une demande ne peut être soumise que si le nombre de jours demandés
n'excède pas le solde disponible de l'année de la date de début.

**Formule.**

```
Disponible(employé, année) = JoursAcquis − JoursPris − JoursEnAttente
Soumission autorisée  ⇔  NbJours ≤ Disponible
```

**Cycle du solde.**

| Événement | Effet |
|---|---|
| Soumission | `JoursEnAttente += NbJours` |
| Validation RH | `JoursEnAttente −= NbJours` et `JoursPris += NbJours` |
| Refus (N+1 ou RH) | `JoursEnAttente −= NbJours` |
| Annulation | `JoursEnAttente −= NbJours` |

Le solde en attente existe précisément pour qu'un employé ne puisse pas déposer
trois demandes de 5 jours sur un solde de 6 : chacune passerait le contrôle
isolément, la somme non.

**Implémentation.** Power Fx pour l'aperçu en direct ; flux de soumission et
`Codeunit "Gestion congés"` (`VerifierSolde`) comme autorité.

**Cas de test.**

| # | Solde acquis / pris / attente | Demande | Attendu |
|---|---|---|---|
| 02-1 | 30 / 10 / 0 | 5 | Accepté |
| 02-2 | 30 / 28 / 0 | 3 | Refusé (2 disponibles) |
| 02-3 | 30 / 20 / 5 | 6 | Refusé (5 disponibles) |
| 02-4 | 30 / 20 / 5 | 5 | Accepté, puis attente = 10 |

---

## RG-03 — Absence de chevauchement

**Énoncé.** Un employé ne peut pas avoir deux demandes actives dont les périodes
se recouvrent.

**Formule.** Refus si il existe une demande `d` telle que :

```
d.Demandeur = demande.Demandeur
∧ d.Statut ∈ { Soumise, ValideeN1, ValideeRH }
∧ d.DateDebut ≤ demande.DateFin
∧ demande.DateDebut ≤ d.DateFin
```

**Implémentation.** Flux de soumission : `List rows` filtré sur le demandeur et
les trois statuts actifs, puis test d'intervalle. Les Brouillon et Annulée sont
ignorés — un brouillon n'engage rien.

**Cas de test.**

| # | Demande existante | Nouvelle demande | Attendu |
|---|---|---|---|
| 03-1 | 02/03 → 06/03 validée | 09/03 → 10/03 | Accepté |
| 03-2 | 02/03 → 06/03 soumise | 05/03 → 10/03 | Refusé |
| 03-3 | 02/03 → 06/03 annulée | 05/03 → 10/03 | Accepté |
| 03-4 | 02/03 → 06/03 brouillon | 05/03 → 10/03 | Accepté |

---

## RG-04 — Suppléance et interdiction d'auto-validation

**Énoncé.** Le valideur de premier niveau est le manager de l'employé, sauf
lorsque le manager est lui-même absent sur la période demandée : la validation
est alors déléguée à son suppléant. Si le suppléant est le demandeur lui-même,
ou s'il n'est pas défini, la demande remonte directement aux RH.

**Algorithme.**

```
si demandeur.manager = ∅                        → erreur « Aucun valideur », alerte RH
sinon si demandeur.manager a un congé validé
          couvrant [DateDebut, DateFin]         → valideur = manager.suppléant
sinon                                           → valideur = demandeur.manager

si valideur = demandeur                         → valideur = « RH »
si valideur = ∅                                 → valideur = « RH »
```

**Pourquoi cette règle.** Un manager absent ne peut pas valider ; le laisser
faire bloquerait la demande 48 h puis déclencherait une escalade inutile. Et
sans le garde-fou `valideur ≠ demandeur`, un manager pourrait s'auto-approuver,
ce qui vide le contrôle de tout sens.

**Implémentation.** Flux de soumission (routage), `Codeunit "Gestion congés"`
(`DeterminerValidateur`).

**Cas de test.**

| # | Situation | Attendu |
|---|---|---|
| 04-1 | Manager présent | `ValideurN1` = manager |
| 04-2 | Manager en congé validé sur la période, suppléant défini | `ValideurN1` = suppléant |
| 04-3 | Manager en congé, aucun suppléant | `ValideurN1` = RH |
| 04-4 | Manager demande son propre congé | `ValideurN1` = RH |

---

## RG-05 — Couverture minimale du service

**Énoncé.** Une demande est refusée si, sur au moins un jour ouvré de la période,
elle ferait passer le taux de présence du service sous le seuil paramétré.

**Formule.** Pour chaque jour ouvré `j` de la période :

```
Effectif(service)      = |{ e ∈ Employe : e.Service = s ∧ e.Actif }|
Absents(j)             = |{ e ∈ Employe, e.Service = s : e a une absence
                            validée couvrant j }| + 1   (le demandeur)
Taux(j)                = (Effectif(service) − Absents(j)) / Effectif(service) × 100
Refus  ⇔  ∃ j : Taux(j) < CouvertureMinPourcent
```

**Exemple.** Service de 5 personnes, seuil 50 % (= 2,5 personnes). Deux absences
déjà validées sur un jour donné : la troisième demande ferait tomber le taux à
40 % → refus, en indiquant le jour fautif.

**Pourquoi cette règle.** C'est elle qui transforme l'exercice en problème de
gestion : un congé n'est pas seulement un droit individuel, c'est une ressource
collective. C'est aussi la règle qui exige une vraie agrégation, et non un simple
test de champ.

**Implémentation.** Flux de soumission : pour chaque jour de la période, `List
rows` sur les demandes validées du service, puis calcul. `Codeunit "Gestion
congés"` (`VerifierCouverture`) en mode cible.

**Cas de test.**

| # | Effectif | Absents validés sur le jour | Demande | Seuil | Attendu |
|---|---|---|---|---|---|
| 05-1 | 5 | 1 | +1 (2 absents) | 50 | Accepté (60 %) |
| 05-2 | 5 | 2 | +1 (3 absents) | 50 | Refusé (40 %) |
| 05-3 | 4 | 1 | +1 (2 absents) | 50 | Accepté (50 %) |
| 05-4 | 3 | 1 | +1 (2 absents) | 50 | Refusé (33 %) |
| 05-5 | 5 | 2 sur le mardi seulement | congé du lundi au mercredi | 50 | Refusé, jour cité = mardi |

---

## RG-06 — Transitions d'état autorisées

**Énoncé.** Seules les transitions du tableau ci-dessous sont permises. Toute
autre demande de changement d'état est rejetée.

| De | Vers | Acteur |
|---|---|---|
| Brouillon | Soumise | Employé |
| Brouillon | *(suppression)* | Employé |
| Soumise | Validée N1 | Manager / suppléant |
| Soumise | Refusée | Manager / suppléant |
| Soumise | Annulée | Employé |
| Validée N1 | Validée RH | RH |
| Validée N1 | Refusée | RH |
| Validée N1 | Annulée | RH |
| Validée RH | — | aucune transition (état final) |
| Refusée | — | état final |
| Annulée | — | état final |

**Implémentation.** Power Fx : visibilité et `DisplayMode` des boutons calculés
à partir du statut. Flux : garde en début de branche (`Condition` sur le statut
relu juste avant l'écriture) — indispensable, car deux validateurs peuvent agir
en même temps.

**Cas de test.**

| # | État courant | Action tentée | Attendu |
|---|---|---|---|
| 06-1 | Soumise | Validation RH | Refusé |
| 06-2 | Validée RH | Annulation employé | Refusé |
| 06-3 | Refusée | Validation N+1 | Refusé |
| 06-4 | Validée N1 | Validation RH | Accepté |

---

## RG-07 — Antériorité de la date de début

**Énoncé.** La date de début d'une demande ne peut pas être antérieure à la date
du jour, sauf pour un congé maladie, autorisé jusqu'à 5 jours en arrière et
conditionné à la présence d'un justificatif.

**Formule.**

```
TypeConge = Maladie  →  DateDebut ≥ Aujourd'hui − 5  ∧  Justificatif ≠ ∅
sinon                →  DateDebut ≥ Aujourd'hui
```

**Pourquoi l'exception.** Un arrêt de travail est déclaré après coup, par nature.
Refuser toute date passée rendrait le type « Maladie » inutilisable.

**Cas de test.**

| # | Type | DateDebut | Justificatif | Attendu |
|---|---|---|---|---|
| 07-1 | Annuel | demain | — | Accepté |
| 07-2 | Annuel | hier | — | Refusé |
| 07-3 | Maladie | hier | présent | Accepté |
| 07-4 | Maladie | hier | absent | Refusé |
| 07-5 | Maladie | il y a 10 jours | présent | Refusé |

---

## Récapitulatif des implémentations

| Règle | Power Fx (UI) | Flux (autorité) | AL (cible) |
|---|---|---|---|
| RG-01 | aperçu | vérifié | `CalculerJoursOuvres` |
| RG-02 | aperçu | bloquant | `VerifierSolde` |
| RG-03 | — | bloquant | `VerifierChevauchement` |
| RG-04 | — | routage | `DeterminerValidateur` |
| RG-05 | — | bloquant | `VerifierCouverture` |
| RG-06 | boutons | garde | `EstTransitionAutorisee` |
| RG-07 | validation de saisie | bloquant | `VerifierAnteriorite` |

**Principe directeur :** l'interface prévient, le flux décide, l'ERP fait foi.
Aucune règle n'est appliquée uniquement côté client.
