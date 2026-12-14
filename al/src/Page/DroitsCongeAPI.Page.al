page 50102 "Droits congés API"
{
    PageType = API;
    APIPublisher = 'erpigl5';
    APIGroup = 'conges';
    APIVersion = 'v1.0';
    EntityName = 'droit';
    EntitySetName = 'droits';
    SourceTable = "Droit à congé";
    DelayedInsert = true;
    ODataKeyFields = "Entry No.";
    Caption = 'Droits à congé';

    layout
    {
        area(Content)
        {
            repeater(Group)
            {
                field(entryNo; Rec."Entry No.")
                {
                }
                field(employeeNo; Rec."Employee No.")
                {
                }
                field(annee; Rec.Année)
                {
                }
                field(joursAcquis; Rec."Jours acquis")
                {
                }
                field(joursPris; Rec."Jours pris")
                {
                }
                field(joursEnAttente; Rec."Jours en attente")
                {
                }
            }
        }
    }
}
