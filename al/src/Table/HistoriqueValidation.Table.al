table 50104 "Historique validation"
{
    Caption = 'Historique validation';
    DataClassification = CustomerContent;

    fields
    {
        field(1; "Entry No."; Integer)
        {
            AutoIncrement = true;
            Caption = 'N°';
        }
        field(2; "Demande Entry No."; Integer)
        {
            Caption = 'Demande';
            TableRelation = "Demande de congé"."Entry No.";
        }
        field(3; Etape; Integer)
        {
            Caption = 'Étape';
        }
        field(4; Décideur; Code[20])
        {
            Caption = 'Décideur';
            TableRelation = Employee."No.";
            DataClassification = EndUserIdentifiableInformation;
        }
        field(5; Décision; Enum "Décision")
        {
            Caption = 'Décision';
        }
        field(6; "Date décision"; DateTime)
        {
            Caption = 'Date de la décision';
        }
        field(7; Commentaire; Text[250])
        {
            Caption = 'Commentaire';
        }
    }

    keys
    {
        key(PK; "Entry No.")
        {
            Clustered = true;
        }
        key(DemandeDate; "Demande Entry No.", "Date décision")
        {
        }
    }

    /// <summary>
    /// Journalise une décision. Écriture en ajout seul : aucune procédure
    /// de modification ou de suppression n'est fournie (ENF-03).
    /// </summary>
    procedure Journaliser(DemandeEntryNo: Integer; EtapeNo: Integer; DecideurNo: Code[20]; Decision: Enum "Décision"; CommentaireTexte: Text)
    begin
        Init();
        "Demande Entry No." := DemandeEntryNo;
        Etape := EtapeNo;
        Décideur := DecideurNo;
        Décision := Decision;
        "Date décision" := CurrentDateTime();
        Commentaire := CopyStr(CommentaireTexte, 1, MaxStrLen(Commentaire));
        Insert();
    end;
}
