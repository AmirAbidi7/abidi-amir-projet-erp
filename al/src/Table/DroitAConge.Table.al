table 50100 "Droit à congé"
{
    Caption = 'Droit à congé';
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
            Caption = 'Employé';
            TableRelation = Employee."No.";
            DataClassification = EndUserIdentifiableInformation;
        }
        field(3; Année; Integer)
        {
            Caption = 'Année';
        }
        field(4; "Jours acquis"; Decimal)
        {
            Caption = 'Jours acquis';
            MinValue = 0;
        }
        field(5; "Jours pris"; Decimal)
        {
            Caption = 'Jours pris';
            MinValue = 0;
        }
        field(6; "Jours en attente"; Decimal)
        {
            Caption = 'Jours en attente';
            MinValue = 0;
        }
        field(7; "Motif ajustement"; Text[250])
        {
            Caption = 'Motif de l''ajustement';
        }
    }

    keys
    {
        key(PK; "Entry No.")
        {
            Clustered = true;
        }
        key(EmployeAnnee; "Employee No.", Année)
        {
            Unique = true;
        }
    }

    /// <summary>
    /// Solde disponible : acquis − pris − en attente (RG-02).
    /// </summary>
    procedure SoldeDisponible(): Decimal
    begin
        exit("Jours acquis" - "Jours pris" - "Jours en attente");
    end;

    /// <summary>
    /// Réserve des jours à la soumission (RG-02, cycle du solde).
    /// </summary>
    procedure Reserver(Jours: Decimal)
    begin
        if Jours <= 0 then
            Error(ReservationInvalideErr, Jours);
        "Jours en attente" += Jours;
        Modify();
    end;

    /// <summary>
    /// Libère une réservation : refus ou annulation.
    /// </summary>
    procedure Liberer(Jours: Decimal)
    begin
        "Jours en attente" -= Jours;
        if "Jours en attente" < 0 then
            "Jours en attente" := 0;
        Modify();
    end;

    /// <summary>
    /// Consomme définitivement : validation RH.
    /// </summary>
    procedure Consommer(Jours: Decimal)
    begin
        "Jours en attente" -= Jours;
        if "Jours en attente" < 0 then
            "Jours en attente" := 0;
        "Jours pris" += Jours;
        Modify();
    end;

    /// <summary>
    /// On ne peut pas ramener les droits sous les jours déjà consommés ou
    /// réservés : le disponible deviendrait négatif sans que rien ne le
    /// signale.
    /// </summary>
    trigger OnValidate()
    begin
        if "Jours acquis" < "Jours pris" + "Jours en attente" then
            Error(DroitsInferieursErr, "Jours acquis", "Jours pris" + "Jours en attente");
    end;

    var
        ReservationInvalideErr: Label 'Impossible de réserver %1 jour(s) : la valeur doit être strictement positive.';
        DroitsInferieursErr: Label 'Les droits acquis (%1) ne peuvent pas être inférieurs aux jours déjà pris ou réservés (%2).';
}
