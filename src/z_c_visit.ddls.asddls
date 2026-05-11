@EndUserText.label: 'Visit - Consumption View (UI)'
@AccessControl.authorizationCheck: #CHECK
@Metadata.allowExtensions: true
@Search.searchable: true

@ObjectModel.semanticKey: ['VisitID']

define root view entity Z_C_Visit
  provider contract transactional_query
  as projection on Z_I_Visit
{
  key VisitID,

      @Search.defaultSearchElement: true
      @ObjectModel.text.association: '_Customer'
      CustomerID,

      VisitDate,
      VisitType,
      Status,

      @Search.defaultSearchElement: true
      @Search.fuzzinessThreshold: 0.8
      Subject,

      Outcome,
      SalesRep,

      CreatedBy,
      CreatedAt,
      LastChangedBy,
      LastChangedAt,
      LocalLastChangedAt,

      _Customer,
      _Note : redirected to composition child Z_C_VisitNote
}
