@AbapCatalog.sqlViewName: 'ZRVISITNOTE'
@AbapCatalog.compiler.compareFilter: true
@AbapCatalog.preserveKey: true
@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Visit Note - Root (Basic) View'

@VDM.viewType: #BASIC

define view entity Z_R_VisitNote
  as select from zsd_visit_note
  association to parent Z_R_Visit as _Visit on $projection.VisitID = _Visit.VisitID
{
  key visit_id              as VisitID,
  key note_id               as NoteID,
      note_category         as NoteCategory,
      note_text             as NoteText,

      @Semantics.systemDateTime.lastChangedAt: true
      last_changed_at       as LastChangedAt,
      @Semantics.systemDateTime.localInstanceLastChangedAt: true
      local_last_changed_at as LocalLastChangedAt,

      _Visit
}
