codeunit 50100 "Gestion congés"
{
    Access = Public;

    // =================================================================
    //  RG-01 — Calcul en jours ouvrés
    // =================================================================

    /// <summary>
    /// Nombre de jours ouvrés entre deux dates incluses, week-ends et jours
    /// fériés exclus. Chaque demi-journée déclarée retire 0,5.
    /// </summary>
    procedure CalculerJoursOuvres(Debut: Date; Fin: Date; DemiDebut: Boolean; DemiFin: Boolean): Decimal
    var
        Jour: Date;
        Total: Decimal;
    begin
        if (Debut = 0D) or (Fin = 0D) or (Fin < Debut) then
            exit(0);

        Jour := Debut;
        while Jour <= Fin do begin
            if EstJourOuvre(Jour) then
                Total += 1;
            Jour += 1;
        end;

        if Total > 0 then begin
            if DemiDebut then
                Total -= 0.5;
            if DemiFin then
                Total -= 0.5;
            // Une demande d'un seul jour en demi-journée(s) vaut au minimum 0,5.
            if Total < 0.5 then
                Total := 0.5;
        end;

        exit(Total);
    end;

    /// <summary>
    /// Vrai si le jour est ni samedi, ni dimanche, ni férié.
    /// </summary>
    procedure EstJourOuvre(Jour: Date): Boolean
    var
        JourFerie: Record "Jour férié";
    begin
        // Date2DWY(..., 1) MOD 7 : 1 = lundi … 6 = samedi, 0 = dimanche.
        if (Date2DWY(Jour, 1) mod 7) in [0, 6] then
            exit(false);

        if JourFerie.Get(Jour) then
            exit(false);

        exit(true);
    end;

    // =================================================================
    //  RG-07 — Antériorité de la date de début
    // =================================================================

    procedure VerifierAnteriorite(var Demande: Record "Demande de congé"; var Message: Text): Boolean
    begin
        if Demande."Date fin" < Demande."Date début" then begin
            Message := DateFinAvantDebutErr;
            exit(false);
        end;

        if Demande."Type congé" = "Type Congé"::Maladie then begin
            if Demande."Date début" < (Today() - 5) then begin
                Message := MaladieTropAncienneErr;
                exit(false);
            end;
        end else begin
            if Demande."Date début" < Today() then begin
                Message := DatePasseeErr;
                exit(false);
            end;
        end;

        exit(true);
    end;

    // =================================================================
    //  RG-03 — Absence de chevauchement
    // =================================================================

    procedure VerifierChevauchement(var Demande: Record "Demande de congé"; var Message: Text): Boolean
    var
        Autre: Record "Demande de congé";
    begin
        Autre.Reset();
        Autre.SetRange("Employee No.", Demande."Employee No.");
        Autre.SetFilter("Date début", '<=%1', Demande."Date fin");
        Autre.SetFilter("Date fin", '>=%1', Demande."Date début");

        if Autre.FindSet() then
            repeat
                if Autre."Entry No." <> Demande."Entry No." then
                    case Autre.Statut of
                        "Statut Demande"::Soumise,
                        "Statut Demande"::ValideeN1,
                        "Statut Demande"::ValideeRH:
                            begin
                                Message := StrSubstNo(ChevauchementErr, Format(Autre."Date début"), Format(Autre."Date fin"));
                                exit(false);
                            end;
                    end;
            until Autre.Next() = 0;

        exit(true);
    end;

    // =================================================================
    //  RG-02 — Solde disponible suffisant
    // =================================================================

    procedure VerifierSolde(var Demande: Record "Demande de congé"; var Message: Text): Boolean
    var
        Solde: Record "Droit à congé";
        Annee: Integer;
        Disponible: Decimal;
    begin
        Annee := Year(Demande."Date début");

        if not TrouverSolde(Demande."Employee No.", Annee, Solde) then begin
            Message := StrSubstNo(SoldeAbsentErr, Annee);
            exit(false);
        end;

        Disponible := Solde.SoldeDisponible();
        if Demande."Nb jours" > Disponible then begin
            Message := StrSubstNo(SoldeInsuffisantErr, Format(Demande."Nb jours"), Format(Disponible));
            exit(false);
        end;

        exit(true);
    end;

    // =================================================================
    //  RG-05 — Couverture minimale du service
    // =================================================================

    procedure VerifierCouverture(var Demande: Record "Demande de congé"; var Message: Text): Boolean
    var
        Employe: Record Employee;
        Parametre: Record "Paramètre congé";
        Jour: Date;
        Effectif: Integer;
        Absents: Integer;
        Taux: Decimal;
    begin
        if not Employe.Get(Demande."Employee No.") then
            exit(true);

        // Sans service renseigné, la règle ne s'applique pas.
        if Employe."Service congés" = '' then
            exit(true);

        Effectif := EffectifService(Employe."Service congés");
        if Effectif <= 1 then
            exit(true);

        Parametre.Charger();

        Jour := Demande."Date début";
        while Jour <= Demande."Date fin" do begin
            if EstJourOuvre(Jour) then begin
                Absents := 1 + AbsentsValides(Employe."Service congés", Jour, Demande."Employee No.");
                Taux := (Effectif - Absents) * 100;
                Taux := Taux / Effectif;
                if Taux < Parametre."Couverture min %" then begin
                    Message := StrSubstNo(CouvertureErr, Format(Jour), Absents, Effectif, Format(Taux), Parametre."Couverture min %");
                    exit(false);
                end;
            end;
            Jour += 1;
        end;

        exit(true);
    end;

    // =================================================================
    //  RG-04 — Suppléance et interdiction d'auto-validation
    // =================================================================

    procedure DeterminerValidateur(var Demande: Record "Demande de congé"; var Message: Text): Boolean
    var
        Employe: Record Employee;
        Manager: Record Employee;
        Suppleant: Record Employee;
        Valideur: Code[20];
    begin
        if not Employe.Get(Demande."Employee No.") then begin
            Message := EmployeInconnuErr;
            exit(false);
        end;

        Valideur := '';
        if Employe."Manager No." <> '' then
            if Manager.Get(Employe."Manager No.") then
                if EstAbsent(Manager."No.", Demande."Date début", Demande."Date fin") then begin
                    if (Employe."Suppléant No." <> '') and Suppleant.Get(Employe."Suppléant No.") then
                        Valideur := Suppleant."No."
                    else
                        Valideur := ''; // pas de suppléant : la demande monte aux RH
                end else
                    Valideur := Manager."No.";

        // Interdiction d'auto-validation : la demande monte aux RH.
        if Valideur = Demande."Employee No." then
            Valideur := '';

        Demande."Validateur N1" := Valideur;
        exit(true);
    end;

    // =================================================================
    //  RG-06 — Transitions autorisées
    // =================================================================

    procedure EstTransitionAutorisee(De: Enum "Statut Demande"; Vers: Enum "Statut Demande"): Boolean
    begin
        case De of
            "Statut Demande"::Brouillon:
                exit(Vers in ["Statut Demande"::Soumise, "Statut Demande"::Annulee]);
            "Statut Demande"::Soumise:
                exit(Vers in ["Statut Demande"::ValideeN1, "Statut Demande"::Refusee, "Statut Demande"::Annulee]);
            "Statut Demande"::ValideeN1:
                exit(Vers in ["Statut Demande"::ValideeRH, "Statut Demande"::Refusee, "Statut Demande"::Annulee]);
            "Statut Demande"::ValideeRH,
            "Statut Demande"::Refusee,
            "Statut Demande"::Annulee:
                exit(false);
        end;
        exit(false);
    end;

    // =================================================================
    //  Soumission — enchaîne RG-07, RG-01, RG-03, RG-02, RG-05, RG-04
    // =================================================================

    procedure Soumettre(var Demande: Record "Demande de congé"; var Message: Text): Boolean
    var
        Solde: Record "Droit à congé";
        Annee: Integer;
    begin
        if not VerifierAnteriorite(Demande, Message) then
            exit(false);

        Demande."Nb jours" := CalculerJoursOuvres(Demande."Date début", Demande."Date fin", Demande."Demi-jour début", Demande."Demi-jour fin");
        if Demande."Nb jours" <= 0 then begin
            Message := AucunJourOuvreErr;
            exit(false);
        end;

        if not VerifierChevauchement(Demande, Message) then
            exit(false);

        if not VerifierSolde(Demande, Message) then
            exit(false);

        if not VerifierCouverture(Demande, Message) then
            exit(false);

        if not DeterminerValidateur(Demande, Message) then
            exit(false);

        Demande.Statut := "Statut Demande"::Soumise;
        if Demande."Entry No." = 0 then
            Demande.Insert()
        else
            Demande.Modify();

        // Réserve les jours après l'écriture du statut : un échec ici laisse
        // une demande Soumise détectable par la synchronisation.
        Annee := Year(Demande."Date début");
        if TrouverSolde(Demande."Employee No.", Annee, Solde) then
            Solde.Reserver(Demande."Nb jours");

        // Journalisation de la soumission (étape 0), comme FLX-01 en mode
        // opérationnel : l'historique doit raconter toute la vie de la demande.
        Historique.Journaliser(Demande."Entry No.", 0, Demande."Employee No.", "Décision"::Soumise, 'Soumission');

        Message := StrSubstNo(SoumissionOkMsg, Format(Demande."Nb jours"));
        exit(true);
    end;

    // =================================================================
    //  Décision — applique une action et ses effets sur le solde
    // =================================================================

    procedure Decider(var Demande: Record "Demande de congé"; Action: Text; Decideur: Code[20]; Commentaire: Text; var Message: Text): Boolean
    var
        Solde: Record "Droit à congé";
        Annee: Integer;
        StatutAvant: Enum "Statut Demande";
        StatutApres: Enum "Statut Demande";
        Decision: Enum "Décision";
        EtapeNo: Integer;
        LibelleAction: Text;
    begin
        StatutAvant := Demande.Statut;
        LibelleAction := Action;

        case Action of
            'ValidationN1':
                begin
                    if not EstValideurN1(Demande, Decideur) then begin
                        Message := PasValideurErr;
                        exit(false);
                    end;
                    StatutApres := "Statut Demande"::ValideeN1;
                    Decision := Decision::Validee;
                    EtapeNo := 1;
                end;
            'RefusN1':
                begin
                    if not EstValideurN1(Demande, Decideur) then begin
                        Message := PasValideurErr;
                        exit(false);
                    end;
                    if Commentaire.TrimEnd() = '' then begin
                        Message := MotifRefusObligatoireErr;
                        exit(false);
                    end;
                    StatutApres := "Statut Demande"::Refusee;
                    Decision := Decision::Refusee;
                    EtapeNo := 1;
                end;
            'ValidationRH':
                begin
                    if not EstRH() then begin
                        Message := PasRHErr;
                        exit(false);
                    end;
                    StatutApres := "Statut Demande"::ValideeRH;
                    Decision := Decision::Validee;
                    EtapeNo := 2;
                end;
            'RefusRH':
                begin
                    if not EstRH() then begin
                        Message := PasRHErr;
                        exit(false);
                    end;
                    if Commentaire.TrimEnd() = '' then begin
                        Message := MotifRefusObligatoireErr;
                        exit(false);
                    end;
                    StatutApres := "Statut Demande"::Refusee;
                    Decision := Decision::Refusee;
                    EtapeNo := 2;
                end;
            'Annulation':
                begin
                    if (Decideur <> Demande."Employee No.") and (not EstRH()) then begin
                        Message := PasDemandeurErr;
                        exit(false);
                    end;
                    StatutApres := "Statut Demande"::Annulee;
                    Decision := Decision::Annulee;
                    EtapeNo := 0;
                end;
            else begin
                Message := StrSubstNo(ActionInconnueErr, Action);
                exit(false);
            end;
        end;

        // Relecture de l'état et garde RG-06.
        Demande.Get(Demande."Entry No.");
        if Demande.Statut <> StatutAvant then begin
            Message := StrSubstNo(ConflitEtatErr, StatutLibelle(Demande.Statut));
            exit(false);
        end;
        if not EstTransitionAutorisee(StatutAvant, StatutApres) then begin
            Message := StrSubstNo(TransitionRefuseeErr, LibelleAction, StatutLibelle(StatutAvant));
            exit(false);
        end;

        // Effets sur le solde, avant l'écriture du statut.
        Annee := Year(Demande."Date début");
        if TrouverSolde(Demande."Employee No.", Annee, Solde) then
            case Action of
                'ValidationRH':
                    Solde.Consommer(Demande."Nb jours");
                'RefusN1',
                'RefusRH':
                    Solde.Liberer(Demande."Nb jours");
                'Annulation':
                    if StatutAvant = "Statut Demande"::Soumise then
                        Solde.Liberer(Demande."Nb jours");
            end;

        Demande.Statut := StatutApres;
        Demande.Commentaire := CopyStr(Commentaire, 1, MaxStrLen(Demande.Commentaire));
        if (Action = 'ValidationN1') or (Action = 'ValidationRH') then
            Demande."Nb relances" := 0;
        Demande.Modify();

        Historique.Journaliser(Demande."Entry No.", EtapeNo, Decideur, Decision, Commentaire);

        Message := StrSubstNo(DecisionOkMsg, StatutLibelle(StatutApres));
        exit(true);
    end;

    /// <summary>
    /// Libellé lisible d'un statut, pour les messages destinés à l'utilisateur.
    /// </summary>
    procedure StatutLibelle(S: Enum "Statut Demande"): Text
    begin
        case S of
            "Statut Demande"::Brouillon:
                exit(LibelleBrouillon);
            "Statut Demande"::Soumise:
                exit(LibelleSoumise);
            "Statut Demande"::ValideeN1:
                exit(LibelleValideeN1);
            "Statut Demande"::ValideeRH:
                exit(LibelleValideeRH);
            "Statut Demande"::Refusee:
                exit(LibelleRefusee);
            "Statut Demande"::Annulee:
                exit(LibelleAnnulee);
        end;
        exit('');
    end;

    // =================================================================
    //  Outils
    // =================================================================

    procedure EstRH(): Boolean
    var
        Utilisateur: Record "Utilisateur congé";
    begin
        Utilisateur.SetRange("User Name", UserId());
        if Utilisateur.FindFirst() then
            exit(Utilisateur.Rôle = "Rôle congé"::RH);
        exit(false);
    end;

    procedure TrouverSolde(EmployeeNo: Code[20]; Annee: Integer; var Solde: Record "Droit à congé"): Boolean
    begin
        Solde.Reset();
        Solde.SetRange("Employee No.", EmployeeNo);
        Solde.SetRange(Année, Annee);
        exit(Solde.FindFirst());
    end;

    procedure EffectifService(Service: Code[20]): Integer
    var
        Employe: Record Employee;
    begin
        Employe.SetRange("Service congés", Service);
        Employe.SetRange("Congés actif", true);
        exit(Employe.Count());
    end;

    procedure AbsentsValides(Service: Code[20]; Jour: Date; EmployeeNo: Code[20]): Integer
    var
        Demande: Record "Demande de congé";
        Employe: Record Employee;
        Nb: Integer;
    begin
        Demande.Reset();
        Demande.SetRange(Statut, "Statut Demande"::ValideeRH);
        Demande.SetFilter("Date début", '<=%1', Jour);
        Demande.SetFilter("Date fin", '>=%1', Jour);

        if Demande.FindSet() then
            repeat
                if (Demande."Employee No." <> EmployeeNo) and Employe.Get(Demande."Employee No.") then
                    if Employe."Service congés" = Service then
                        Nb += 1;
            until Demande.Next() = 0;

        exit(Nb);
    end;

    procedure EstAbsent(EmployeeNo: Code[20]; Debut: Date; Fin: Date): Boolean
    var
        Demande: Record "Demande de congé";
    begin
        Demande.Reset();
        Demande.SetRange("Employee No.", EmployeeNo);
        Demande.SetRange(Statut, "Statut Demande"::ValideeRH);
        Demande.SetFilter("Date début", '<=%1', Fin);
        Demande.SetFilter("Date fin", '>=%1', Debut);
        exit(Demande.FindFirst());
    end;

    /// <summary>
    /// Un validateur N1 est valide s'il est désigné nominativement, ou si
    /// aucun validateur n'est défini et que l'appelant a le rôle RH.
    /// </summary>
    local procedure EstValideurN1(var Demande: Record "Demande de congé"; Decideur: Code[20]): Boolean
    begin
        if Demande."Validateur N1" = '' then
            exit(EstRH());
        exit(Demande."Validateur N1" = Decideur);
    end;

    /// <summary>
    /// Crée les lignes de droits manquantes pour tous les employés actifs.
    /// À lancer une fois par exercice depuis la page des soldes.
    /// </summary>
    procedure InitialiserSoldes(Annee: Integer): Integer
    var
        Employe: Record Employee;
        Solde: Record "Droit à congé";
        Parametre: Record "Paramètre congé";
        Nb: Integer;
    begin
        Parametre.Charger();

        Employe.SetRange("Congés actif", true);
        if Employe.FindSet() then
            repeat
                if not TrouverSolde(Employe."No.", Annee, Solde) then begin
                    Solde.Init();
                    Solde."Employee No." := Employe."No.";
                    Solde.Année := Annee;
                    Solde."Jours acquis" := Parametre."Jours acquis défaut";
                    Solde.Insert();
                    Nb += 1;
                end;
            until Employe.Next() = 0;

        exit(Nb);
    end;

    var
        Historique: Record "Historique validation";

        DatePasseeErr: Label 'La date de début ne peut pas être antérieure à aujourd''hui.';
        MaladieTropAncienneErr: Label 'Un arrêt maladie ne peut être déclaré que jusqu''à 5 jours en arrière.';
        DateFinAvantDebutErr: Label 'La date de fin ne peut pas précéder la date de début.';
        AucunJourOuvreErr: Label 'La période ne contient aucun jour ouvré.';
        ChevauchementErr: Label 'Chevauchement avec une demande du %1 au %2.';
        SoldeAbsentErr: Label 'Aucun droit à congé n''est initialisé pour %1. Contactez les RH.';
        SoldeInsuffisantErr: Label 'Solde insuffisant : %1 jour(s) demandé(s), %2 disponible(s).';
        CouvertureErr: Label 'Le %1, le service compterait %2 absents sur %3 (%4 %), sous le minimum de %5 %.';
        EmployeInconnuErr: Label 'Aucun employé ne correspond à cette demande.';
        MotifRefusObligatoireErr: Label 'Un motif est obligatoire pour refuser une demande.';
        PasValideurErr: Label 'Vous n''êtes pas le validateur désigné de cette demande.';
        PasRHErr: Label 'Cette action est réservée aux ressources humaines.';
        PasDemandeurErr: Label 'Seul le demandeur ou les RH peuvent annuler cette demande.';
        ActionInconnueErr: Label 'Action inconnue : %1.';
        TransitionRefuseeErr: Label 'Action %1 impossible depuis l''état %2.';
        ConflitEtatErr: Label 'La demande a changé d''état entre-temps (état courant : %1). Rechargez la page.';
        SoumissionOkMsg: Label 'Demande soumise : %1 jour(s) réservé(s).';
        DecisionOkMsg: Label 'Décision enregistrée. Nouvel état : %1.';
        LibelleBrouillon: Label 'Brouillon';
        LibelleSoumise: Label 'Soumise';
        LibelleValideeN1: Label 'Validée N1';
        LibelleValideeRH: Label 'Validée RH';
        LibelleRefusee: Label 'Refusée';
        LibelleAnnulee: Label 'Annulée';
}
