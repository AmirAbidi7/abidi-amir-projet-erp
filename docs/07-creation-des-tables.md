# 07 — Création des tables complémentaires dans Dataverse

Ce document décrit **où** et **comment** créer les quatre tables qui manquent,
et les cinq colonnes à ajouter aux tables existantes. Il complète
[`04-modele-donnees.md`](04-modele-donnees.md), qui donne la spécification
fonctionnelle ; ici, c'est la manipulation.

Issue de référence : **#7 — Créer les tables complémentaires**.

---

## 1. Le bon endroit : dans la solution, pas dans « Tables »

Deux entrées du portail se ressemblent et ne produisent pas le même résultat :

| Chemin | Ce qui se passe |
|---|---|
| **Solutions** → ta solution → **Nouveau** → **Table** | La table appartient à ta solution ; elle sera exportée avec (issue #8) ✅ |
| **Tables** (menu de gauche) → **Nouvelle table** | La table est créée hors solution, dans la solution par défaut de l'environnement ❌ |

Une table créée hors solution **ne sera pas exportée** avec le reste du projet.
C'est la première erreur à éviter : on la découvre au moment de l'export, quand
il faut tout recommencer.

### Procédure

1. Ouvrir <https://make.powerapps.com>.
2. **Vérifier l'environnement** dans le sélecteur en haut à droite : celui où
   vivent `DemandeConge`, `SoldeConge` et `Parametre`.
3. Menu de gauche → **Solutions**.
4. Ouvrir la solution qui contient les trois tables existantes.
5. **Nouveau** → **Table** → **Table (propriétés avancées)**.
6. Renseigner :
   - **Nom d'affichage** — le nom lisible, avec ses accents (`Employé`).
   - **Nom au pluriel** — c'est lui qui devient le nom de la source de données
     dans Power Apps (`Employés` → `Employes` sans accent de préférence).
   - **Nom de la colonne principale** — voir §3, il diffère selon la table.
7. **Enregistrer**, puis ajouter les colonnes une par une :
   **Colonnes** → **Nouvelle colonne**.

> L'environnement publie les personnalisations automatiquement. Si un
> avertissement « modifications non publiées » apparaît, cliquer
> **Publier toutes les personnalisations**.

---

## 2. Ordre de création

L'ordre n'est pas libre : une relation ne peut pointer que vers une table qui
existe.

```text
1. Employe              (aucune dépendance)
2. JourFerie            (aucune dépendance)
3. Utilisateur          (aucune dépendance)
4. HistoriqueValidation (dépend de DemandeConge, qui existe déjà)
```

### Les noms exacts à saisir

Le **nom au pluriel** devient le nom de la source de données dans Power Apps,
donc le nom utilisé dans toutes les formules. Il doit être saisi sans accent et
sans espace, exactement comme ci-dessous :

| Table | Nom (singulier) | Nom au pluriel = nom Power Fx |
|---|---|---|
| Demande de congé | `DemandeConge` | `DemandesConges` |
| Solde de congé | `SoldeConge` | `SoldesConges` |
| Employé | `Employe` | `Employes` |
| Utilisateur | `Utilisateur` | `Utilisateurs` |
| Paramètre | `Parametre` | `Parametres` |
| Jour férié | `JourFerie` | `JoursFeries` |
| Historique validation | `HistoriqueValidation` | `HistoriquesValidation` |

Si une table existante porte un autre pluriel (« Demandes de congé »), le
corriger maintenant coûte dix secondes ; le corriger après avoir écrit cinq
écrans coûte une heure de remplacement global.

---

## 3. Les quatre tables

### 3.1 `Employe` — le référentiel

**Nom d'affichage :** `Employé` — **Pluriel :** `Employés` — **Colonne principale :** `Email`

| Nom d'affichage | Type | Obligatoire | Remarques |
|---|---|---|---|
| `Email` | Texte | Oui | **Colonne principale.** La renommer à la création — c'est le point de rapprochement avec le compte connecté |
| `Matricule` | Texte | Oui | Identifiant RH |
| `Nom` | Texte | Oui | |
| `Prenom` | Texte | Oui | |
| `Service` | Texte | Oui | **Sans cette colonne, RG-05 n'existe pas** |
| `ManagerEmail` | Texte | Oui | **Sans elle, le circuit n'a pas de destinataire** |
| `SuppleantEmail` | Texte | Non | Délégation RG-04 |
| `DateEntree` | Date | Oui | Ancienneté |
| `Actif` | Oui/Non | Oui | Valeur par défaut : **Oui** |

Aucune relation vers `Utilisateur` n'est nécessaire : le rapprochement se fait
par l'adresse électronique (ADR-003).

**Pourquoi pas de « Email » en type Email ?** Un type Email ajoute une
validation de format ; `@demo.local` n'est pas un domaine public mais reste une
adresse syntaxiquement valide, donc les deux fonctionnent. Le type Texte évite
un piège le jour où un compte de démonstration utilise un domaine réservé.

### 3.2 `JourFerie` — le calendrier

**Nom d'affichage :** `Jour férié` — **Pluriel :** `Jours fériés` — **Colonne principale :** `Libelle`

| Nom d'affichage | Type | Obligatoire | Remarques |
|---|---|---|---|
| `Libelle` | Texte | Oui | **Colonne principale** — Dataverse impose une colonne principale de type texte, elle ne peut pas être la date |
| `Date` | Date | Oui | La date réellement utilisée par RG-01 |

**Écart assumé avec `04-modele-donnees.md` :** le modèle désignait `Date` comme
colonne principale. Dataverse ne le permet pas. La conséquence est nulle côté
application : les formules lisent `Date`, jamais la colonne principale.

Optionnel mais recommandé : créer une **clé secondaire** sur `Date`
(*Clés* → **Nouvelle clé**) pour interdire deux fois le même jour férié.

> Si le portail refuse le nom `Date` (collision avec un nom réservé), utiliser
> `DateFerie` et remplacer `Date` par `DateFerie` dans les deux formules de
> `powerapps/screens/02-nouvelle-demande.md` (`LookUp(colFeries, Date = Value)`).

### 3.3 `Utilisateur` — les habilitations

**Nom d'affichage :** `Utilisateur` — **Pluriel :** `Utilisateurs` — **Colonne principale :** `Email`

| Nom d'affichage | Type | Obligatoire | Remarques |
|---|---|---|---|
| `Email` | Texte | Oui | **Colonne principale.** Doit correspondre à `User().Email` |
| `Role` | Choix | Oui | Options : `Employe`, `Manager`, `RH` |
| `UserDataverseId` | Texte | Non | Correspondance avec `systemuser`, utile seulement en production |

### 3.4 `HistoriqueValidation` — le journal

**Nom d'affichage :** `Historique validation` — **Pluriel :** `HistoriquesValidation` — **Colonne principale :** laisser celle proposée (`Nom`), elle n'est pas utilisée

| Nom d'affichage | Type | Obligatoire | Remarques |
|---|---|---|---|
| `DemandeCongeId` | Recherche → `DemandeConge` | Oui | Voir la manipulation ci-dessous |
| `Etape` | Nombre entier | Oui | `1` = N+1, `2` = RH, `0` = annulation |
| `Decideur` | Texte | Oui | Adresse de celui qui a décidé |
| `Decision` | Choix | Oui | Options : `Validee`, `Refusee`, `Annulee`, `Relance`, `Erreur` |
| `DateDecision` | Date et heure | Oui | Valeur par défaut : **Date et heure actuelles** |
| `Commentaire` | Texte multiligne | Non | Obligatoire en pratique pour un refus |

**Créer la relation :**

1. Dans `HistoriqueValidation` → **Relations** → **Nouvelle relation**.
2. **Plusieurs à un**.
3. Table associée : `DemandeConge`.
4. Le champ de recherche est créé automatiquement sous le nom de la table.
   **Le renommer en `DemandeCongeId`** — c'est le nom utilisé par les formules
   Power Fx de `03-mes-demandes.md`.

---

## 4. Les cinq colonnes à ajouter aux tables existantes

Ouvrir la table → **Colonnes** → **Nouvelle colonne**.

| Table | Colonne | Type | Détail |
|---|---|---|---|
| `DemandeConge` | `DemiDebut` | Oui/Non | Valeur par défaut : Non. Première journée à midi |
| `DemandeConge` | `DemiFin` | Oui/Non | Valeur par défaut : Non. Dernière journée à midi |
| `DemandeConge` | `NbRelances` | Nombre entier | Valeur par défaut : `0` |
| `DemandeConge` | `DerniereRelance` | Date et heure | Facultatif, format date et heure |
| `SoldeConge` | `MotifAjustement` | Texte multiligne | Facultatif en base, obligatoire à la saisie |

Sans `NbRelances` et `DerniereRelance`, `FLX-03` renvoie une relance **chaque jour**
après la 48ᵉ heure. Sans `DemiDebut` et `DemiFin`, l'aperçu de l'écran compte
4,5 jours et le flux en écrit 5. Sans la troisième, un ajustement de solde est possible mais
inexplicable six mois plus tard (EF-11).

---

## 5. Vérifications après création

À faire tout de suite, avant de toucher à Power Apps Studio.

### 5.1 Les valeurs des choix

Ouvrir la colonne `Statut` de `DemandeConge` → **Choix**. Le portail affiche la
valeur numérique de chaque option. Elle doit être :

| Option | Valeur attendue |
|---|---|
| `Brouillon` | 1 |
| `Soumise` | 2 |
| `ValideeN1` | 3 |
| `ValideeRH` | 4 |
| `Refusee` | 5 |
| `Annulee` | 6 |

**Pourquoi c'est critique :** les filtres OData de `FLX-01` et `FLX-03`
comparent des entiers (`new_statut eq 2`). Si l'ordre diffère, les flux
sélectionnent les mauvaises demandes — et le symptôme est silencieux : aucune
erreur, juste une file vide ou une relance envoyée au mauvais moment.

Si les valeurs diffèrent, deux options : les corriger dans le portail, ou
adapter les trois filtres OData des spécifications de flux.

### 5.2 Les noms au pluriel

Les formules Power Fx utilisent `DemandesConges`, `SoldesConges`, `Employes`,
`Utilisateurs`, `Parametres`, `JoursFeries`, `HistoriquesValidation`. Ces noms
sont les **noms au pluriel** des tables.

Relever les pluriels réels dans *Tables* et, s'ils diffèrent, faire un
remplacement global dans `powerapps/` — c'est mécanique, mais il faut le faire
une fois, partout.

### 5.3 Le jeu de données

Saisir les 9 employés et les soldes de `06-plan-de-recette.md` §1. Sans
`Employe.Service` renseigné, RG-05 ne peut rien calculer : les neuf lignes
sont nécessaires, pas seulement celles des comptes de démonstration.

### 5.4 Le retour dans Power Apps

Studio → **Données** → **Ajouter des données** → cocher les quatre nouvelles
tables. Si une table n'apparaît pas, actualiser la page : le volet garde un
cache de la liste des tables.

---

## 6. Les cinq pièges, dans l'ordre où ils arrivent

1. **Table créée hors solution.** Découvert à l'export, quand il est trop tard.
2. **Colonne principale oubliée.** `Employe` sans `Email` en colonne principale
   se rapproche par un identifiant technique, et `LookUp(Employes, Email = ...)`
   ne trouve rien.
3. **Choix dans le désordre.** Les flux filtrent sur des entiers ; aucune erreur
   ne le signale.
4. **Champ de recherche non renommé.** Dataverse le nomme `DemandeConge` ; les
   formules attendent `DemandeCongeId`. L'écran de détail affiche alors un
   historique vide, sans message.
5. **Oubli de « Publier ».** La table existe dans le portail, pas encore dans
   l'exécution ; Power Apps ne la voit pas.
