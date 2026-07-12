page 90102 "BQL Legacy Migr. Staging API"
{
    APIGroup = 'legacyMigration';
    APIPublisher = 'bql';
    APIVersion = 'v1.0';
    ApplicationArea = All;
    Caption = 'legacyMigrationStagingEntries';
    DelayedInsert = true;
    EntityName = 'legacyMigrationStagingEntry';
    EntitySetName = 'legacyMigrationStagingEntries';
    PageType = API;
    SourceTable = "BQL Legacy Migr. Staging";

    layout
    {
        area(content)
        {
            repeater(General)
            {
                field(batchNo; Rec."Batch No.") { Caption = 'batchNo'; }
                field(entryNo; Rec."Entry No.") { Caption = 'entryNo'; }
                field(sourceTableId; Rec."Source Table ID") { Caption = 'sourceTableId'; }
                field(sourceTableName; Rec."Source Table Name") { Caption = 'sourceTableName'; }
                field(sourcePrimaryKey; Rec."Source Primary Key") { Caption = 'sourcePrimaryKey'; }
                field(targetTableId; Rec."Target Table ID") { Caption = 'targetTableId'; }
                field(targetTableName; Rec."Target Table Name") { Caption = 'targetTableName'; }
                field(status; Rec.Status) { Caption = 'status'; }
                field(payloadTransferText; Rec."Payload Transfer Text") { Caption = 'payloadTransferText'; }
                field(payloadPreview; Rec."Payload Preview") { Caption = 'payloadPreview'; }
                field(reviewNotes; Rec."Review Notes") { Caption = 'reviewNotes'; }
                field(errorMessage; Rec."Error Message") { Caption = 'errorMessage'; }
                field(importedAt; Rec."Imported At") { Caption = 'importedAt'; }
                field(importedBy; Rec."Imported By") { Caption = 'importedBy'; }
            }
        }
    }
}
