table 50101 "Demande de congé"
{
    Caption = 'Demande de congé';
    DataClassification = CustomerContent;

    fields
    {
        field(1; "Entry No."; Integer)
        {
            AutoIncrement = true;
            Caption = 'N°';
        }
        field(2; "Employee No."; Code[20])
        {
            Caption = 'Demandeur';
            TableRelation = Employee."No.";
            DataClassification = EndUserIdentifiableInformation;
        }
        field(3; "Type congé"; Enum "Type Congé")
        {
            Caption = 'Type';
        }
        field(4; "Date début"; Date)
        {
            Caption = 'Du';
        }
        field(5; "Date fin"; Date)
        {
            Caption = 'Au';
        }
        field(6; "Nb jours"; Decimal)
        {
            Caption = 'Jours';
            MinValue = 0;
        }
        field(7; Statut; Enum "Statut Demande")
        {
            Caption = 'Statut';
        }
        field(8; Motif; Text[250])
        {
            Caption = 'Motif';
        }
        field(9; "Validateur N1"; Code[20])
        {
            Caption = 'Validateur N1';
            TableRelation = Employee."No.";
            DataClassification = EndUserIdentifiableInformation;
        }
        field(10; Commentaire; Text[250])
        {
            Caption = 'Commentaire';
        }
        field(11; "Demi-jour début"; Boolean)
        {
            Caption = 'Demi-jour au début';
        }
        field(12; "Demi-jour fin"; Boolean)
        {
            Caption = 'Demi-jour à la fin';
        }
        field(13; "Nb relances"; Integer)
        {
            Caption = 'Relances envoyées';
        }
        field(14; "Dernière relance"; DateTime)
        {
            Caption = 'Dernière relance';
        }
    }

    keys
    {
        key(PK; "Entry No.")
        {
            Clustered = true;
        }
        key(Demandeur; "Employee No.", "Date début")
        {
        }
    }

    /// <summary>
    /// Une demande est active dès qu'elle engage des jours :
    /// Soumise, Validée N1 ou Validée RH.
    /// </summary>
    procedure EstActive(): Boolean
    begin
        exit(Statut in ["Statut Demande"::Soumise, "Statut Demande"::ValideeN1, "Statut Demande"::ValideeRH]);
    end;

    /// <summary>
    /// Les états terminaux n'autorisent plus aucune transition (RG-06).
    /// </summary>
    procedure EstTerminale(): Boolean
    begin
        exit(Statut in ["Statut Demande"::ValideeRH, "Statut Demande"::Refusee, "Statut Demande"::Annulee]);
    end;
}
