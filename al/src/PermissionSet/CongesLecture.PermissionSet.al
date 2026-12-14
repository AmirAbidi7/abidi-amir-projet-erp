permissionset 50100 "Congés - Lecture"
{
    Access = Internal;
    Assignable = true;
    Caption = 'Congés - Lecture';

    Permissions =
        tabledata "Droit à congé" = R,
        tabledata "Demande de congé" = R,
        tabledata "Historique validation" = R,
        tabledata "Jour férié" = R,
        tabledata "Paramètre congé" = R,
        tabledata "Utilisateur congé" = R,
        tabledata Employee = R,
        table "Droit à congé" = X,
        table "Demande de congé" = X,
        table "Historique validation" = X,
        table "Utilisateur congé" = X,
        page "Soldes de congés" = X,
        page "Demandes de congé" = X,
        report "Absences par service et par mois" = X;
}
