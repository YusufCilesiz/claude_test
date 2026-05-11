@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Visit - Interface (Composite) View'

@VDM.viewType: #COMPOSITE
@ObjectModel.semanticKey: ['VisitID']

define root view entity Z_I_Visit
  as select from Z_R_Visit as Visit
  association [0..1] to I_Customer as _Customer on $projection.CustomerID = _Customer.Customer
  composition [0..*] of Z_I_VisitNote as _Note
{
  key Visit.VisitID,

      @ObjectModel.text.association: '_Customer'
      Visit.CustomerID,

      Visit.VisitDate,

      Visit.VisitType,
      // Domain text — runtime'da fixed value tekstinden gelir
      cast( '' as abap.char( 40 ) ) as VisitTypeText,

      Visit.Status,
      cast( '' as abap.char( 40 ) ) as StatusText,

      Visit.Subject,
      Visit.Outcome,
      Visit.SalesRep,

      Visit.CreatedBy,
      Visit.CreatedAt,
      Visit.LastChangedBy,
      Visit.LastChangedAt,
      Visit.LocalLastChangedAt,

      _Customer,
      _Note
}
