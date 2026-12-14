# ADR-002 — Dataverse comme source de données du cycle de vie des demandes

- **Statut :** accepté
- **Date :** 2026-12-14

## Contexte

Le processus de congés comporte deux natures de données très différentes :

1. **Données de référence et de calcul** — employés, services, droits acquis,
   jours pris, jours fériés. Elles appartiennent à l'ERP.
2. **Données de processus** — une demande, ses pièces jointes, son historique de
   validation, son état courant. Elles changent souvent, sont saisies depuis un
   mobile et doivent être auditées.

Business Central n'offre pas de moteur de validation de congés : il n'existe pas
de workflow d'approbation natif pour ce cas d'usage. Le reconstruire en AL
reviendrait à réécrire un moteur d'état dans l'ERP.

## Décision

**Dataverse porte le cycle de vie des demandes.** Business Central reste
l'autorité sur les données de référence (employés, droits acquis) dans le mode
cible, via une page d'API OData.

## Justification

- **Sécurité au niveau ligne** native : un employé ne voit que ses demandes, un
  manager celles de son service, sans coder de filtre applicatif.
- **Pièces jointes** (justificatif d'arrêt maladie) gérées par la plateforme.
- **Traçabilité** et historique intégrés (table d'audit).
- **Mobile** : l'application canvas fonctionne sur téléphone et tablette sans
  développement supplémentaire.
- **Découplage** : si l'ERP est indisponible, la saisie des demandes continue ;
  seuls les soldes sont figés.

## Conséquences

- Deux environnements à maintenir, reliés par des flux.
- Les soldes sont répliqués dans `SoldeConge` par un flux planifié : l'application
  ne dépend jamais d'un appel synchrone à l'ERP pour s'afficher.
- Le code AL n'est pas dans le chemin critique de la démonstration.
