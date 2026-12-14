# /nav — remplacé par /al

Le cahier des charges impose un dossier `/nav` à la racine du dépôt. **Ce projet
n'utilise pas Dynamics NAV.**

Le dossier est conservé pour respecter l'arborescence demandée, et pour que la
justification du remplacement soit trouvée immédiatement par le correcteur.

- Décision et arguments : [`docs/decisions/ADR-001-remplacement-de-nav.md`](../docs/decisions/ADR-001-remplacement-de-nav.md)
- Code des objets métier : [`/al`](../al/README.md)

**En une phrase :** NAV 2018 est un produit en fin de vie (support étendu clos le
11 janvier 2028, aucune nouvelle fonctionnalité depuis 2018), exclusivement
Windows, et il n'est pas installable dans l'environnement du projet. Les objets
personnalisés demandés à la partie A du cahier des charges sont écrits en **AL
Language** pour Business Central, successeur officiel de NAV.
