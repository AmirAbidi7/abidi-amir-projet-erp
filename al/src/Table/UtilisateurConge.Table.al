table 50105 "Utilisateur congé"
{
    Caption = 'Utilisateur congé';
    DataClassification = EndUserIdentifiableInformation;

    fields
    {
        field(1; "User Name"; Code[50])
        {
            Caption = 'Identifiant Windows';
        }
        field(2; "Employee No."; Code[20])
        {
            Caption = 'Employé';
            TableRelation = Employee."No.";
        }
        field(3; Rôle; Enum "Rôle congé")
        {
            Caption = 'Rôle';
        }
    }

    keys
    {
        key(PK; "User Name")
        {
            Clustered = true;
        }
    }
}
