# 10 — Guide utilisateur

Application **CongesAbidi** — gestion des demandes de congé.
Ce guide s'adresse aux employés, managers et RH qui utilisent l'application
au quotidien. Il ne décrit ni la construction ni l'administration de
l'environnement (voir [`09-guide-de-construction.md`](09-guide-de-construction.md)
et [`07-creation-des-tables.md`](07-creation-des-tables.md)).

---

## 1. Se repérer dans l'application

L'écran d'accueil (**Mes congés**) affiche votre nom et votre rôle, votre
solde disponible pour l'exercice en cours, et vos demandes en cours.

| Votre rôle | Boutons visibles |
|---|---|
| Employé | Nouvelle demande, Mes demandes |
| Manager | + À valider |
| RH | + À valider, Soldes |

> **Démonstration.** Si un bandeau jaune « MODE DÉMONSTRATION » est visible
> en haut de l'écran, vous agissez avec un compte de démonstration
> (`@demo.local`). Le sélecteur permet de changer de compte ; le bandeau
> disparaît en revenant au « Compte réel ».

## 2. Déposer une demande

1. **Nouvelle demande**. Choisir le type de congé : Annuel, Maladie,
   Sans solde ou Récupération.
2. Dates de **début** et de **fin** (incluses). Cocher « Demi-journée au
   début / à la fin » si la absence commence ou se termine à midi.
3. **Motif** (obligatoire). Pour un congé **Maladie**, joindre le
   justificatif (un fichier).
4. Vérifier l'aperçu : le nombre de jours ouvrés et le reste de solde après
   demande s'affichent en direct. Les samedis, dimanches et jours fériés ne
   sont pas comptés.
5. **Soumettre**. Le bouton n'est actif que si la demande est complète et
   dans les droits disponibles.

Si le serveur refuse la demande, le message indique la règle concernée et
les nombres en jeu, par exemple : solde insuffisant (« X jour(s)
demandé(s), Y disponible(s) »), chevauchement avec une demande existante,
couverture du service insuffisante un jour donné, ou date dans le passé.

**À savoir :** un congé annuel ne peut pas commencer dans le passé ; un
arrêt maladie peut être déclaré jusqu'à 5 jours en arrière, justificatif à
l'appui.

## 3. Suivre ses demandes

**Mes demandes** liste toutes vos demandes, filtrables par statut.
Cliquer sur une demande affiche le détail et l'historique complet des
décisions (qui a validé ou refusé, quand, avec quel commentaire).

| Statut affiché | Signification |
|---|---|
| Brouillon | Non soumise — modifiable ou annulable |
| En attente du manager | Soumise, niveau 1 en cours |
| En attente des RH | Validée par le manager, niveau 2 en cours |
| Validée | Validée définitivement, jours décomptés du solde |
| Refusée | Refusée, avec le commentaire du validateur |
| Annulée | Annulée par vous-même |

## 4. Annuler une demande

Dans **Mes demandes**, sélectionner une demande **Brouillon** ou **En
attente du manager**, puis **Annuler** et confirmer. Les jours réservés sont
restitués au solde. Une demande déjà validée ne peut plus être annulée ici :
contacter les RH.

## 5. Valider ou refuser (Manager et RH)

**À valider** montre la file du niveau courant : le manager voit uniquement
les demandes dont il est le validateur désigné ; les RH voient les demandes
validées par le manager (ainsi que celles arrivées directement aux RH parce
que le demandeur n'a pas de manager).

Sélectionner une demande : le solde du demandeur et la période s'affichent.
Saisir un **commentaire** — il est **obligatoire pour un refus** — puis
**Valider** ou **Refuser**.

Le circuit est strictement séquentiel : le niveau RH ne peut pas valider une
demande avant le niveau manager. Si le manager est absent sur la période,
la demande part automatiquement à son suppléant déclaré ; sans suppléant,
elle monte aux RH. Personne ne peut valider sa propre demande.

## 6. Soldes (RH uniquement)

**Soldes** liste, pour l'exercice choisi, les droits acquis, pris, en
attente et disponibles de chaque employé actif ; un employé sans ligne de
droit est signalé en en-tête.

Pour ajuster les droits d'un employé : sélectionner sa ligne, saisir le
nouveau nombre de jours acquis et un **motif** (obligatoire), puis confirmer.
L'ajustement ne peut pas passer sous les jours déjà pris ou réservés — le
bouton reste désactivé dans ce cas. Seuls les jours *acquis* se modifient
ici ; les jours pris et en attente sont pilotés par le circuit de
validation.

## 7. Délais et relances

Une demande sans décision est relancée automatiquement après le délai
configuré (48 h par défaut) : le validateur reçoit une relance, au maximum
le nombre configuré (2), puis la demande est escaladée aux RH. Chaque
relance est tracée dans l'historique de la demande.

## 8. En cas de problème

| Symptôme | Cause probable |
|---|---|
| « Aucun droit initialisé » sur l'accueil | Votre ligne de solde pour l'exercice n'existe pas : contacter les RH (écran Soldes) |
| Bouton **Soumettre** grisé | Demande incomplète, jours demandés > solde disponible, ou justificatif manquant (maladie) |
| Demande refusée alors que le solde suffit | Règle de couverture du service ou chevauchement : le message cite le jour ou la demande en conflit |
| Un bouton Manager/RH absent | Normal si votre rôle sur le compte actif n'est pas Manager/RH (vérifier le badge de rôle) |
| Solde qui ne colle pas avec les demandes | Écart rare : les RH peuvent lancer la synchronisation quotidienne, qui recalcule le réservé depuis les demandes en cours |
