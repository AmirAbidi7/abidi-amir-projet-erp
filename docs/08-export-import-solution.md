# 08 — Exporter et réimporter la solution

Ce document existe pour une raison simple : **un environnement peut disparaître,
un fichier zip non.** Un essai expire, un environnement est supprimé, et tout ce
qui n'a pas été exporté est perdu — tables, colonnes, données, rôles.

Une solution exportée se réimporte en cinq minutes dans n'importe quel
environnement du même tenant. C'est l'assurance qui rend la question « quel
environnement utiliser » beaucoup moins stressante.

Issue de référence : **#8 — Sécuriser l'environnement et exporter la solution**.

---

## 1. Avant d'exporter : la solution contient-elle tout ?

Une solution ne contient que ce qu'on y a mis. Une table créée depuis l'entrée
**Tables** du menu de gauche (au lieu de **Solutions**) existe dans
l'environnement mais **pas** dans la solution : elle serait absente du zip.

### Vérifier

1. <https://make.powerapps.com> → **Solutions** → ouvrir la solution du projet.
2. La liste des objets doit contenir les 7 tables : `DemandeConge`,
   `SoldeConge`, `Parametre`, `Employe`, `Utilisateur`, `HistoriqueValidation`,
   `JourFerie`.
3. Si une table manque : **Ajouter existant** → **Table** → la cocher →
   **Ajouter**.

> **Bonne nouvelle :** l'erreur est réparable. Une table créée au mauvais endroit
> s'ajoute à la solution après coup, sans perdre ni ses colonnes ni ses données.
> Il n'y a donc jamais besoin de recommencer.

---

## 2. Exporter

1. **Solutions** → sélectionner la solution → **Exporter**.
2. **Publier toutes les personnalisations** (le portail le propose ; accepter).
3. Choisir le type :
   - **Non managée** — pour continuer à modifier dans un autre environnement.
     C'est ce qu'on veut ici.
   - Managée — pour un déploiement figé, non modifiable. Inutile pour le projet.
4. **Exporter** → le fichier `.zip` se télécharge.
5. Le renommer avec la date : `solution-conges-2026-12-14.zip`.
6. Le placer dans `powerapps/solution/` et le commiter.

**Fréquence :** à chaque jalon (M1 → M5), et avant toute manipulation risquée.
Un zip de 200 Ko vaut mieux qu'une soirée perdue.

### Ce qui n'est pas dans la solution

| Élément | Où il vit | Comment le sauver |
|---|---|---|
| Les **données** (lignes) | Dans les tables | Export Excel depuis chaque table, ou jeu de données documenté dans `06-plan-de-recette.md` |
| Les **applications canvas** | Objets séparés | Voir §4 |
| Les **flux** | Objets séparés | Voir §5 |
| Les **rôles de sécurité** | Dans la solution si créés dedans | Vérifier leur présence dans la liste |

Les données ne sont pas critiques ici : le jeu de démonstration est entièrement
documenté et se ressaisit en vingt minutes.

---

## 3. Réimporter dans un autre environnement

1. Se placer dans l'environnement cible (sélecteur en haut à droite).
2. **Solutions** → **Importer une solution**.
3. Sélectionner le `.zip`.
4. Laisser les options par défaut, **Suivant**, **Importer**.
5. Attendre la fin (quelques minutes), puis vérifier la liste des tables.

Si une dépendance manque, le portail le dit **avant** d'importer et nomme
l'objet manquant : c'est un message à lire, pas une erreur à contourner.

---

## 4. Exporter l'application canvas

L'application est un objet distinct de la solution.

1. <https://make.powerapps.com> → **Applications** → la sélectionner.
2. **Exporter le package** (ou *Exporter* → *Package (.zip)*).
3. Cocher **Données de test** seulement si l'on veut un environnement
   autonome — sinon le package reste léger.

Pour le versionnement Git, préférer les **sources décompressées** :
`pac canvas unpack --msapp app.msapp --sources powerapps/source`, qui produit des
fichiers `.fx.yaml` lisibles et comparables. Le `.msapp` binaire reste
impossible à relire dans un diff.

---

## 5. Exporter les flux

1. <https://make.powerautomate.com> → **Mes flux**.
2. Sélectionner les quatre flux → **Exporter** → **Package (.zip)**.
3. Ou, plus propre : les placer dans une **solution** Power Automate, qui
   s'exporte avec le reste.

Les connexions ne s'exportent pas : à la réimportation, chaque flux demande de
recréer ses connexions (Dataverse, Outlook). C'est normal et rapide.

---

## 6. Le test qui compte

Un export non testé n'est pas une sauvegarde, c'est un fichier.

Une fois, une seule, faire l'exercice en entier :

1. Exporter la solution.
2. Créer un environnement de test (ou utiliser le second environnement du
   tenant).
3. Y importer le zip.
4. Vérifier que les 7 tables et leurs colonnes sont là.

Cinq minutes. Après ça, on sait que le filet tient — et on arrête de craindre
l'expiration d'un essai.
