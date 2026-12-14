# FLX-02 — Circuit de validation et décision

**Catégorie :** approbation.
**Issue :** #16.
**Rôle :** exécuter la décision d'un valideur, écrire l'historique, ajuster les
soldes — après avoir vérifié que la transition et l'auteur sont légitimes.

---

## 1. Contrat

| Élément | Valeur |
|---|---|
| Nom | `FLX-02 Circuit` |
| Déclencheur | Power Apps (V2) |
| Entrées | `demandeId` (texte), `action` (texte), `appelant` (texte), `commentaire` (texte) |
| Sortie | Objet `{ succes: boolean, message: string, demande: object }` |
| Appel | `'FLX-02 Circuit'.Run(id, "ValidationN1", varEmailActif, txtCommentaire.Text)` |

Actions acceptées :

| `action` | Transition | Auteur autorisé |
|---|---|---|
| `ValidationN1` | Soumise → Validée N1 | `ValideurN1` |
| `RefusN1` | Soumise → Refusée | `ValideurN1` |
| `ValidationRH` | Validée N1 → Validée RH | rôle RH |
| `RefusRH` | Validée N1 → Refusée | rôle RH |
| `Annulation` | Brouillon → Annulée, Soumise → Annulée | demandeur ; RH pour Validée N1 |

Toute autre combinaison est refusée (RG-06).

## 2. Pourquoi ce flux n'est pas déclenché par une modification de ligne

Le réflexe serait un déclencheur « lorsqu'une ligne Dataverse est modifiée » sur
`DemandeConge`. Trois problèmes :

1. **Boucle.** Le flux écrit lui-même le statut ; il se réveillerait donc sur sa
   propre écriture. La parade habituelle — une colonne « verrou » — ajoute une
   donnée technique à un modèle métier.
2. **Auteur inconnu.** Un déclencheur automatique ne sait pas qui a cliqué. Il
   faudrait lire le commentaire ou une colonne « dernier modifié par », ce qui
   n'est pas le demandeur de l'action.
3. **Double exécution.** Deux validateurs simultanés déclencheraient deux
   exécutions concurrentes sur la même ligne, sans point de sérialisation.

Un déclencheur Power Apps rend l'auteur explicite et l'appel unique. La
concurrence reste possible (deux appels quasi simultanés) et c'est l'étape 2 qui
la traite : la relecture de l'état juste avant l'écriture.

## 3. Déroulé

| # | Action | Type |
|---|---|---|
| 1 | Initialiser les variables de retour | Compose |
| 2 | **Obtenir une ligne** `DemandeConge` | Dataverse |
| 3 | Valider `action` contre la liste des cinq valeurs connues | Condition |
| 4 | Vérifier la transition autorisée depuis le statut courant | Condition |
| 5 | Identifier l'appelant et vérifier son droit d'agir | Compose + Condition |
| 6 | Exiger un commentaire si l'action commence par `Refus` | Condition |
| 7 | **Commutateur** sur `action` → mise à jour du statut | Dataverse |
| 8 | Ajuster le solde selon l'action | Dataverse |
| 9 | Écrire `HistoriqueValidation` | Dataverse |
| 10 | Relire la demande et la retourner | Dataverse + Réponse |

L'étape 8 est séparée de l'étape 7 pour la même raison que dans `FLX-01` :
l'ordre des écritures rend l'échec partiel détectable.

## 4. Vérification de l'auteur

Le flux reçoit l'identité de l'appelant dans une quatrième entrée `appelant`.
Sans elle, le flux n'a aucun moyen de savoir qui agit : Power Apps n'envoie que
ce qu'on lui passe.

L'application transmet `varEmailActif`. En production, cette variable vaut
`User().Email`. En démonstration, elle vaut le compte simulé choisi dans
l'application (`@demo.local`) — le flux n'a pas à le savoir : il vérifie
l'appelant contre `ValideurN1` ou la table `Utilisateur` exactement de la même
façon. Le mode démonstration change l'identité présentée, jamais les droits.

| Action | Règle |
|---|---|
| `ValidationN1`, `RefusN1` | `appelant = demande.ValideurN1`, **ou** rôle RH quand `ValideurN1 = "RH"` |
| `ValidationRH`, `RefusRH` | `Utilisateur[appelant].Role = "RH"` |
| `Annulation` | `appelant = demande.Demandeur`, ou rôle RH si statut = Validée N1 |

La seconde clause du niveau 1 n'est pas un raccourci : quand le demandeur n'a
pas de manager (RG-04), le flux a écrit `ValideurN1 = "RH"`. Sans elle, aucune
demande de ce type ne pourrait franchir le niveau 1, et le circuit serait bloqué
sur un état sans issue.

Un refus d'autorisation renvoie :
« Vous n'êtes pas le valideur désigné de cette demande. »

C'est une quatrième barrière, après le masquage du bouton, la vérification à
l'ouverture de l'écran et les rôles Dataverse. La seule qui compte vraiment.

## 5. Matrice de transitions (RG-06)

```text
Soumise     + ValidationN1  → ValideeN1
Soumise     + RefusN1       → Refusee
Soumise     + Annulation    → Annulee
Brouillon   + Annulation    → Annulee
ValideeN1   + ValidationRH  → ValideeRH
ValideeN1   + RefusRH       → Refusee
ValideeN1   + Annulation    → Annulee     (RH uniquement)
tout le reste               → refus
```

Statuts terminaux : `ValideeRH`, `Refusee`, `Annulee`. Aucune action n'en sort.

Message en cas de refus :
« Action `<action>` impossible : la demande est à l'état `<statut>`. »

## 6. Effets sur le solde

| Action | `JoursEnAttente` | `JoursPris` |
|---|---|---|
| `ValidationN1` | inchangé | inchangé |
| `ValidationRH` | `− NbJours` | `+ NbJours` |
| `RefusN1`, `RefusRH` | `− NbJours` | inchangé |
| `Annulation` depuis Soumise | `− NbJours` | inchangé |
| `Annulation` depuis Brouillon | inchangé | inchangé |

Règle d'or : **le solde n'est jamais recalculé depuis zéro, il est ajusté
relativement.** Un recalcul absolu écraserait un ajustement RH fait entre-temps.

Garde-fou avant d'écrire : `JoursEnAttente ≥ NbJours`. Si ce n'est pas le cas, la
demande et le solde ont divergé ; le flux refuse d'écrire et alerte les RH plutôt
que de créer un solde négatif.

## 7. Historique

Une ligne par décision :

| Colonne | Valeur |
|---|---|
| `DemandeCongeId` | identifiant de la demande |
| `Etape` | 1 pour N+1, 2 pour RH, 0 pour une annulation |
| `Decideur` | `appelant` |
| `Decision` | `Validee` ou `Refusee` ou `Annulee` |
| `DateDecision` | `utcNow()` |
| `Commentaire` | commentaire saisi, obligatoire si refus |

L'historique est écrit **après** la mise à jour du statut. Une décision appliquée
sans trace est un incident ; une trace sans décision appliquée serait un
mensonge. Le choix est assumé et la branche d'échec compense en revenant au
statut précédent.

## 8. Notifications

| Événement | Destinataire | Contenu |
|---|---|---|
| Validation N1 | RH | « Demande de `<nom>` validée par `<manager>`, à traiter. » |
| Validation RH | Demandeur + manager | « Congé validé du `<début>` au `<fin>` (`<n>` jours). » |
| Refus | Demandeur | « Demande refusée par `<décideur>` : `<motif>`. » |
| Annulation | `ValideurN1` si la demande était Soumise | « `<nom>` a annulé sa demande. » |

Dans la démonstration, les comptes étant fictifs, ces notifications sont écrites
dans le journal d'exécution plutôt qu'envoyées. Le flux est construit pour
envoyer : une seule action est à reactiver quand une boîte réelle existe.

## 9. Gestion des erreurs

| Étape en échec | Traitement |
|---|---|
| Lecture de la demande | `{ succes: false, "Demande introuvable" }` |
| Mise à jour du statut | Écrire « Erreur », retourner un message technique, alerter RH |
| Mise à jour du solde | Remettre le statut précédent, journaliser, retourner une erreur |
| Écriture de l'historique | Non bloquant : journaliser, l'action reste valide |

## 10. Tests de recette couverts

| Scénario | Attendu |
|---|---|
| T-02 | Sophie valide N1 → `ValideeN1` |
| T-03 | Nadia valide RH → `ValideeRH`, `JoursPris +5`, `JoursEnAttente −5` |
| T-19 | Validation RH sur une demande Soumise → refus |
| T-20 | Annulation d'une demande Soumise → `Annulee`, jours libérés |
| T-21 | Annulation d'une demande Validée RH → refus |
| T-22 | Deux validateurs simultanés → le second reçoit un refus, aucun écrasement |
| T-25 | Refus → `Refusee`, jours libérés |

## 11. Critères d'acceptation (issue #16)

- [ ] Cinq actions acceptées, toute autre refusée
- [ ] Transition vérifiée sur l'état relu (protection contre deux validateurs)
- [ ] Auteur vérifié contre `ValideurN1` ou le rôle RH
- [ ] Décision journalisée avec auteur, date, étape et commentaire
- [ ] Jours libérés en cas de refus, débités et transférés en cas de validation RH
- [ ] Commentaire obligatoire au refus
