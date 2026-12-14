report 50100 "Absences par service et par mois"
{
    UsageCategory = ReportsAndAnalysis;
    ApplicationArea = All;
    Caption = 'Absences par service et par mois';
    PreviewMode = Normal;

    dataset
    {
        dataitem(Demande; "Demande de congé")
        {
            RequestFilterFields = "Date début", "Date fin";
            PrintOnlyIfDetail = true;

            column(Service; Service)
            {
                Caption = 'Service';
            }
            column(Employe; "Employee No.")
            {
                Caption = 'Employé';
            }
            column(Debut; "Date début")
            {
                Caption = 'Du';
            }
            column(Fin; "Date fin")
            {
                Caption = 'Au';
            }
            column(Jours; "Nb jours")
            {
                Caption = 'Jours';
            }
            column(TypeConge; "Type congé")
            {
                Caption = 'Type';
            }
            column(Demandeur; NomDemandeur)
            {
                Caption = 'Nom';
            }

            trigger OnAfterGetRecord()
            var
                Employe: Record Employee;
            begin
                Service := '';
                NomDemandeur := Rec."Employee No.";
                if Employe.Get(Rec."Employee No.") then begin
                    Service := Employe."Service congés";
                    NomDemandeur := Employe."First Name" + ' ' + Employe."Last Name";
                end;
            end;
        }
    }

    trigger OnPreReport()
    begin
        // Seules les absences validées définitivement comptent (EF-15).
        Demande.SetRange(Statut, "Statut Demande"::ValideeRH);
    end;

    var
        Service: Text;
        NomDemandeur: Text;
}
