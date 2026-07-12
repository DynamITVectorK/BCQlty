codeunit 90100 "BQL Legacy Migration Mgt."
{
    procedure CreateBatch(BatchNo: Code[20]; Description: Text[100]; SourceSystem: Text[100]; SourceCompany: Text[100])
    var
        Batch: Record "BQL Legacy Migr. Batch";
    begin
        Batch.Init();
        Batch."No." := BatchNo;
        Batch.Description := Description;
        Batch."Source System" := SourceSystem;
        Batch."Source Company" := SourceCompany;
        Batch.Status := Batch.Status::Open;
        Batch.Insert(true);
    end;

    procedure StageJsonPayload(BatchNo: Code[20]; SourceTableId: Integer; SourceTableName: Text[100]; SourcePrimaryKey: Text[250]; TargetTableId: Integer; TargetTableName: Text[100]; PayloadJson: Text): Integer
    var
        Staging: Record "BQL Legacy Migr. Staging";
        NextEntryNo: Integer;
    begin
        NextEntryNo := GetNextEntryNo(BatchNo);

        Staging.Init();
        Staging."Batch No." := BatchNo;
        Staging."Entry No." := NextEntryNo;
        Staging."Source Table ID" := SourceTableId;
        Staging."Source Table Name" := SourceTableName;
        Staging."Source Primary Key" := SourcePrimaryKey;
        Staging."Target Table ID" := TargetTableId;
        Staging."Target Table Name" := TargetTableName;
        Staging.Status := Staging.Status::New;
        Staging.SetPayload(PayloadJson);
        Staging.Insert(true);

        exit(NextEntryNo);
    end;

    procedure AcceptEntry(var Staging: Record "BQL Legacy Migr. Staging"; ReviewNotes: Text[2048])
    begin
        Staging.Status := Staging.Status::Accepted;
        Staging."Review Notes" := ReviewNotes;
        Staging.Modify(true);
    end;

    procedure RejectEntry(var Staging: Record "BQL Legacy Migr. Staging"; ReviewNotes: Text[2048])
    begin
        Staging.Status := Staging.Status::Rejected;
        Staging."Review Notes" := ReviewNotes;
        Staging.Modify(true);
    end;

    procedure PromoteAccepted(BatchNo: Code[20])
    var
        Staging: Record "BQL Legacy Migr. Staging";
        PayloadJson: Text;
        Promoted: Boolean;
    begin
        Staging.SetRange("Batch No.", BatchNo);
        Staging.SetRange(Status, Staging.Status::Accepted);
        if Staging.FindSet(true) then
            repeat
                PayloadJson := Staging.GetPayload();
                Promoted := false;
                OnPromoteStagingEntry(Staging, PayloadJson, Promoted);
                if Promoted then begin
                    Staging.Status := Staging.Status::Promoted;
                    Staging."Promoted At" := CurrentDateTime();
                    Staging."Promoted By" := CopyStr(UserId(), 1, MaxStrLen(Staging."Promoted By"));
                    Staging.Modify(true);
                end;
            until Staging.Next() = 0;
    end;

    local procedure GetNextEntryNo(BatchNo: Code[20]): Integer
    var
        Staging: Record "BQL Legacy Migr. Staging";
    begin
        Staging.SetRange("Batch No.", BatchNo);
        if Staging.FindLast() then
            exit(Staging."Entry No." + 1);

        exit(1);
    end;

    [IntegrationEvent(false, false)]
    local procedure OnPromoteStagingEntry(var Staging: Record "BQL Legacy Migr. Staging"; PayloadJson: Text; var Promoted: Boolean)
    begin
    end;
}
