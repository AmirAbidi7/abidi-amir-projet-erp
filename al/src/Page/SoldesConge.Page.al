page 50100 "Soldes de congés"
{
    PageType = List;
    SourceTable = "Droit à congé";
    UsageCategory = Lists;
    ApplicationArea = All;
    Caption = 'Soldes de congés';
    Editable = true;

    layout
    {
        area(Content)
        {
            repeater(Group)
            {
                field("Employee No."; Rec."Employee No.")
                {
                    ApplicationArea = All;
                    Caption = 'Employé';
                    ToolTip = 'Employé titulaire du droit.';
                }
                field("Nom employé"; NomEmploye)
                {
                    ApplicationArea = All;
                    Caption = 'Nom';
                }
                field(Année; Rec.Année)
                {
                    ApplicationArea = All;
                }
                field("Jours acquis"; Rec."Jours acquis")
                {
                    ApplicationArea = All;
                    ToolTip = 'Seule colonne modifiable : c''est l''ajustement RH (EF-11).';
                }
                field("Jours pris"; Rec."Jours pris")
                {
                    ApplicationArea = All;
                    Editable = false;
                    ToolTip = 'Débité uniquement par la validation RH.';
                }
                field("Jours en attente"; Rec."Jours en attente")
                {
                    ApplicationArea = All;
                    Editable = false;
                    ToolTip = 'Réservé à la soumission, libéré au refus ou à l''annulation.';
                }
                field(Disponible; Disponible)
                {
                    ApplicationArea = All;
                    Caption = 'Disponible';
                    Editable = false;
                }
                field("Motif ajustement"; Rec."Motif ajustement")
                {
                    ApplicationArea = All;
                    ToolTip = 'Obligatoire en pratique : explique l''écart six mois plus tard.';
                }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(InitialiserExercice)
            {
                ApplicationArea = All;
                Caption = 'Initialiser l''exercice';
                Image = Setup;
                ToolTip = 'Crée les lignes de droits manquantes pour les employés actifs.';

                trigger OnAction()
                var
                    Gestion: Codeunit "Gestion congés";
                    Annee: Integer;
                begin
                    Annee := Year(Today());
                    if not Confirm(StrSubstNo(ConfirmInitMsg, Annee), true) then
                        exit;
                    Message(StrSubstNo(InitOkMsg, Gestion.InitialiserSoldes(Annee)));
                    CurrPage.Update(false);
                end;
            }
        }
    }

    trigger OnAfterGetRecord()
    var
        Employe: Record Employee;
    begin
        Disponible := Rec.SoldeDisponible();
        if Employe.Get(Rec."Employee No.") then
            NomEmploye := Employe."First Name" + ' ' + Employe."Last Name";
    end;

    var
        Disponible: Decimal;
        NomEmploye: Text[100];
        ConfirmInitMsg: Label 'Créer les lignes de droits manquantes pour l''exercice %1 ?';
        InitOkMsg: Label '%1 ligne(s) de droits créées.';
}
