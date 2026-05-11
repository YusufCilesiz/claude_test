@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Visit Note - Interface (Composite) View'

@VDM.viewType: #COMPOSITE

define view entity Z_I_VisitNote
  as select from Z_R_VisitNote as Note
  association to parent Z_I_Visit as _Visit on $projection.VisitID = _Visit.VisitID
{
  key Note.VisitID,
  key Note.NoteID,

      Note.NoteCategory,
      cast( '' as abap.char( 40 ) ) as NoteCategoryText,

      Note.NoteText,

      Note.LastChangedAt,
      Note.LocalLastChangedAt,

      _Visit
}
