# ADR-003 — Le validateur N+1 est stocké en texte, pas en relation

- **Statut :** accepté
- **Date :** 2026-12-14

## Contexte

Une demande de congé porte l'adresse du valideur de premier niveau
(`ValideurN1`). Le réflexe serait d'en faire une relation vers la table des
utilisateurs Dataverse.

Or un utilisateur Dataverse doit disposer d'une licence et d'un compte dans le
tenant pour exister. Le projet est démontré avec des **personnes fictives**
(Dupont, Martin, Benali…) qui ne sont pas des comptes du tenant.

## Décision

`ValideurN1` est une colonne texte contenant l'adresse électronique du valideur.
La table `Employe` fournit la correspondance adresse → nom, service et
suppléant.

## Justification

- Aucune licence supplémentaire n'est nécessaire pour la démonstration.
- Le circuit d'approbation repose de toute façon sur des adresses
  électroniques : le connecteur d'approbations de Power Automate notifie une
  adresse, pas un identifiant Dataverse.
- La règle du suppléant (RG-04) manipule des adresses, pas des clés
  étrangères : le texte est le format natif de la donnée.

## Conséquences

- Aucune intégrité référentielle imposée par la base : une adresse erronée n'est
  détectée qu'à l'exécution. Une vérification est donc faite dans le flux de
  soumission (RG-04).
- En production réelle, la colonne deviendrait une relation vers `systemuser`.
  Ce point est assumé et documenté dans le rapport.
