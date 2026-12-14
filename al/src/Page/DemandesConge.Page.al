page 50101 "Demandes de congé"
{
    PageType = List;
    SourceTable = "Demande de congé";
    UsageCategory = Lists;
    ApplicationArea = All;
    Caption = 'Demandes de congé';
    Editable = false;

    layout
    {
        area(Content)
        {
            group(CommentaireGroupe)
            {
                Caption = 'Décision en cours';
                field(CommentaireSaisi; CommentaireSaisi)
                {
                    ApplicationArea = All;
                    Caption = 'Commentaire';
                    ToolTip = 'Obligatoire pour un refus ; facultatif pour une validation.';
                }
            }
            repeater(Group)
            {
                field("Entry No."; Rec."Entry No.")
                {
                    ApplicationArea = All;
                    Caption = 'N°';
                }
                field("Employee No."; Rec."Employee No.")
                {
                    ApplicationArea = All;
                    Caption = 'Demandeur';
                }
                field("Type congé"; Rec."Type congé")
                {
                    ApplicationArea = All;
                }
                field("Date début"; Rec."Date début")
                {
                    ApplicationArea = All;
                    Caption = 'Du';
                }
                field("Date fin"; Rec."Date fin")
                {
                    ApplicationArea = All;
                    Caption = 'Au';
                }
                field("Nb jours"; Rec."Nb jours")
                {
                    ApplicationArea = All;
                }
                field(Statut; Rec.Statut)
                {
                    ApplicationArea = All;
                }
                field("Validateur N1"; Rec."Validateur N1")
                {
                    ApplicationArea = All;
                    Caption = 'Validateur N1';
                }
                field(Motif; Rec.Motif)
                {
                    ApplicationArea = All;
                }
                field(Commentaire; Rec.Commentaire)
                {
                    ApplicationArea = All;
                    Editable = false;
                }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(SoumettreDemande)
            {
                ApplicationArea = All;
                Caption = 'Soumettre';
                Image = Send;
                ToolTip = 'Applique RG-01 à RG-05 et RG-07, puis réserve les jours.';

                trigger OnAction()
                var
                    Gestion: Codeunit "Gestion congés";
                    MessageTxt: Text;
                begin
                    if Gestion.Soumettre(Rec, MessageTxt) then
                        Message(MessageTxt)
                    else
                        Error(MessageTxt);
                    CurrPage.Update(false);
                end;
            }
            action(ValiderN1)
            {
                ApplicationArea = All;
                Caption = 'Valider (N+1)';
                Image = Approve;

                trigger OnAction()
                begin
                    ExecuterDecision('ValidationN1');
                end;
            }
            action(RefuserN1)
            {
                ApplicationArea = All;
                Caption = 'Refuser (N+1)';
                Image = Reject;

                trigger OnAction()
                begin
                    ExecuterDecision('RefusN1');
                end;
            }
            action(ValiderRH)
            {
                ApplicationArea = All;
                Caption = 'Valider (RH)';
                Image = Approve;

                trigger OnAction()
                begin
                    ExecuterDecision('ValidationRH');
                end;
            }
            action(RefuserRH)
            {
                ApplicationArea = All;
                Caption = 'Refuser (RH)';
                Image = Reject;

                trigger OnAction()
                begin
                    ExecuterDecision('RefusRH');
                end;
            }
            action(AnnulerDemande)
            {
                ApplicationArea = All;
                Caption = 'Annuler';
                Image = Cancel;

                trigger OnAction()
                begin
                    ExecuterDecision('Annulation');
                end;
            }
        }
    }

    /// <summary>
    /// Un seul point d'entrée pour les cinq décisions : l'écran ne décide
    /// jamais du statut, il transmet une action (voir RG-06).
    /// </summary>
    local procedure ExecuterDecision(Action: Text)
    var
        Gestion: Codeunit "Gestion congés";
        Utilisateur: Record "Utilisateur congé";
        Decideur: Code[20];
        MessageTxt: Text;
    begin
        Utilisateur.SetRange("User Name", UserId());
        if Utilisateur.FindFirst() then
            Decideur := Utilisateur."Employee No.";

        if not Confirm(StrSubstNo(ConfirmDecisionMsg, Action, Rec."Entry No."), true) then
            exit;

        if Gestion.Decider(Rec, Action, Decideur, CommentaireSaisi, MessageTxt) then begin
            Message(MessageTxt);
            CommentaireSaisi := '';
        end else
            Error(MessageTxt);

        CurrPage.Update(false);
    end;

    var
        CommentaireSaisi: Text;
        ConfirmDecisionMsg: Label 'Appliquer l''action « %1 » à la demande n° %2 ?';
}
