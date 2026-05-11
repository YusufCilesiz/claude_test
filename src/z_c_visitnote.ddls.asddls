@EndUserText.label: 'Visit Note - Consumption View (UI)'
@AccessControl.authorizationCheck: #CHECK
@Metadata.allowExtensions: true

define view entity Z_C_VisitNote
  as projection on Z_I_VisitNote
{
  key VisitID,
  key NoteID,

      NoteCategory,
      NoteText,

      LastChangedAt,
      LocalLastChangedAt,

      _Visit : redirected to parent Z_C_Visit
}
